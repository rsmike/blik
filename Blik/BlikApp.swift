import SwiftUI

@main
struct BlikApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @ObservedObject private var scheduler = Scheduler.shared
    @ObservedObject private var focus = FocusSession.shared
    @ObservedObject private var timer = CountdownTimer.shared

    var body: some Scene {
        MenuBarExtra {
            SettingsView()
                .environmentObject(AppSettings.shared)
                .environmentObject(Scheduler.shared)
                .environmentObject(FocusSession.shared)
                .environmentObject(CountdownTimer.shared)
        } label: {
            // While a focus session or the timer runs, the icon gives way to its countdown.
            if let clock = MenuBarClock.image(focus: focus.remaining, timer: timer.remaining) {
                Image(nsImage: clock)
                    .renderingMode(.original)
            } else {
                Image(systemName: scheduler.isPaused ? "eye.slash" : "eye")
            }
        }
        .menuBarExtraStyle(.window)
    }
}

/// A countdown as a menu bar image: white digits on a coloured badge with a white rim. A focus
/// session's badge is red, so a running session is hard to miss; the timer's is blue. The two
/// colours of a badge cover for each other: over a light or dark menu bar the fill stands out,
/// and over a wallpaper of the same colour the white rim and digits do.
/// Drawn rather than set as text so the digits are all the same width and the menu bar does
/// not shuffle about every second.
enum MenuBarClock {
    private static let red = NSColor(srgbRed: 0.90, green: 0.16, blue: 0.16, alpha: 1)
    private static let blue = NSColor(srgbRed: 0.12, green: 0.44, blue: 0.92, alpha: 1)
    private static let rim: CGFloat = 1.5
    private static let height: CGFloat = 19
    /// Space between the two badges when both countdowns are running.
    private static let gap: CGFloat = 4

    private static let attributes: [NSAttributedString.Key: Any] = [
        .font: NSFont.monospacedDigitSystemFont(ofSize: 12.5, weight: .bold),
        .foregroundColor: NSColor.white
    ]

    /// The countdowns that are running, focus first, given the seconds each has left.
    /// Nil when neither is.
    static func image(focus: Int?, timer: Int?) -> NSImage? {
        var badges: [(text: String, fill: NSColor)] = []
        if let focus = focus {
            badges.append((FocusSession.clock(focus), red))
        }
        if let timer = timer {
            badges.append((FocusSession.clock(timer), blue))
        }
        guard !badges.isEmpty else { return nil }

        let attributes = Self.attributes
        let texts = badges.map { ($0.text as NSString).size(withAttributes: attributes) }
        let widths = texts.map { ceil($0.width) + 16 }
        let size = NSSize(width: widths.reduce(0, +) + gap * CGFloat(badges.count - 1), height: height)
        let image = NSImage(size: size, flipped: false) { _ in
            var x: CGFloat = 0
            for (index, badge) in badges.enumerated() {
                let rect = NSRect(x: x, y: 0, width: widths[index], height: height)
                NSColor.white.setFill()
                NSBezierPath(roundedRect: rect, xRadius: 6, yRadius: 6).fill()
                badge.fill.setFill()
                NSBezierPath(roundedRect: rect.insetBy(dx: rim, dy: rim), xRadius: 6 - rim, yRadius: 6 - rim).fill()
                let measured = texts[index]
                let origin = NSPoint(x: rect.midX - measured.width / 2, y: (height - measured.height) / 2 + 0.5)
                (badge.text as NSString).draw(at: origin, withAttributes: attributes)
                x = rect.maxX + gap
            }
            return true
        }
        // Not a template: the menu bar must leave its colours alone.
        image.isTemplate = false
        return image
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        Scheduler.shared.start()
        HotKey.shared.onPress = {
            FocusSession.shared.toggle()
        }
        HotKey.shared.bind(AppSettings.shared.focusHotKey)
    }
}
