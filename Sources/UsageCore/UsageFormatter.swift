import Foundation

/// Pure formatting of usage data into the exact strings shown in the UI.
/// Fixed 24-hour times and en_US_POSIX weekday names ("Mon 06:00") to match
/// the agreed display format regardless of system locale.
public enum UsageFormatter {
    /// Menu bar title, e.g. "30% / 60%". Placeholders when no data: "–% / –%".
    /// `missing` is what a window absent from the snapshot shows as.
    public static func menuBarTitle(_ snapshot: UsageSnapshot?, missing: String = "0%") -> String {
        guard let snapshot else { return "–% / –%" }
        return "\(percent(snapshot.session, missing: missing)) / \(percent(snapshot.weekly, missing: missing))"
    }

    /// First menu line, e.g. "30% - 17:00" (local time). "30%" if no reset time.
    public static func sessionLine(_ snapshot: UsageSnapshot, timeZone: TimeZone = .current,
                                   missing: String = "0%") -> String {
        line(for: snapshot.session, dateFormat: "HH:mm", timeZone: timeZone, missing: missing)
    }

    /// Second menu line, e.g. "60% - Mon 06:00" (local time). "60%" if no reset time.
    public static func weeklyLine(_ snapshot: UsageSnapshot, timeZone: TimeZone = .current,
                                  missing: String = "0%") -> String {
        line(for: snapshot.weekly, dateFormat: "EEE HH:mm", timeZone: timeZone, missing: missing)
    }

    private static func percent(_ window: UsageWindow?, missing: String) -> String {
        guard let window else { return missing }
        return "\(Int(window.utilization.rounded()))%"
    }

    private static func line(for window: UsageWindow?, dateFormat: String, timeZone: TimeZone,
                             missing: String) -> String {
        let pct = percent(window, missing: missing)
        guard let resetsAt = window?.resetsAt else { return pct }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = timeZone
        formatter.dateFormat = dateFormat
        return "\(pct) - \(formatter.string(from: resetsAt))"
    }
}
