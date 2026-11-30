import Foundation

// MARK: - 外部 Agent 下发的「每周完整健身计划」标准 JSON 协议
/// 外部 Agent 可直接通过 GET/PUT 接口返回此结构来动态修改整周或单日计划
struct AgentFitnessPlanPayload: Codable, Equatable {
    var planVersion: String
    var updatedByAgent: String
    var updatedAt: Date
    var greeting: String
    var agentNote: String
    /// 一周 7 天的完整安排（weekday: 1=周一 ... 7=周日）
    var weeklyDays: [DailyWorkoutPlan]
    var strengthScoreDeltaPercent: Double
    var progressPoints: [BodyProgressPoint]
}

/// 单日训练安排（周一到周日中的某一天）
struct DailyWorkoutPlan: Identifiable, Codable, Equatable {
    var id: String
    var weekday: Int              // 1...7（1=周一，7=周日）
    var weekdayShort: String      // "一"..."日"
    var dayLabel: String          // "周一"..."周日"
    var isRestDay: Bool           // 是否为 Agent 安排的主动恢复/休息日
    var restDayAdvice: String?    // 休息日建议（如：拉伸放松、补充蛋白质与睡眠）
    var sessions: [WorkoutSessionPlan]

    var primarySession: WorkoutSessionPlan? {
        sessions.first
    }
}

/// 单个训练模块（对应首页亮蓝主卡片与下方次级卡片）
struct WorkoutSessionPlan: Identifiable, Codable, Equatable {
    var id: String
    var title: String            // 如：推日 · 胸 / 肩 / 三头
    var subtitle: String         // 如：增肌分化 · 预计 45 分钟
    var iconName: String         // SF Symbol
    var estimatedMinutes: Int
    var exercises: [ExerciseItem]

    var completedCount: Int {
        exercises.filter(\.isCompleted).count
    }

    var totalCount: Int {
        max(exercises.count, 1)
    }

    var progressRatio: Double {
        Double(completedCount) / Double(totalCount)
    }
}

/// 单个专业健身动作
struct ExerciseItem: Identifiable, Codable, Equatable {
    var id: String
    var name: String              // 如：上斜哑铃卧推
    var targetMuscle: String      // 如：胸大肌上束
    var sets: Int                 // 目标组数
    var reps: String              // 如：8-10次
    var weightKg: Double          // 建议重量（kg）
    var rpeTarget: Double         // 目标 RPE（如 8.0）
    var restSeconds: Int          // 组间休息秒数（如 90）
    var tempoHint: String         // 动作节奏提示（如：下放 2s · 推起 1s）
    var coachingCue: String       // 动作要点提示
    var pose: TwinPose            // AI Twin 运动演示姿态
    /// 扩展字段 1（最推荐）：本地循环动画 .mp4 文件名（放进 MeeFit/Resources/Videos/ 即可自动播放）
    var videoName: String? = nil
    /// 扩展字段 2（免发版无限扩展）：外部 Agent 直接下发的远程循环动画 .mp4 URL
    var videoUrl: String? = nil
    /// 扩展字段 3：本地 .usdz 真 3D 骨骼模型名
    var usdzModelName: String? = nil
    /// 扩展字段 4：外部 Agent 下发的远程动作示范图 URL
    var mediaUrl: String? = nil
    var completedSets: Int = 0

    var isCompleted: Bool {
        completedSets >= sets
    }

    var targetSpecText: String {
        if weightKg > 0 {
            let weightText = weightKg.truncatingRemainder(dividingBy: 1) == 0
                ? String(format: "%.0f", weightKg)
                : String(format: "%.1f", weightKg)
            return "\(weightText)kg × \(reps) · RPE \(String(format: "%.1f", rpeTarget))"
        } else {
            return "自重 × \(reps) · RPE \(String(format: "%.1f", rpeTarget))"
        }
    }

    var estimatedVolumeKg: Double {
        let repNumber = Double(reps.components(separatedBy: CharacterSet.decimalDigits.inverted).first(where: { !$0.isEmpty }) ?? "10") ?? 10
        let effectiveWeight = max(weightKg, 10)
        return Double(completedSets) * repNumber * effectiveWeight
    }
}

/// 身体响应 / 力量进展曲线数据点
struct BodyProgressPoint: Identifiable, Codable, Equatable {
    var id: String
    var label: String
    var withAgentScore: Double
    var baselineScore: Double
}

/// 连胜日历状态
enum StreakDayStatus: String, Codable {
    case completed  // 橙色打勾：完成训练
    case recovery   // 冰蓝保护气泡：Agent 安排的主动恢复/休息日
    case pending    // 未到来
}

struct StreakDayRecord: Identifiable, Codable, Equatable {
    var id: String
    var weekdayLabel: String
    var status: StreakDayStatus
}

/// 外部 Agent 接口配置
struct ExternalAgentConfig: Codable, Equatable {
    var useMockMode: Bool = true
    var baseURL: String = "https://your-agent-api.example.com/v1"
    var apiKey: String = ""
    var lastSyncNote: String = "当前使用本地模拟周计划"
}
