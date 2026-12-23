import AppKit
import UsageCore

// Headless mode for verification/debugging: prints what the menu bar would show.
if CommandLine.arguments.contains("--status") {
    let auth = AuthManager()
    let client = UsageClient()
    Task {
        var exitCode: Int32 = 0
        do {
            let token = try await auth.accessToken()
            let snapshot = try await client.fetchUsage(accessToken: token)
            print("source:  \(auth.source)")
            print("title:   \(UsageFormatter.menuBarTitle(snapshot))")
            print("session: \(UsageFormatter.sessionLine(snapshot))")
            print("weekly:  \(UsageFormatter.weeklyLine(snapshot))")
        } catch {
            print("error: \(error)")
            exitCode = 1
        }
        if let data = try? Data(contentsOf: CodexCredentials.defaultFileURL()),
           let credentials = CodexCredentials.parse(from: data) {
            do {
                let codex = try await CodexUsageClient().fetchUsage(credentials: credentials)
                print("chatgpt session: \(UsageFormatter.sessionLine(codex, missing: "–%"))")
                print("chatgpt weekly:  \(UsageFormatter.weeklyLine(codex, missing: "–%"))")
            } catch {
                print("chatgpt error: \(error)")
            }
        }
        exit(exitCode)
    }
    dispatchMain()
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
