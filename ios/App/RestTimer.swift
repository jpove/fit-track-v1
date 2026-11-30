import ActivityKit
import Foundation

@MainActor
final class RestTimer {
    private let deadlineKey = "DeadsetRestDeadline"
    private var expiryTask: Task<Void, Never>?
    private var pending: Task<Void, Never>?

    var end: Date? { UserDefaults.standard.object(forKey: deadlineKey) as? Date }

    // A second tap or Finish must take effect after all earlier ActivityKit calls.
    func enqueue(_ work: @escaping @MainActor () async -> Void) {
        let previous = pending
        pending = Task {
            await previous?.value
            await work()
        }
    }

    func start(seconds: Int) async -> (end: Date, live: Bool) {
        let start = Date()
        let end = start.addingTimeInterval(TimeInterval(seconds))
        UserDefaults.standard.set(end, forKey: deadlineKey)
        scheduleCleanup(at: end)
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return (end, false) }

        let content = ActivityContent(state: RestAttributes.ContentState(start: start, end: end), staleDate: end)
        let activities = Activity<RestAttributes>.activities
        if let current = activities.first(where: { $0.activityState == .active || $0.activityState == .stale }) {
            await current.update(content)
            for other in activities where other.id != current.id {
                await other.end(nil, dismissalPolicy: .immediate)
            }
            return (end, true)
        }
        do {
            _ = try Activity.request(attributes: RestAttributes(), content: content, pushType: nil)
            return (end, true)
        } catch {
            return (end, false)
        }
    }

    func reconcile() async {
        guard let end, end > Date() else {
            await stop()
            return
        }
        scheduleCleanup(at: end)
    }

    func stop() async {
        expiryTask?.cancel()
        expiryTask = nil
        UserDefaults.standard.removeObject(forKey: deadlineKey)
        for activity in Activity<RestAttributes>.activities {
            await activity.end(nil, dismissalPolicy: .immediate)
        }
    }

    private func scheduleCleanup(at deadline: Date) {
        expiryTask?.cancel()
        expiryTask = Task { [weak self] in
            let delay = max(0, deadline.timeIntervalSinceNow)
            do { try await Task.sleep(for: .seconds(delay)) } catch { return }
            guard let self else { return }
            self.enqueue {
                guard self.end == deadline else { return }
                await self.reconcile()
            }
        }
    }
}
