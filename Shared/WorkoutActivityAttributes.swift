import Foundation
#if canImport(ActivityKit)
import ActivityKit

/// 主 App 与灵动岛 Widget Extension 共享的实时活动数据契约
@available(iOS 16.2, *)
public struct WorkoutActivityAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        /// 当前动作名称（如「上斜哑铃卧推」）
        public var exerciseName: String
        /// 当前第几组（从 1 开始）
        public var currentSet: Int
        /// 总组数
        public var totalSets: Int
        /// 目标负重与次数文案（如「20kg × 10次」）
        public var targetSpec: String
        /// 是否处于组间休息倒计时
        public var isResting: Bool
        /// 倒计时结束时间戳（用于系统锁屏/灵动岛自动走秒，不耗电）
        public var timerEndDate: Date
        /// 当前是否暂停
        public var isPaused: Bool

        public init(
            exerciseName: String,
            currentSet: Int,
            totalSets: Int,
            targetSpec: String,
            isResting: Bool,
            timerEndDate: Date,
            isPaused: Bool
        ) {
            self.exerciseName = exerciseName
            self.currentSet = currentSet
            self.totalSets = totalSets
            self.targetSpec = targetSpec
            self.isResting = isResting
            self.timerEndDate = timerEndDate
            self.isPaused = isPaused
        }
    }

    /// 本次训练课标题（如「推日 · 胸/肩/三头」）
    public var sessionTitle: String

    public init(sessionTitle: String) {
        self.sessionTitle = sessionTitle
    }
}
#endif
