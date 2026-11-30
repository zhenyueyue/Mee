import Foundation
import Observation

/// 全局响应式状态中心（SwiftUI iOS 17 @Observable）
@Observable
final class MeeFitStore {
    var plan: AgentFitnessPlanPayload
    var appearance: TwinAppearance
    var agentConfig: ExternalAgentConfig
    var streakDays: Int = 5
    var streakCalendar: [StreakDayRecord]
    var messages: [ChatMessage]
    var isSyncingAgent: Bool = false
    var voiceEnabled: Bool = true
    var healthKitAuthorized: Bool = false

    private let appearanceKey = "meefit.appearance.v1"
    private let configKey = "meefit.agentConfig.v1"

    init() {
        self.plan = AgentPlanService.makeDefaultMockPlan()

        if let data = UserDefaults.standard.data(forKey: appearanceKey),
           let saved = try? JSONDecoder().decode(TwinAppearance.self, from: data) {
            self.appearance = saved
        } else {
            self.appearance = TwinAppearance()
        }

        if let data = UserDefaults.standard.data(forKey: configKey),
           let saved = try? JSONDecoder().decode(ExternalAgentConfig.self, from: data) {
            self.agentConfig = saved
        } else {
            self.agentConfig = ExternalAgentConfig()
        }

        self.streakCalendar = [
            StreakDayRecord(id: "d1", weekdayLabel: "一", status: .completed),
            StreakDayRecord(id: "d2", weekdayLabel: "二", status: .completed),
            StreakDayRecord(id: "d3", weekdayLabel: "三", status: .recovery),
            StreakDayRecord(id: "d4", weekdayLabel: "四", status: .completed),
            StreakDayRecord(id: "d5", weekdayLabel: "五", status: .completed),
            StreakDayRecord(id: "d6", weekdayLabel: "六", status: .pending),
            StreakDayRecord(id: "d7", weekdayLabel: "日", status: .pending)
        ]

        self.messages = [
            ChatMessage(
                isFromUser: false,
                text: "早安！外部 Agent 已根据你本周的恢复状态，把今天排成了「推日 · 胸/肩/三头」。",
                planChangeBadge: "计划版本 v1.0-push-hypertrophy"
            ),
            ChatMessage(
                isFromUser: false,
                text: "开始前告诉我你的身体状态吧——比如「左肩有点紧」或「只有 30 分钟」，我可以立刻帮你调整今天的课表！"
            )
        ]
    }

    var primarySession: WorkoutSessionPlan? {
        plan.sessions.first
    }

    func saveAppearance() {
        if let data = try? JSONEncoder().encode(appearance) {
            UserDefaults.standard.set(data, forKey: appearanceKey)
        }
    }

    func saveAgentConfig() {
        if let data = try? JSONEncoder().encode(agentConfig) {
            UserDefaults.standard.set(data, forKey: configKey)
        }
    }

    func selectMode(sessionId: String, mode: String) {
        guard let idx = plan.sessions.firstIndex(where: { $0.id == sessionId }) else { return }
        plan.sessions[idx].selectedMode = mode
        // 根据选择的模式微调演示参数
        if mode.contains("30分钟") {
            for eIdx in plan.sessions[idx].exercises.indices {
                plan.sessions[idx].exercises[eIdx].restSeconds = 45
            }
        } else if mode.contains("哑铃") {
            for eIdx in plan.sessions[idx].exercises.indices {
                if plan.sessions[idx].exercises[eIdx].name.contains("绳索") {
                    plan.sessions[idx].exercises[eIdx].name = "仰卧哑铃臂屈伸"
                }
            }
        }
    }

    func completeOneSet(sessionId: String, exerciseId: String, actualWeightKg: Double) {
        guard let sIdx = plan.sessions.firstIndex(where: { $0.id == sessionId }),
              let eIdx = plan.sessions[sIdx].exercises.firstIndex(where: { $0.id == exerciseId }) else { return }

        plan.sessions[sIdx].exercises[eIdx].weightKg = actualWeightKg
        if plan.sessions[sIdx].exercises[eIdx].completedSets < plan.sessions[sIdx].exercises[eIdx].sets {
            plan.sessions[sIdx].exercises[eIdx].completedSets += 1
        }
    }

    func resetExerciseSets(sessionId: String, exerciseId: String) {
        guard let sIdx = plan.sessions.firstIndex(where: { $0.id == sessionId }),
              let eIdx = plan.sessions[sIdx].exercises.firstIndex(where: { $0.id == exerciseId }) else { return }
        plan.sessions[sIdx].exercises[eIdx].completedSets = 0
    }

    /// 手动触发同步外部 Agent 计划（或用 JSON 字符串直接热注入测试）
    @MainActor
    func syncFromExternalAgent() async {
        isSyncingAgent = true
        defer { isSyncingAgent = false }
        do {
            let fetched = try await AgentPlanService.shared.fetchLatestPlan(config: agentConfig)
            self.plan = fetched
            self.agentConfig.lastSyncNote = "同步成功 · 版本 \(fetched.planVersion)"
        } catch {
            self.agentConfig.lastSyncNote = "同步失败：\(error.localizedDescription)"
        }
    }

    /// 调试功能：直接粘贴外部 Agent 输出的 JSON 来即时修改 App 内容
    func applyRawAgentJSON(_ jsonString: String) -> String? {
        guard let data = jsonString.data(using: .utf8) else { return "无效的 UTF-8 字符串" }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        do {
            let decoded = try decoder.decode(AgentFitnessPlanPayload.self, from: data)
            self.plan = decoded
            self.agentConfig.lastSyncNote = "已导入自定义 JSON · \(decoded.planVersion)"
            return nil
        } catch {
            return "JSON 解析失败：\(error.localizedDescription)"
        }
    }

    /// 在对话页发送消息给外部 Agent
    @MainActor
    func sendChatMessage(_ text: String) async {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        messages.append(ChatMessage(isFromUser: true, text: trimmed))
        isSyncingAgent = true
        defer { isSyncingAgent = false }

        do {
            let result = try await AgentPlanService.shared.sendFeedbackToAgent(
                message: trimmed,
                currentPlan: plan,
                config: agentConfig
            )
            if let updated = result.updatedPlan {
                self.plan = updated
            }
            messages.append(
                ChatMessage(
                    isFromUser: false,
                    text: result.replyText,
                    planChangeBadge: result.planChangeBadge
                )
            )
        } catch {
            messages.append(
                ChatMessage(isFromUser: false, text: "连接外部 Agent 失败：\(error.localizedDescription)")
            )
        }
    }
}
