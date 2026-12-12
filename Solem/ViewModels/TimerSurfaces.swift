import ActivityKit
import OSLog
import UIKit
import WidgetKit

/// Publish changes at session boundaries. System timer views handle the seconds between them.
final class TimerSurfaces {
    private let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "Solem", category: "TimerSurfaces")
    private var lastDisplay: TimerDisplay?
    private var activityUpdate: Task<Void, Never>?

    func publish(_ display: TimerDisplay) {
        guard display != lastDisplay else { return }
        lastDisplay = display
        if let url = TimerDisplay.sharedURL {
            do {
                try JSONEncoder().encode(display).write(to: url, options: .atomic)
                WidgetCenter.shared.reloadTimelines(ofKind: TimerDisplay.kind)
            } catch {
                logger.error("Could not save widget state: \(error.localizedDescription)")
            }
        }
        syncActivity(display)
    }

    func syncActivity(_ display: TimerDisplay) {
        // Serialize updates so rapid pause, resume and dismissal cannot reorder the activity.
        let previous = activityUpdate
        activityUpdate = Task { @MainActor [logger] in
            await previous?.value
            let activities = Activity<SolemActivity>.activities
            if case .ready = display.clock {
                for activity in activities {
                    await activity.end(nil, dismissalPolicy: .immediate)
                }
                return
            }

            let content = ActivityContent(state: display, staleDate: display.deadline)
            if let activity = activities.first {
                if activity.content.state != display { await activity.update(content) }
            } else if UIApplication.shared.applicationState == .active,
                      ActivityAuthorizationInfo().areActivitiesEnabled {
                do {
                    _ = try Activity.request(attributes: SolemActivity(), content: content)
                } catch {
                    logger.error("Could not start Live Activity: \(error.localizedDescription)")
                }
            }
        }
    }
}
