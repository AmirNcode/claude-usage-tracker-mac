import Foundation

/// Thin wrapper over the `security` CLI for generic-password items.
///
/// Using the CLI (rather than SecItem) keeps access working across ad-hoc rebuilds
/// of an unsigned app, whose code-signing identity changes each build and would
/// otherwise trigger Keychain ACL prompts. Items are created with `-A` (accessible
/// without per-app prompts) — acceptable for a single-user local utility.
enum Keychain {
    /// Reads a generic-password item's data, or nil if absent.
    static func read(service: String) -> Data? {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/security")
        process.arguments = ["find-generic-password", "-s", service, "-w"]
        let out = Pipe()
        process.standardOutput = out
        process.standardError = Pipe()
        do { try process.run() } catch { return nil }
        let data = out.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        guard process.terminationStatus == 0 else { return nil }
        // `-w` prints the raw password followed by a newline.
        var bytes = data
        if bytes.last == 0x0A { bytes.removeLast() }
        return bytes
    }

    @discardableResult
    static func write(service: String, account: String, data: Data) -> Bool {
        var arguments = [
            "add-generic-password",
            "-U", // update if it exists
            "-s", service,
            "-a", account,
            "-w", String(data: data, encoding: .utf8) ?? "",
        ]
        // `-A` sets the item's ACL. That's free while creating the item, but
        // re-applying it to an existing one is a permission change, which makes
        // macOS ask for the login keychain password — every token refresh. So pass
        // it only when there's nothing to update.
        if !exists(service: service) { arguments.insert("-A", at: 1) }
        return run(arguments)
    }

    @discardableResult
    static func delete(service: String) -> Bool {
        run(["delete-generic-password", "-s", service])
    }

    /// True when the item exists. Queries attributes only — no `-w`, so it never
    /// touches the secret and never prompts.
    private static func exists(service: String) -> Bool {
        run(["find-generic-password", "-s", service])
    }

    /// Runs `security` with `arguments`, discarding output; true on exit status 0.
    private static func run(_ arguments: [String]) -> Bool {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/security")
        process.arguments = arguments
        process.standardOutput = Pipe()
        process.standardError = Pipe()
        do {
            try process.run()
            process.waitUntilExit()
            return process.terminationStatus == 0
        } catch {
            return false
        }
    }
}
