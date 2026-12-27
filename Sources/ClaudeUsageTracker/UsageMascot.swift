import AppKit

/// The five 16-point poses share a palette for each provider.
struct UsageMascot {
    static let size: CGFloat = 16
    private let neutral: [String]
    let palette: [Character: NSColor]
    private let poses: [Mood: [String]]

    enum Mood: CaseIterable {
        case normal, focused, tired, exhausted, resting

        init(session: Double?, weekly: Double?) {
            switch max(session ?? 0, weekly ?? 0) {
            case 100...: self = .resting
            case 90...: self = .exhausted
            case 75...: self = .tired
            case 50...: self = .focused
            default: self = .normal
            }
        }
    }

    func pixels(for mood: Mood) -> [String] {
        poses[mood] ?? neutral
    }

    static let claude = UsageMascot(neutral: [
        "................",
        "................",
        "................",
        "...OOOOOOOOOO...",
        "...OOKOOOOKOO...",
        "...OOKOOOOKOO...",
        ".OOOOOOOOOOOOOO.",
        ".OOOOOOOOOOOOOO.",
        "...OOOOOOOOOO...",
        "...OOOOOOOOOO...",
        "...OOOOOOOOOO...",
        "...O.O....O.O...",
        "...O.O....O.O...",
        "...O.O....O.O...",
        "................",
        "................",
    ], palette: [
        "O": NSColor(srgbRed: 0.93, green: 0.47, blue: 0.29, alpha: 1),
        "K": NSColor(srgbRed: 0.13, green: 0.08, blue: 0.07, alpha: 1),
        "A": NSColor(srgbRed: 0.12, green: 0.82, blue: 1, alpha: 1),
        "Z": NSColor(srgbRed: 0.55, green: 0.45, blue: 1, alpha: 1),
    ], poses: [
        .focused: [
            "................",
            "................",
            "................",
            "...OOOOOOOOOO...",
            ".O.OKOOOOOOKO.O.",
            ".O.OOKOOOOKOO.O.",
            ".OOOOOOOOOOOOOO.",
            "..OOKKKOOKKKOO..",
            "...OOOOOOOOOO...",
            "...OOOKKKKOOO...",
            "...OOOOOOOOOO...",
            "...O.O....O.O...",
            "...O.O....O.O...",
            "...O.O....O.O...",
            "................",
            "................",
        ],
        .tired: [
            "................",
            ".............A..",
            "............AAA.",
            "...OOOOOOOOOAAA.",
            "...OOOOOOOOOOA..",
            "...OKKKOOKKKO...",
            "...OOKOOOOKOO...",
            "..OOOOOOOOOOOO..",
            ".OOOOOOKKOOOOOO.",
            ".O.OOOOOOOOOO.O.",
            "...OOOOOOOOOO...",
            "...O.O....O.O...",
            "..OO.O....O.OO..",
            "................",
            "................",
            "................",
        ],
        .exhausted: [
            "................",
            "................",
            ".............A..",
            "............AAA.",
            "...OOOOOOOOOAAA.",
            "...OKOKOOKOKOA..",
            "...OOKOOOOKOO...",
            "...OKOKOOKOKO...",
            "..OOOOOOOOOOOO..",
            ".OOOOOKKKKOOOOO.",
            ".O.OOOKKKKOOO.O.",
            "...OOOOOOOOOO...",
            "..OO.OO..OO.OO..",
            "................",
            "................",
            "................",
        ],
        .resting: [
            "...........ZZZZZ",
            "..............Z.",
            ".............Z..",
            ".......ZZZ..Z...",
            "........Z..ZZZZZ",
            ".......ZZZ......",
            "................",
            "...OOOOOOOOOO...",
            "...OOOOOOOOOO...",
            "...OKKKOOKKKO...",
            "..OOOOOOOOOOOO..",
            ".OOOOOOKKOOOOOO.",
            ".OOOOOOOOOOOOOO.",
            "..OO.OO..OO.OO..",
            "................",
            "................",
        ],
    ])

    static let codex = UsageMascot(neutral: [
        ".....DDD.DD.....",
        "...DDLLLDLLD....",
        "..DLLBBBBBBLD...",
        "..DBBBBBBBBBBD..",
        ".DBBVVVVVVVVBD..",
        ".DBBVCVVVVVVBD..",
        ".DBBVVCVVVVVBD..",
        ".DBBVCVVCCCVBD..",
        "..DBVVVVVVVVBD..",
        "..DSBBBBBBBBSD..",
        "...DDSSSSSSDD...",
        "..DBBLLBBBBBBD..",
        "..DSDBBBCCDSBD..",
        "..DDDSBBBBSDD...",
        "....DBSDDBSD....",
        "....DDD..DDD....",
    ], palette: [
        "D": NSColor(srgbRed: 0.12, green: 0.18, blue: 0.39, alpha: 1),
        "V": NSColor(srgbRed: 0.14, green: 0.20, blue: 0.42, alpha: 1),
        "B": NSColor(srgbRed: 0.45, green: 0.59, blue: 1, alpha: 1),
        "L": NSColor(srgbRed: 0.65, green: 0.76, blue: 1, alpha: 1),
        "S": NSColor(srgbRed: 0.29, green: 0.41, blue: 0.85, alpha: 1),
        "C": NSColor(srgbRed: 0.71, green: 0.97, blue: 1, alpha: 1),
        "A": NSColor(srgbRed: 0.12, green: 0.82, blue: 1, alpha: 1),
        "Z": NSColor(srgbRed: 0.55, green: 0.45, blue: 1, alpha: 1),
    ], poses: [
        .focused: [
            ".....DDD.DD.....",
            "...DDLLLDLLD....",
            "..DLLBBBBBBLD...",
            "..DBBBBBBBBBBD..",
            ".DBBVVVVVVVVBD..",
            ".DBBVCVVVVCVBD..",
            ".DBBVVCVVCVVBD..",
            ".DBBVCCVVCCVBD..",
            "..DBVVVVVVVVBD..",
            "..DSBBBBBBBBSD..",
            "...DDSSSSSSDD...",
            "..DBBLLBBBBBBD..",
            "..DSDBBBCCDSBD..",
            "..DDDSBBBBSDD...",
            "....DBSDDBSD....",
            "....DDD..DDD....",
        ],
        .tired: [
            ".....DDD.DD..A..",
            "...DDLLLDLLDAAA.",
            "..DLLBBBBBBLAAA.",
            "..DBBBBBBBBBBA..",
            ".DBBVVVVVVVVBD..",
            ".DBBVVVVVVVVBD..",
            ".DBBCCCVVCCCBD..",
            ".DBBVCVVVVCVBD..",
            "..DBVVVVVVVVBD..",
            "..DSBBBBBBBBSD..",
            "...DDSSSSSSDD...",
            "..DBBLLBBBBBBD..",
            "..DSDBBBCCDSBD..",
            "..DDDSBBBBSDD...",
            "....DDD..DDD....",
            "................",
        ],
        .exhausted: [
            "................",
            ".....DDD.DD..A..",
            "...DDLLLDLLDAAA.",
            "..DLLBBBBBBLAAA.",
            "..DBBBBBBBBBBA..",
            ".DBBVVVVVVVVBD..",
            ".DBBCVCVVCVCBD..",
            ".DBBVCVVVVCVBD..",
            ".DBBCVCVVCVCBD..",
            "..DBVVVVVVVVBD..",
            "..DSBBBBBBBBSD..",
            "...DDSSSSSSDD...",
            "..DBBLLBBBBBBD..",
            "..DSDBBBCCDSBD..",
            "...DDDDDDDDD....",
            "................",
        ],
        .resting: [
            "...........ZZZZZ",
            "..............Z.",
            ".............Z..",
            ".......ZZZ..Z...",
            "........Z..ZZZZZ",
            "....DDDZZZDD....",
            "..DDLLLBBBBBD...",
            ".DLBBBBBBBBBBD..",
            ".DBBVVVVVVVVBD..",
            ".DBBVVVVVVVVBD..",
            ".DBBCCCVVCCCBD..",
            "..DBVVVVVVVVBD..",
            "..DSBBBBBBBBSD..",
            ".DBBSSSSSSSSBBD.",
            "..DDDDDDDDDDDD..",
            "................",
        ],
    ])

    func draw(center: NSPoint, mood: Mood) {
        // Each cell is one point. Align the grid to whole points for crisp edges.
        let origin = NSPoint(x: (center.x - Self.size / 2).rounded(),
                             y: (center.y - Self.size / 2).rounded())
        let frame = pixels(for: mood)
        for (symbol, ink) in palette {
            let path = NSBezierPath()
            for (y, line) in frame.reversed().enumerated() {
                for (x, pixel) in line.enumerated() where pixel == symbol {
                    path.appendRect(NSRect(x: origin.x + CGFloat(x), y: origin.y + CGFloat(y),
                                       width: 1, height: 1))
                }
            }
            ink.setFill()
            path.fill()
        }
    }
}
