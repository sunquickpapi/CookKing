import Foundation
import Observation
import UserNotifications

/// One countdown shared by the whole app.
///
/// It stores the time it will end, not the seconds left, so it stays correct
/// when the app is in the background or has been closed.
@Observable
final class CookingTimer {
    private(set) var endDate: Date?
    private(set) var secondsRemaining = 0
    private(set) var label = ""
    var didFinish = false

    @ObservationIgnored private var ticker: Timer?
    @ObservationIgnored private let defaults: UserDefaults
    private static let notificationID = "cook-king-timer"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        if let end = defaults.object(forKey: "timerEnd") as? Date {
            endDate = end
            label = defaults.string(forKey: "timerLabel") ?? ""
            refresh()
            if isRunning { startTicking() }
        }
    }

    var isRunning: Bool { endDate != nil }

    /// Time left, such as "12:05" or "1:02:05".
    var clock: String {
        let (hours, rest) = secondsRemaining.quotientAndRemainder(dividingBy: 3600)
        let short = String(format: "%02d:%02d", rest / 60, rest % 60)
        return hours > 0 ? "\(hours):\(short)" : short
    }

    func start(seconds: Int, label: String, alertsOn: Bool) {
        guard seconds > 0 else { return }
        let end = Date().addingTimeInterval(TimeInterval(seconds))
        endDate = end
        self.label = label
        didFinish = false
        defaults.set(end, forKey: "timerEnd")
        defaults.set(label, forKey: "timerLabel")
        refresh()
        startTicking()
        if alertsOn { scheduleAlert(at: end, label: label) }
    }

    func stop() {
        clear()
        UNUserNotificationCenter.current()
            .removePendingNotificationRequests(withIdentifiers: [Self.notificationID])
    }

    /// Recalculates the time left and finishes the timer when it reaches zero.
    func refresh(now: Date = Date()) {
        guard let endDate else { return }
        secondsRemaining = max(0, Int(endDate.timeIntervalSince(now).rounded(.up)))
        if secondsRemaining == 0 {
            clear()
            didFinish = true
        }
    }

    private func clear() {
        ticker?.invalidate()
        ticker = nil
        endDate = nil
        secondsRemaining = 0
        defaults.removeObject(forKey: "timerEnd")
        defaults.removeObject(forKey: "timerLabel")
    }

    private func startTicking() {
        ticker?.invalidate()
        let ticker = Timer(timeInterval: 0.5, repeats: true) { [weak self] _ in
            self?.refresh()
        }
        // .common keeps the countdown moving while the user scrolls.
        RunLoop.main.add(ticker, forMode: .common)
        self.ticker = ticker
    }

    private func scheduleAlert(at end: Date, label: String) {
        let center = UNUserNotificationCenter.current()
        center.requestAuthorization(options: [.alert, .sound]) { [weak self] granted, _ in
            DispatchQueue.main.async { [weak self] in
                // The timer may have been stopped or restarted while the prompt was open.
                guard granted, let self, self.endDate == end else { return }
                let content = UNMutableNotificationContent()
                content.title = "Time's Up!"
                content.body = "Your \(label) timer has finished."
                content.sound = .default
                let trigger = UNTimeIntervalNotificationTrigger(
                    timeInterval: max(1, end.timeIntervalSinceNow), repeats: false)
                center.add(UNNotificationRequest(
                    identifier: Self.notificationID, content: content, trigger: trigger))
            }
        }
    }
}
