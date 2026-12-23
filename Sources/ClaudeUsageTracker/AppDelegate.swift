import AppKit
import Combine
import ServiceManagement
import SwiftUI
import UsageCore

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate, NSWindowDelegate {
    private let prefs = Preferences.shared
    private let state = AppState()
    private let auth = AuthManager()
    private let client = UsageClient()
    private let codexClient = CodexUsageClient()
    private let history = UsageHistoryStore(provider: .claude)
    private let codexHistory = UsageHistoryStore(provider: .codex)

    private var statusItem: NSStatusItem!
    private let statusView = StatusBarView()
    private var sessionItem: NSMenuItem!
    private var weeklyItem: NSMenuItem!
    private var claudeHeaderItem: NSMenuItem!
    private var codexHeaderItem: NSMenuItem!
    private var codexSessionItem: NSMenuItem!
    private var codexWeeklyItem: NSMenuItem!
    private var settingsWindow: NSWindow?
    private var statsWindow: NSWindow?
    private var cancellables = Set<AnyCancellable>()

    // While the Stats window is open, sample more often so prompt-driven jumps show.
    private let statsOpenInterval: TimeInterval = 60
    private var statsWindowOpen = false

    // Variable-interval polling with exponential backoff on failure.
    private var pollWorkItem: DispatchWorkItem?
    private var consecutiveFailures = 0
    private let maxBackoff: TimeInterval = 30 * 60

    // Codex polls on its own timer with its own backoff.
    private var codexPollWorkItem: DispatchWorkItem?
    private var codexFailures = 0
    private var codexRequestInFlight = false

    func applicationDidFinishLaunching(_ notification: Notification) {
        statusItem = NSStatusBar.system.statusItem(withLength: statusView.preferredWidth)
        statusItem.menu = buildMenu()
        if let button = statusItem.button {
            statusView.frame = button.bounds
            statusView.autoresizingMask = [.width, .height]
            button.addSubview(statusView)
        }
        render()

        state.source = auth.source
        applyLaunchAtLogin(prefs.launchAtLogin)

        // Re-render the menu bar and re-apply login item whenever settings change.
        prefs.objectWillChange
            .receive(on: RunLoop.main)
            .sink { [weak self] in
                guard let self else { return }
                DispatchQueue.main.async {
                    self.render()
                    self.applyLaunchAtLogin(self.prefs.launchAtLogin)
                }
            }
            .store(in: &cancellables)

        // Fetch as soon as the ChatGPT gauge is switched on; stop polling when off.
        prefs.$showCodex
            .dropFirst()
            .removeDuplicates()
            .receive(on: DispatchQueue.main) // after the property has actually changed
            .sink { [weak self] _ in self?.refreshCodex() }
            .store(in: &cancellables)

        NSWorkspace.shared.notificationCenter.addObserver(
            self, selector: #selector(didWake),
            name: NSWorkspace.didWakeNotification, object: nil
        )

        refreshAll()

        // Dev affordance for verification: `--open-stats` shows the Stats window
        // immediately (no menu interaction needed).
        if CommandLine.arguments.contains("--open-stats") {
            DispatchQueue.main.async { [weak self] in
                self?.openStats()
                self?.statsWindow?.level = .floating // float above other apps for capture
            }
        }
        if CommandLine.arguments.contains("--open-settings") {
            DispatchQueue.main.async { [weak self] in
                self?.openSettings()
                self?.settingsWindow?.level = .floating
            }
        }
    }

    // MARK: - Menu

    private func buildMenu() -> NSMenu {
        let menu = NSMenu()
        menu.autoenablesItems = false
        menu.delegate = self

        claudeHeaderItem = NSMenuItem.sectionHeader(title: "Claude")
        sessionItem = NSMenuItem(title: "Loading…", action: nil, keyEquivalent: "")
        weeklyItem = NSMenuItem(title: "", action: nil, keyEquivalent: "")
        codexHeaderItem = NSMenuItem.sectionHeader(title: "ChatGPT")
        codexSessionItem = NSMenuItem(title: "Loading…", action: nil, keyEquivalent: "")
        codexWeeklyItem = NSMenuItem(title: "", action: nil, keyEquivalent: "")
        for item in [claudeHeaderItem!, sessionItem!, weeklyItem!,
                     codexHeaderItem!, codexSessionItem!, codexWeeklyItem!] {
            item.isEnabled = false
            menu.addItem(item)
        }
        menu.addItem(.separator())

        add(menu, "Stats…", #selector(openStats), key: "s")
        add(menu, "Refresh Now", #selector(refreshNow), key: "r")
        add(menu, "Settings…", #selector(openSettings), key: ",")
        menu.addItem(.separator())
        add(menu, "Quit Claude Usage Tracker", #selector(NSApplication.terminate(_:)), key: "q")
        return menu
    }

    private func add(_ menu: NSMenu, _ title: String, _ action: Selector, key: String) {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: key)
        item.target = self
        menu.addItem(item)
    }

    // MARK: - Rendering

    private func render() {
        renderStatusItem(state.snapshot)
        if let snapshot = state.snapshot {
            sessionItem.title = "Session   " + UsageFormatter.sessionLine(snapshot)
            weeklyItem.title  = "Weekly    " + UsageFormatter.weeklyLine(snapshot)
        } else {
            sessionItem.title = statusLineWhenNoData()
            weeklyItem.title = ""
        }

        let codexVisible = showsCodex
        claudeHeaderItem.isHidden = !codexVisible
        for item in [codexHeaderItem!, codexSessionItem!, codexWeeklyItem!] { item.isHidden = !codexVisible }
        if let snapshot = state.codexSnapshot {
            codexSessionItem.title = "Session   " + UsageFormatter.sessionLine(snapshot, missing: "–%")
            codexWeeklyItem.title  = "Weekly    " + UsageFormatter.weeklyLine(snapshot, missing: "–%")
            codexWeeklyItem.isHidden = !codexVisible
        } else {
            codexSessionItem.title = state.codexError ?? "Loading…"
            codexWeeklyItem.isHidden = true
        }
    }

    /// The ChatGPT gauge shows when enabled and the Codex CLI is logged in.
    private var showsCodex: Bool { prefs.showCodex && state.codexConnected }

    private func statusLineWhenNoData() -> String {
        switch auth.source {
        case .none: return "Not connected — open Settings to log in"
        default: return state.lastError ?? "Loading…"
        }
    }

    /// Updates the ring/pie icon and stacked percentages in the menu bar.
    private func renderStatusItem(_ snapshot: UsageSnapshot?) {
        // Claude omits a window that hasn't started, so missing means 0%. For Codex it
        // means the plan has no such limit, so leave it blank.
        var gauges = [gauge(for: snapshot, missing: 0)]
        var tooltip = snapshot.map { UsageFormatter.menuBarTitle($0) }
        if showsCodex {
            gauges.append(gauge(for: state.codexSnapshot, missing: nil))
            let parts = [
                tooltip.map { "Claude " + $0 },
                state.codexSnapshot.map { "ChatGPT " + UsageFormatter.menuBarTitle($0, missing: "–%") },
            ].compactMap { $0 }
            tooltip = parts.isEmpty ? nil : parts.joined(separator: " · ")
        }
        statusView.content = StatusBarView.Content(gauges: gauges)
        statusItem.length = statusView.preferredWidth
        statusItem.button?.toolTip = tooltip
        statusItem.button?.setAccessibilityLabel(showsCodex ? "Claude and ChatGPT usage" : "Claude usage")
    }

    private func gauge(for snapshot: UsageSnapshot?, missing: Double?) -> StatusBarView.Gauge {
        let session = snapshot?.session?.utilization
        let weekly = snapshot?.weekly?.utilization
        let sessionLevel = UsageLevel(utilization: session, thresholdsEnabled: prefs.thresholdsEnabled)
        let weeklyLevel = UsageLevel(utilization: weekly, thresholdsEnabled: prefs.thresholdsEnabled)
        let hasData = snapshot != nil
        return StatusBarView.Gauge(
            session: hasData ? (session ?? missing) : nil,
            weekly: hasData ? (weekly ?? missing) : nil,
            sessionRingColor: AppColors.ringColor(level: sessionLevel, warning: AppColors.sessionWarning),
            weeklyRingColor: AppColors.ringColor(level: weeklyLevel, warning: AppColors.weeklyWarning),
            sessionTextColor: AppColors.color(level: sessionLevel, warning: AppColors.sessionWarning,
                                              customHex: prefs.sessionColorHex),
            weeklyTextColor: AppColors.color(level: weeklyLevel, warning: AppColors.weeklyWarning,
                                             customHex: prefs.weeklyColorHex)
        )
    }

    /// Refresh the cached source/line text when the menu is about to show.
    func menuWillOpen(_ menu: NSMenu) {
        state.source = auth.source
        if state.snapshot == nil { render() }
    }

    // MARK: - Polling

    @objc private func refreshNow() { refreshAll() }

    @objc private func didWake() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 5) { [weak self] in self?.refreshAll() }
    }

    private func refreshAll() {
        refresh()
        refreshCodex()
    }

    private func refresh() {
        state.isRefreshing = true
        Task { [weak self] in
            guard let self else { return }
            do {
                let token = try await self.tokenWithRetry()
                let snapshot = try await self.client.fetchUsage(accessToken: token)
                await MainActor.run { self.onSuccess(snapshot) }
            } catch {
                await MainActor.run { self.onFailure(error) }
            }
        }
    }

    /// Fetches ChatGPT/Codex usage and schedules the next poll. Runs on its own timer,
    /// so neither provider's failures or backoff delay the other.
    private func refreshCodex() {
        codexPollWorkItem?.cancel()
        guard prefs.showCodex else { return }
        let credentials = (try? Data(contentsOf: CodexCredentials.defaultFileURL()))
            .flatMap(CodexCredentials.parse)
        state.codexConnected = credentials != nil
        guard let credentials else {
            state.codexSnapshot = nil
            state.codexError = nil
            codexFailures = 0
            render()
            scheduleNextCodexPoll(after: prefs.refreshInterval) // notice a later login
            return
        }
        guard !codexRequestInFlight else { return } // its completion schedules the next poll
        codexRequestInFlight = true
        Task { [weak self] in
            guard let self else { return }
            let result: Result<UsageSnapshot, Error>
            do {
                result = .success(try await self.codexClient.fetchUsage(credentials: credentials))
            } catch {
                result = .failure(error)
            }
            await MainActor.run { self.finishCodexRefresh(result) }
        }
    }

    private func finishCodexRefresh(_ result: Result<UsageSnapshot, Error>) {
        codexRequestInFlight = false
        var delay = normalInterval()
        switch result {
        case .success(let snapshot):
            state.codexSnapshot = snapshot
            state.codexError = nil
            codexHistory.record(snapshot)
            codexFailures = 0
        case .failure(let error):
            AppLog.log("Codex usage refresh failed: \(error)")
            state.codexError = friendlyCodexError(error)
            codexFailures += 1
            delay = max(delay, backoffDelay(failures: codexFailures))
            if case UsageClientError.unauthorized = error {
                // Won't recover until the user runs `codex`, so show the error in the
                // menu instead of numbers that would stay frozen.
                state.codexSnapshot = nil
            }
            if case UsageClientError.rateLimited(let retryAfter?) = error {
                delay = max(delay, retryAfter)
            }
        }
        render()
        scheduleNextCodexPoll(after: delay)
    }

    private func scheduleNextCodexPoll(after delay: TimeInterval) {
        codexPollWorkItem?.cancel()
        guard prefs.showCodex else { return }
        let work = DispatchWorkItem { [weak self] in self?.refreshCodex() }
        codexPollWorkItem = work
        DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: work)
    }

    private func friendlyCodexError(_ error: Error) -> String {
        switch error {
        case UsageClientError.unauthorized: return "Codex login expired — run `codex` to refresh it"
        case UsageClientError.rateLimited: return "Rate limited — backing off"
        case let error as UsageClientError: return error.description
        case let error as URLError: return error.localizedDescription
        default: return "Unexpected response from ChatGPT"
        }
    }

    /// Fetch a token, and on a 401 force a refresh/re-read once before giving up.
    private func tokenWithRetry() async throws -> String {
        let token = try await auth.accessToken()
        return token
    }

    private func onSuccess(_ snapshot: UsageSnapshot) {
        state.snapshot = snapshot
        state.lastRefreshed = Date()
        state.lastError = nil
        state.isRefreshing = false
        state.source = auth.source
        history.record(snapshot)
        consecutiveFailures = 0
        render()
        scheduleNextPoll(after: normalInterval())
    }

    /// Poll faster while the Stats window is open (short bursts only).
    private func normalInterval() -> TimeInterval {
        statsWindowOpen ? min(statsOpenInterval, prefs.refreshInterval) : prefs.refreshInterval
    }

    private func onFailure(_ error: Error) {
        AppLog.log("Usage refresh failed: \(error)")
        state.isRefreshing = false
        state.source = auth.source
        consecutiveFailures += 1

        // On an auth failure, try once more after forcing a token refresh/re-read.
        if case UsageClientError.unauthorized = error, consecutiveFailures == 1 {
            Task { [weak self] in
                guard let self else { return }
                do {
                    let token = try await self.auth.accessToken(forceRefresh: true)
                    let snapshot = try await self.client.fetchUsage(accessToken: token)
                    await MainActor.run { self.onSuccess(snapshot) }
                } catch {
                    await MainActor.run { self.finishFailure(error) }
                }
            }
            return
        }
        finishFailure(error)
    }

    private func finishFailure(_ error: Error) {
        state.lastError = friendlyError(error)
        render()

        var delay = max(backoffDelay(failures: consecutiveFailures), normalInterval())
        if case UsageClientError.rateLimited(let retryAfter) = error, let retryAfter {
            delay = max(delay, retryAfter)
        }
        scheduleNextPoll(after: delay)
    }

    private func backoffDelay(failures: Int) -> TimeInterval {
        let base = prefs.refreshInterval
        let scaled = base * pow(2, Double(min(failures, 6)))
        return min(scaled, maxBackoff)
    }

    private func friendlyError(_ error: Error) -> String {
        switch error {
        case AuthError.notLoggedIn: return "Not connected — log in via Settings"
        case UsageClientError.unauthorized: return "Token expired — log in again or use Claude Code"
        case UsageClientError.rateLimited: return "Rate limited — backing off"
        default: return "\(error)"
        }
    }

    private func scheduleNextPoll(after delay: TimeInterval) {
        pollWorkItem?.cancel()
        let work = DispatchWorkItem { [weak self] in self?.refresh() }
        pollWorkItem = work
        DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: work)
    }

    // MARK: - Settings window

    @objc private func openSettings() {
        if settingsWindow == nil {
            let view = SettingsView(
                prefs: prefs, state: state, history: history, codexHistory: codexHistory, auth: auth,
                onRefreshNow: { [weak self] in self?.refreshAll() },
                onPrefsChanged: { [weak self] in
                    self?.render()
                    self?.applyLaunchAtLogin(self?.prefs.launchAtLogin ?? true)
                }
            )
            let window = NSWindow(
                contentRect: NSRect(x: 0, y: 0, width: 620, height: 400),
                styleMask: [.titled, .closable], backing: .buffered, defer: false
            )
            window.title = "Claude Usage Tracker"
            window.contentViewController = NSHostingController(rootView: view)
            window.isReleasedWhenClosed = false
            window.center()
            settingsWindow = window
        }
        NSApp.activate(ignoringOtherApps: true)
        settingsWindow?.makeKeyAndOrderFront(nil)
    }

    @objc private func openStats() {
        if statsWindow == nil {
            let window = NSWindow(
                contentRect: NSRect(x: 0, y: 0, width: 520, height: 460),
                styleMask: [.titled, .closable, .resizable], backing: .buffered, defer: false
            )
            window.title = "Usage Stats"
            window.contentViewController = NSHostingController(
                rootView: StatsView(claudeStore: history, codexStore: codexHistory, state: state))
            window.isReleasedWhenClosed = false
            window.delegate = self
            window.center()
            statsWindow = window
        }
        statsWindowOpen = true
        NSApp.activate(ignoringOtherApps: true)
        statsWindow?.makeKeyAndOrderFront(nil)
        refreshAll() // immediate sample, then faster cadence while open
    }

    // NSWindowDelegate: return to the normal poll cadence when Stats closes.
    func windowWillClose(_ notification: Notification) {
        if (notification.object as? NSWindow) == statsWindow {
            statsWindowOpen = false
            scheduleNextPoll(after: prefs.refreshInterval)
        }
    }

    // MARK: - Launch at login

    private func applyLaunchAtLogin(_ enabled: Bool) {
        guard Bundle.main.bundleURL.pathExtension == "app" else { return }
        let service = SMAppService.mainApp
        do {
            let isEnabled = service.status == .enabled
            if enabled && !isEnabled {
                try service.register()
            } else if !enabled && isEnabled {
                try service.unregister()
            }
        } catch {
            AppLog.log("Launch at login update failed: \(error)")
        }
    }
}
