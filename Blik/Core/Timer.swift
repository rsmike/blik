import Foundation

/// A plain timer: so many minutes, set in the pop-up, then a chime and a toast. It has no say
/// in the reminders, and a focus session can run alongside it.
@MainActor
final class CountdownTimer: ObservableObject {
    static let shared = CountdownTimer()

    /// Whole seconds left while the timer is running. Drives the countdown in the menu bar.
    @Published private(set) var remaining: Int?

    private var clock: Task<Void, Never>?

    private init() {}

    var isRunning: Bool { remaining != nil }

    /// The longest timer that can be set, in minutes: three digits in the pop-up's field.
    static let longest = 999

    /// What was typed as a number of minutes, or nil if it is not a length a timer can have.
    static func minutes(from text: String) -> Int? {
        guard let value = Int(text.trimmingCharacters(in: .whitespaces)), (1...longest).contains(value) else {
            return nil
        }
        return value
    }

    /// Starts the timer afresh, dropping one that is already running.
    func start(minutes: Int) {
        cancel()
        let seconds = minutes * 60
        let end = Date().addingTimeInterval(TimeInterval(seconds))
        remaining = seconds
        clock = Task { [weak self] in
            await self?.run(until: end)
        }
    }

    /// Stops the timer before its time is up. Nothing is announced.
    func cancel() {
        clock?.cancel()
        clock = nil
        remaining = nil
    }

    private func run(until end: Date) async {
        while !Task.isCancelled {
            let left = end.timeIntervalSinceNow
            if left <= 0 {
                timeUp()
                return
            }
            let shown = left.rounded(.up)
            remaining = Int(shown)
            // Wake just after the countdown is due to show the next second.
            let untilNext = left - (shown - 1)
            try? await Task.sleep(nanoseconds: UInt64((untilNext + 0.01) * 1_000_000_000))
        }
    }

    /// The time is up, however late this comes: a timer the Mac slept through still says so.
    private func timeUp() {
        clock = nil
        remaining = nil
        let toast = ToastSpec.timeUp
        // The chime is on time whatever is on screen. The toast waits out a rest break.
        Chime.timeUp.play()
        OverlayController.shared.show(toast)
        // Blink and posture keep going, just not on the heels of this toast.
        Scheduler.shared.holdQuickReminders(until: Date().addingTimeInterval(toast.duration + 20))
    }
}
