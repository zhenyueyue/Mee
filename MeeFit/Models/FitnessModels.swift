import Foundation

// MARK: - 外部 Agent 下发的完整训练计划标准 JSON 协议
/// 外部 Agent 可直接通过 GET/PUT 接口返回此结构来动态修改 App 内容
struct AgentFitnessPlanPayload: Codable, Equatable {
    var planVersion: String
    var updatedByAgent: String
    var updatedAt: Date
    var greeting: String
    var agentNote: String
    var sessions: [WorkoutSessionPlan]
    var strengthScoreDeltaPercent: Double
    var progressPoints: [BodyProgressPoint]
}

/// 单个训练模块（对应首页亮蓝主卡片与下方次级卡片）
struct WorkoutSessionPlan: Identifiable, Codable, Equatable {
    var id: String
    var title: String            // 如：推日 · 胸/肩/三头
    var subtitle: String         // 如：增肌分化 · 预计 45 分钟
    var iconName: String         // SF Symbol
    var scheduledSlot: String    // 如：今日主训 / 核心加练 / 晚间恢复
    var modeQuestion: String     // 对应图 2 气泡提问：今天按哪种模式开始？
    var modeOptions: [String]    // 对应图 2 三枚胶囊选项：["标准健身房", "哑铃居家替代", "30分钟快捷版"]
    var selectedMode: String
    var exercises: [ExerciseItem]
    var isPrimary: Bool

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
    var targetMuscle: String      // 如：上胸 / 三角肌前束
    var sets: Int                 // 目标组数
    var reps: String              // 如：8-10次
    var weightKg: Double          // 建议重量（kg）
    var rpeTarget: Double         // 目标 RPE（如 8.0）
    var restSeconds: Int          // 组间休息秒数（如 90）
    var coachingCue: String       // 动作要点提示
    var pose: TwinPose            // AI Twin 演示姿态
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

/// 身体响应 / 力量进展曲线数据点（对应图 4）
struct BodyProgressPoint: Identifiable, Codable, Equatable {
    var id: String
    var label: String
    var withAgentScore: Double
    var baselineScore: Double
}

/// 连胜日历状态（对应图 5）
enum StreakDayStatus: String, Codable {
    case completed  // 橙色打勾：完成训练
    case recovery   // 冰蓝保护气泡：Agent 安排的主动恢复/休息日
    case pending    // 未到来
}

struct StreakDayRecord: Identifiable, Codable, Equatable {
    var id: String
    var weekdayLabel: String // 一 二 三 四 五 六 日
    var status: StreakDayStatus
}

/// 对话消息（对应图 6）
struct ChatMessage: Identifiable, Codable, Equatable {
    var id: String = UUID().uuidString
    var isFromUser: Bool
    var text: String
    var timestamp: Date = Date()
    var planChangeBadge: String? = nil // 若触发了外部 Agent 改计划，展示变更标签
}

/// 外部 Agent 接口配置
struct ExternalAgentConfig: Codable, Equatable {
    var useMockMode: Bool = true
    var baseURL: String = "https://your-agent-api.example.com/v1"
    var apiKey: String = ""
    var lastSyncNote: String = "当前使用本地模拟 Agent 引擎"
}
