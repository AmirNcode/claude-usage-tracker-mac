import AppKit

// Compile only the view and its artwork. No app delegate, credentials or polling.
_ = NSApplication.shared
let view = StatusBarView()
let single = StatusBarView.Gauge(session: 3, weekly: 5)
let dual = [StatusBarView.Gauge(session: 3, weekly: 5),
            StatusBarView.Gauge(session: 5, weekly: 1)]
let medium = [StatusBarView.Gauge(session: 42, weekly: 8),
              StatusBarView.Gauge(session: 35, weekly: 67)]
let full = [StatusBarView.Gauge(session: 100, weekly: 82),
            StatusBarView.Gauge(session: 9, weekly: 100)]
typealias Mood = UsageMascot.Mood
for (threshold, before, after) in [(50.0, Mood.normal, Mood.focused), (75, .focused, .tired),
                                   (90, .tired, .exhausted), (100, .exhausted, .resting)] {
    precondition(Mood(session: threshold - 0.01, weekly: nil) == before)
    precondition(Mood(session: threshold, weekly: 1) == after)
    precondition(Mood(session: 1, weekly: threshold) == after)
}
precondition(Mood(session: nil, weekly: nil) == .normal)
precondition(Mood(session: nil, weekly: 105) == .resting)
for mark in [UsageMascot.claude, .codex] {
    let frames = Mood.allCases.map { mark.pixels(for: $0) }
    precondition(Set(frames).count == Mood.allCases.count)
    for rows in frames {
        precondition(rows.count == 16 && rows.allSatisfy { $0.count == 16 })
        precondition(rows.joined().allSatisfy { $0 == "." || mark.palette[$0] != nil })
    }
}
var previews = [("dual", dual), ("medium", medium), ("full", full), ("single", [single])]
for level in [50, 75, 90] {
    previews.append(("usage-\(level)", [.init(session: Double(level), weekly: 8),
                                      .init(session: 9, weekly: Double(level))]))
}
for (name, gauges) in previews {
    view.content = .init(gauges: gauges)
    view.setFrameSize(NSSize(width: view.preferredWidth, height: 22))
    precondition(view.hitTest(.zero) == nil)
    for dark in [true, false] {
        view.appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
        let size = view.bounds.size
        let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(size.width) * 2,
            pixelsHigh: 44, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true,
            isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        bitmap.size = size
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
        (dark ? NSColor.black : NSColor.white).setFill()
        view.bounds.fill()
        view.draw(view.bounds)
        NSGraphicsContext.restoreGraphicsState()
        let path = "build/\(name)-\(dark ? "dark" : "light").png"
        try bitmap.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: path))
        print(path)
    }
}
