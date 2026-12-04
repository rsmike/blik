import CoreGraphics
import Foundation

enum ReminderKind: String, CaseIterable, Identifiable {
    case blink, posture, rest

    var id: String { rawValue }

    var title: String {
        switch self {
        case .blink: return "Blink"
        case .posture: return "Posture"
        case .rest: return "Rest"
        }
    }

    /// The word the toast spells out.
    var word: String { title.uppercased() }

    var detail: String {
        switch self {
        case .blink: return "A quick nudge to blink"
        case .posture: return "Sit tall, shoulders back"
        case .rest: return "Look away, water, stretch, something off-screen"
        }
    }

    var symbol: String {
        switch self {
        case .blink: return "eye"
        case .posture: return "figure.stand"
        case .rest: return "cup.and.saucer"
        }
    }

    var defaultMinutes: Int {
        switch self {
        case .blink: return 10
        case .posture: return 30
        case .rest: return 45
        }
    }

    /// The intervals the pop-up offers, in minutes. Blink: every minute up to 10, then 12, 15,
    /// 20, 25 and 30. Posture: every 5 from 5 to 45. Rest: every 5 from 30 to 90.
    var intervalOptions: [Int] {
        switch self {
        case .blink: return Array(1...10) + [12, 15, 20, 25, 30]
        case .posture: return Array(stride(from: 5, through: 45, by: 5))
        case .rest: return Array(stride(from: 30, through: 90, by: 5))
        }
    }

    /// The toast of a quick reminder: its word, in a pill that is open for 3 seconds (blink)
    /// or 1.5 (posture). A rest break has none; it has a screen of its own that stays until it
    /// is dismissed.
    var toast: ToastSpec? {
        switch self {
        case .blink: return ToastSpec(icon: .glyph(self), text: "blink.", open: 3, dims: true)
        case .posture: return ToastSpec(icon: .glyph(self), text: "posture.", open: 1.5, dims: true)
        case .rest: return nil
        }
    }

    var messages: [String] {
        switch self {
        case .blink:
            return [
                "Slow, full blinks. A few of them.",
                "Close your eyes. Breathe. Open.",
                "Your eyes are drying out. Blink.",
                "Ten blinks, nice and slow."
            ]
        case .posture:
            return [
                "Shoulders back. Chin level.",
                "Unfold. Sit tall. Feet flat.",
                "Drop your shoulders. Long neck.",
                "Straighten up, then relax into it."
            ]
        case .rest:
            return ["Time for a proper break."]
        }
    }

    func randomMessage() -> String {
        messages.randomElement() ?? title
    }
}
