import Foundation
import Observation

/// 全局响应式状态中心（SwiftUI iOS 17 @Observable）
@Observable
final class MeeFitStore {
    var plan: AgentFitnessPlanPayload
    /// 当前选中的星期几（1=周一 ... 7=周日）
    var selectedWeekday: Int
    var appearance: TwinAppearance
    var agentConfig: ExternalAgentConfig
    var streakDays: Int = 5
    var streakCalendar: [StreakDayRecord]
    var isSyncingAgent: Bool = false
    var voiceEnabled: Bool = true
    var healthKitAuthorized: Bool = false

    private let appearanceKey = "meefit.appearance.v1"
    private let configKey = "meefit.agentConfig.v1"

    init() {
        self.plan = AgentPlanService.makeDefaultWeeklyMockPlan()

        // 计算今天是星期几（将 Calendar 的 1=周日 转换为 1=周一...7=周日）
        let sysWeekday = Calendar.current.component(.weekday, from: Date())
        self.selectedWeekday = (sysWeekday == 1) ? 7 : (sysWeekday - 1)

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
    }

    var selectedDayPlan: DailyWorkoutPlan? {
        plan.weeklyDays.first(where: { $0.weekday == selectedWeekday }) ?? plan.weeklyDays.first
    }

    func session(byId sessionId: String) -> WorkoutSessionPlan? {
        for day in plan.weeklyDays {
            if let found = day.sessions.first(where: { $0.id == sessionId }) {
                return found
            }
        }
        return nil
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

    func completeOneSet(sessionId: String, exerciseId: String, actualWeightKg: Double) {
        for dIdx in plan.weeklyDays.indices {
            guard let sIdx = plan.weeklyDays[dIdx].sessions.firstIndex(where: { $0.id == sessionId }),
                  let eIdx = plan.weeklyDays[dIdx].sessions[sIdx].exercises.firstIndex(where: { $0.id == exerciseId }) else {
                continue
            }
            plan.weeklyDays[dIdx].sessions[sIdx].exercises[eIdx].weightKg = actualWeightKg
            if plan.weeklyDays[dIdx].sessions[sIdx].exercises[eIdx].completedSets < plan.weeklyDays[dIdx].sessions[sIdx].exercises[eIdx].sets {
                plan.weeklyDays[dIdx].sessions[sIdx].exercises[eIdx].completedSets += 1
            }
            return
        }
    }

    /// 主动从外部 Agent 拉取最新整周计划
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

    /// 联调调试：直接粘贴外部 Agent 输出的 JSON 来即时覆盖本周计划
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
}
