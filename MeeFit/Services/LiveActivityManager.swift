import Foundation
#if canImport(ActivityKit)
import ActivityKit
#endif

/// 管理灵动岛 & 锁屏实时活动（组间休息倒计时与当前动作进度）
final class LiveActivityManager {
    static let shared = LiveActivityManager()
    private init() {}

    #if canImport(ActivityKit)
    private var currentActivity: Activity<WorkoutActivityAttributes>?
    #endif

    func startOrUpdateWorkoutActivity(
        sessionTitle: String,
        exerciseName: String,
        currentSet: Int,
        totalSets: Int,
        targetSpec: String,
        isResting: Bool,
        remainingSeconds: Int,
        isPaused: Bool
    ) {
        #if canImport(ActivityKit)
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }

        let endDate = Date().addingTimeInterval(TimeInterval(max(remainingSeconds, 0)))
        let state = WorkoutActivityAttributes.ContentState(
            exerciseName: exerciseName,
            currentSet: currentSet,
            totalSets: totalSets,
            targetSpec: targetSpec,
            isResting: isResting,
            timerEndDate: endDate,
            isPaused: isPaused
        )
        let content = ActivityContent(state: state, staleDate: endDate.addingTimeInterval(300))

        if let activity = currentActivity {
            Task {
                await activity.update(content)
            }
        } else {
            let attributes = WorkoutActivityAttributes(sessionTitle: sessionTitle)
            do {
                currentActivity = try Activity.request(
                    attributes: attributes,
                    content: content,
                    pushType: nil
                )
            } catch {
                // 在不支持灵动岛的环境或模拟器中静默忽略
            }
        }
        #endif
    }

    func endWorkoutActivity() {
        #if canImport(ActivityKit)
        guard let activity = currentActivity else { return }
        currentActivity = nil
        Task {
            await activity.end(nil, dismissalPolicy: .immediate)
        }
        #endif
    }
}
