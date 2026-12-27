import AppKit

/// Compact menu bar content: one gauge per provider (Claude, then ChatGPT/Codex),
/// each a progress icon (outer ring = 5-hour session, inner pie = weekly) with the
/// two percentages stacked to its right (session on top, weekly below). With both
/// providers showing, a mascot sits between each chart and its percentages.
///
/// Lives inside the status item's button and draws with the button's effective
/// appearance, so `labelColor` follows the menu bar's light/dark tint. It ignores
/// mouse events so clicks still reach the button and open the menu.
final class StatusBarView: NSView {
    struct Gauge {
        /// 0–100+ utilization, nil when there's no data yet.
        var session: Double?
        var weekly: Double?
        var sessionRingColor: NSColor = .labelColor
        var weeklyRingColor: NSColor = .labelColor
        var sessionTextColor: NSColor = .labelColor
        var weeklyTextColor: NSColor = .labelColor
    }

    struct Content {
        var gauges: [Gauge] = [Gauge()]
    }

    var content = Content() {
        didSet { needsDisplay = true }
    }

    private let iconSize: CGFloat = 16
    private let ringWidth: CGFloat = 2
    private var paired: Bool { content.gauges.count == 2 }
    private let padding: CGFloat = 4
    private let gaugeSpacing: CGFloat = 8
    private let font = NSFont.monospacedDigitSystemFont(ofSize: 9, weight: .semibold)

    /// Width of the text column, sized for the widest value ("100%") so the item
    /// doesn't jitter as numbers change.
    private var textWidth: CGFloat {
        ceil(("100%" as NSString).size(withAttributes: [.font: font]).width)
    }

    private var gaugeWidth: CGFloat {
        iconSize + (paired ? UsageMascot.size + 3 : 4) + textWidth
    }

    var preferredWidth: CGFloat {
        let count = CGFloat(max(content.gauges.count, 1))
        return padding + count * gaugeWidth + (count - 1) * gaugeSpacing + padding
    }

    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        needsDisplay = true
    }

    override func draw(_ dirtyRect: NSRect) {
        // Resolve dynamic colors (labelColor) against the menu bar's appearance.
        effectiveAppearance.performAsCurrentDrawingAppearance {
            var x = padding
            for (index, gauge) in content.gauges.enumerated() {
                if index > 0 {
                    NSColor.labelColor.withAlphaComponent(0.35).setFill()
                    NSRect(x: x + gaugeSpacing / 2, y: bounds.midY - iconSize / 2,
                           width: 1, height: iconSize).fill()
                    x += gaugeSpacing
                }
                drawIcon(gauge, x: x)
                let chartEnd = x + iconSize
                x += gaugeWidth
                if paired {
                    let mascot: UsageMascot = index == 0 ? .claude : .codex
                    // Center in the visible gap, including unused space in the text column.
                    let widest = [gauge.session, gauge.weekly].map {
                        (percent($0) as NSString).size(withAttributes: [.font: font]).width
                    }.max() ?? textWidth
                    let textStart = x - (textWidth + widest) / 2
                    mascot.draw(center: NSPoint(x: (chartEnd + textStart) / 2, y: bounds.midY),
                                mood: .init(session: gauge.session, weekly: gauge.weekly))
                }
                drawText(gauge, x: x - textWidth)
            }
        }
    }

    // MARK: - Icon

    private func drawIcon(_ gauge: Gauge, x: CGFloat) {
        let center = NSPoint(x: x + iconSize / 2, y: bounds.midY)

        // Outer ring: session.
        let ringRadius = (iconSize - ringWidth) / 2
        let track = NSBezierPath()
        track.appendArc(withCenter: center, radius: ringRadius, startAngle: 0, endAngle: 360)
        track.lineWidth = ringWidth
        gauge.sessionRingColor.withAlphaComponent(0.25).setStroke()
        track.stroke()

        let sessionFraction = fraction(gauge.session)
        if sessionFraction > 0 {
            let arc = NSBezierPath()
            arc.appendArc(withCenter: center, radius: ringRadius,
                          startAngle: 90, endAngle: 90 - 360 * sessionFraction, clockwise: true)
            arc.lineWidth = ringWidth
            arc.lineCapStyle = sessionFraction < 1 ? .round : .butt
            gauge.sessionRingColor.setStroke()
            arc.stroke()
        }

        // Inner pie: weekly.
        let pieRadius = ringRadius - ringWidth / 2 - 1.5
        let disc = NSBezierPath(ovalIn: NSRect(x: center.x - pieRadius, y: center.y - pieRadius,
                                               width: pieRadius * 2, height: pieRadius * 2))
        gauge.weeklyRingColor.withAlphaComponent(0.25).setFill()
        disc.fill()

        let weeklyFraction = fraction(gauge.weekly)
        if weeklyFraction >= 1 {
            gauge.weeklyRingColor.setFill()
            disc.fill()
        } else if weeklyFraction > 0 {
            let wedge = NSBezierPath()
            wedge.move(to: center)
            wedge.appendArc(withCenter: center, radius: pieRadius,
                            startAngle: 90, endAngle: 90 - 360 * weeklyFraction, clockwise: true)
            wedge.close()
            gauge.weeklyRingColor.setFill()
            wedge.fill()
        }
    }

    private func fraction(_ utilization: Double?) -> CGFloat {
        CGFloat(min(max((utilization ?? 0) / 100, 0), 1))
    }

    // MARK: - Text

    private func drawText(_ gauge: Gauge, x: CGFloat) {
        let lineHeight = ceil(font.ascender - font.descender)
        // Two lines centered vertically, nudged together slightly to fit 22pt bars.
        let overlap: CGFloat = 1
        let top = bounds.midY + lineHeight - overlap / 2
        draw(percent(gauge.session), color: gauge.sessionTextColor,
             in: NSRect(x: x, y: top - lineHeight, width: textWidth, height: lineHeight))
        draw(percent(gauge.weekly), color: gauge.weeklyTextColor,
             in: NSRect(x: x, y: top - 2 * lineHeight + overlap, width: textWidth, height: lineHeight))
    }

    private func draw(_ text: String, color: NSColor, in rect: NSRect) {
        let style = NSMutableParagraphStyle()
        style.alignment = paired ? .center : .right
        (text as NSString).draw(with: rect, options: [.usesLineFragmentOrigin], attributes: [
            .font: font, .foregroundColor: color, .paragraphStyle: style,
        ])
    }

    private func percent(_ utilization: Double?) -> String {
        guard let utilization else { return "–%" }
        return "\(Int(utilization.rounded()))%"
    }
}
