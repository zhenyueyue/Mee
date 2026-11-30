import ActivityKit
import WidgetKit
import SwiftUI

/// 灵动岛与锁屏实时活动 UI：实时显示当前力量动作、组数进度与组间休息倒计时
struct WorkoutLiveActivityWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: WorkoutActivityAttributes.self) { context in
            // 锁屏 / 通知中心实时活动卡片
            HStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(context.attributes.sessionTitle)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Color(red: 0.15, green: 0.60, blue: 1.0))
                    Text(context.state.exerciseName)
                        .font(.headline.weight(.bold))
                        .lineLimit(1)
                    Text("第 \(context.state.currentSet)/\(context.state.totalSets) 组 · \(context.state.targetSpec)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 2) {
                    Text(context.state.isResting ? "组间休息" : "训练中")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.secondary)
                    if context.state.isResting && !context.state.isPaused {
                        Text(timerInterval: Date()...max(Date(), context.state.timerEndDate), countsDown: true)
                            .font(.title2.weight(.bold).monospacedDigit())
                            .foregroundStyle(Color(red: 0.15, green: 0.60, blue: 1.0))
                    } else {
                        Text("\(context.state.currentSet)/\(context.state.totalSets)")
                            .font(.title2.weight(.bold).monospacedDigit())
                            .foregroundStyle(Color(red: 0.15, green: 0.60, blue: 1.0))
                    }
                }
            }
            .padding(16)
            .activityBackgroundTint(Color(red: 0.96, green: 0.98, blue: 1.0))
            .activitySystemActionForegroundColor(Color(red: 0.15, green: 0.60, blue: 1.0))
        } dynamicIsland: { context in
            DynamicIsland {
                // 灵动岛长按展开态
                DynamicIslandExpandedRegion(.leading) {
                    Label("\(context.state.currentSet)/\(context.state.totalSets) 组", systemImage: "dumbbell.fill")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(Color(red: 0.25, green: 0.67, blue: 1.0))
                }
                DynamicIslandExpandedRegion(.trailing) {
                    if context.state.isResting && !context.state.isPaused {
                        Text(timerInterval: Date()...max(Date(), context.state.timerEndDate), countsDown: true)
                            .font(.headline.weight(.bold).monospacedDigit())
                            .foregroundStyle(Color(red: 1.0, green: 0.83, blue: 0.15))
                    } else {
                        Text("进行中")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(.green)
                    }
                }
                DynamicIslandExpandedRegion(.bottom) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(context.state.exerciseName)
                            .font(.headline.weight(.bold))
                        Text(context.state.targetSpec)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            } compactLeading: {
                // 灵动岛左侧紧凑态
                Image(systemName: "dumbbell.fill")
                    .foregroundStyle(Color(red: 0.25, green: 0.67, blue: 1.0))
            } compactTrailing: {
                // 灵动岛右侧紧凑态：休息时自动走秒倒计时
                if context.state.isResting && !context.state.isPaused {
                    Text(timerInterval: Date()...max(Date(), context.state.timerEndDate), countsDown: true)
                        .font(.caption.weight(.bold).monospacedDigit())
                        .foregroundStyle(Color(red: 1.0, green: 0.83, blue: 0.15))
                        .frame(maxWidth: 46)
                } else {
                    Text("\(context.state.currentSet)/\(context.state.totalSets)")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.white)
                }
            } minimal: {
                Image(systemName: "dumbbell.fill")
                    .foregroundStyle(Color(red: 0.25, green: 0.67, blue: 1.0))
            }
        }
    }
}
