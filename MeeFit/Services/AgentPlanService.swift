import Foundation

/// 负责与外部 Agent 对接的标准接口层（支持真实 HTTP REST API 与本地模拟模式无缝切换）
final class AgentPlanService {
    static let shared = AgentPlanService()
    private init() {}

    // MARK: - 1. 拉取外部 Agent 最新训练计划（GET /plan）
    func fetchLatestPlan(config: ExternalAgentConfig) async throws -> AgentFitnessPlanPayload {
        if config.useMockMode {
            try await Task.sleep(nanoseconds: 450_000_000)
            return Self.makeDefaultMockPlan()
        }

        guard let url = URL(string: "\(config.baseURL.trimmingCharacters(in: CharacterSet(charactersIn: "/")))/plan") else {
            throw URLError(.badURL)
        }

        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        if !config.apiKey.isEmpty {
            request.setValue("Bearer \(config.apiKey)", forHTTPHeaderField: "Authorization")
        }

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
            throw URLError(.badServerResponse)
        }

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try decoder.decode(AgentFitnessPlanPayload.self, from: data)
    }

    // MARK: - 2. 向外部 Agent 发送体感/对话反馈并获取动态修改后的计划（POST /agent/chat）
    struct AgentChatResponse: Codable {
        var replyText: String
        var planChangeBadge: String?
        var updatedPlan: AgentFitnessPlanPayload?
    }

    func sendFeedbackToAgent(
        message: String,
        currentPlan: AgentFitnessPlanPayload,
        config: ExternalAgentConfig
    ) async throws -> AgentChatResponse {
        if config.useMockMode {
            try await Task.sleep(nanoseconds: 650_000_000)
            return simulateExternalAgentModification(message: message, currentPlan: currentPlan)
        }

        guard let url = URL(string: "\(config.baseURL.trimmingCharacters(in: CharacterSet(charactersIn: "/")))/agent/chat") else {
            throw URLError(.badURL)
        }

        struct ChatRequestBody: Codable {
            let message: String
            let currentPlanVersion: String
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        if !config.apiKey.isEmpty {
            request.setValue("Bearer \(config.apiKey)", forHTTPHeaderField: "Authorization")
        }
        request.httpBody = try JSONEncoder().encode(
            ChatRequestBody(message: message, currentPlanVersion: currentPlan.planVersion)
        )

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
            throw URLError(.badServerResponse)
        }

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try decoder.decode(AgentChatResponse.self, from: data)
    }

    // MARK: - 本地模拟外部 Agent 动态改写计划逻辑
    private func simulateExternalAgentModification(
        message: String,
        currentPlan: AgentFitnessPlanPayload
    ) -> AgentChatResponse {
        var nextPlan = currentPlan
        let lower = message.lowercased()

        if lower.contains("肩") || lower.contains("痛") || lower.contains("紧") {
            // 替换伤痛相关推举动作，降低肩峰压力
            if !nextPlan.sessions.isEmpty {
                nextPlan.sessions[0].title = "推日 · 护肩改良版"
                nextPlan.sessions[0].exercises = [
                    ExerciseItem(
                        id: "ex-safe-1",
                        name: "绳索夹胸（低肩压）",
                        targetMuscle: "胸大肌中束",
                        sets: 4,
                        reps: "12次",
                        weightKg: 15,
                        rpeTarget: 7.5,
                        restSeconds: 60,
                        coachingCue: "沉肩收胛，肘部微屈，感受胸部挤压，避免肩前束代偿。",
                        pose: .pushing
                    ),
                    ExerciseItem(
                        id: "ex-safe-2",
                        name: "坐姿器械推胸（窄距）",
                        targetMuscle: "胸肌 / 三头",
                        sets: 3,
                        reps: "10-12次",
                        weightKg: 35,
                        rpeTarget: 7.5,
                        restSeconds: 75,
                        coachingCue: "肘角保持 45°，下放至舒适幅度即可，不强行过伸。",
                        pose: .pushing
                    ),
                    ExerciseItem(
                        id: "ex-safe-3",
                        name: "面拉（肩袖激活）",
                        targetMuscle: "三角肌后束 / 冈下肌",
                        sets: 3,
                        reps: "15次",
                        weightKg: 12.5,
                        rpeTarget: 7.0,
                        restSeconds: 45,
                        coachingCue: "拉向眉心并外旋手腕，保护肩关节稳定。",
                        pose: .idle
                    )
                ]
            }
            nextPlan.planVersion = "v1.2-shoulder-safe"
            nextPlan.updatedAt = Date()
            nextPlan.agentNote = "已根据肩部不适反馈，将过头推举替换为低肩压动作并加入面拉。"
            return AgentChatResponse(
                replyText: "收到！肩部不舒服千万别硬扛。我已经让外部 Agent 把今天的过头推举换成了「低肩压绳索夹胸 + 窄距器械推胸 + 肩袖面拉」，组间休息也调轻了一些，首页计划已实时更新！",
                planChangeBadge: "外部 Agent 已更新今日计划（护肩版）",
                updatedPlan: nextPlan
            )
        } else if lower.contains("时间") || lower.contains("忙") || lower.contains("30") || lower.contains("快") {
            if !nextPlan.sessions.isEmpty {
                nextPlan.sessions[0].title = "推日 · 25分钟超级组"
                nextPlan.sessions[0].subtitle = "高密度省时版 · 约 25 分钟"
                nextPlan.sessions[0].selectedMode = "30分钟快捷版"
                nextPlan.sessions[0].exercises = Array(nextPlan.sessions[0].exercises.prefix(2)).map { item in
                    var copy = item
                    copy.sets = 3
                    copy.restSeconds = 45
                    return copy
                }
            }
            nextPlan.planVersion = "v1.3-express"
            nextPlan.updatedAt = Date()
            nextPlan.agentNote = "已压缩为 25 分钟高密度复合动作版本。"
            return AgentChatResponse(
                replyText: "没问题！今天时间紧，我把主训精简为 2 个核心复合动作、每组休息缩至 45 秒，25 分钟就能高效完成刺激，已同步到首页卡片。",
                planChangeBadge: "外部 Agent 已切换为 25 分钟快捷版",
                updatedPlan: nextPlan
            )
        } else if lower.contains("腿") || lower.contains("练腿") {
            if !nextPlan.sessions.isEmpty {
                nextPlan.sessions[0].title = "腿日 · 股四/臀腿力量"
                nextPlan.sessions[0].subtitle = "下肢主导 · 预计 50 分钟"
                nextPlan.sessions[0].exercises = [
                    ExerciseItem(
                        id: "ex-leg-1",
                        name: "杠铃高杠深蹲",
                        targetMuscle: "股四头肌 / 臀大肌",
                        sets: 4,
                        reps: "6-8次",
                        weightKg: 70,
                        rpeTarget: 8.5,
                        restSeconds: 120,
                        coachingCue: "核心绷紧，膝盖顺脚尖方向打开，下蹲至髋低于膝。",
                        pose: .squatting
                    ),
                    ExerciseItem(
                        id: "ex-leg-2",
                        name: "罗马尼亚硬拉",
                        targetMuscle: "腘绳肌 / 臀大肌",
                        sets: 3,
                        reps: "10次",
                        weightKg: 60,
                        rpeTarget: 8.0,
                        restSeconds: 90,
                        coachingCue: "屈髋向后推臀，杠铃贴紧大腿前侧，感受后链拉伸。",
                        pose: .squatting
                    ),
                    ExerciseItem(
                        id: "ex-leg-3",
                        name: "保加利亚分腿蹲",
                        targetMuscle: "单侧臀腿稳定",
                        sets: 3,
                        reps: "10次/侧",
                        weightKg: 16,
                        rpeTarget: 8.0,
                        restSeconds: 75,
                        coachingCue: "躯干微微前倾，前脚掌稳压地面发力起身。",
                        pose: .squatting
                    )
                ]
            }
            nextPlan.planVersion = "v1.4-leg-day"
            nextPlan.updatedAt = Date()
            nextPlan.agentNote = "已将今日分化切换为下肢力量训练。"
            return AgentChatResponse(
                replyText: "硬核！已经把今天的训练课切换成「腿日 · 股四/臀腿力量」，安排了深蹲、罗马尼亚硬拉和分腿蹲，热身完随时开练！",
                planChangeBadge: "外部 Agent 已切换为腿日计划",
                updatedPlan: nextPlan
            )
        } else {
            return AgentChatResponse(
                replyText: "我记下你的状态啦！你可以直接告诉我「今天左肩有点紧」、「只有30分钟」或「今天改练腿」，我会立即呼叫外部 Agent 实时重写今天的训练计划。",
                planChangeBadge: nil,
                updatedPlan: nil
            )
        }
    }

    // MARK: - 默认模拟数据（专业健身分化计划）
    static func makeDefaultMockPlan() -> AgentFitnessPlanPayload {
        AgentFitnessPlanPayload(
            planVersion: "v1.0-push-hypertrophy",
            updatedByAgent: "CoachAgent-Pro",
            updatedAt: Date(),
            greeting: "早安，今天一起突破！",
            agentNote: "昨晚睡眠与恢复指标良好，今日上调上斜哑铃卧推目标 2.5kg。",
            sessions: [
                WorkoutSessionPlan(
                    id: "session-push-today",
                    title: "推日 · 胸 / 肩 / 三头",
                    subtitle: "增肌分化 · 外部 Agent 已定制",
                    iconName: "dumbbell.fill",
                    scheduledSlot: "今日主训",
                    modeQuestion: "今天按哪种器械模式开始？",
                    modeOptions: ["标准健身房器械", "哑铃居家替代", "30分钟高密度版"],
                    selectedMode: "标准健身房器械",
                    exercises: [
                        ExerciseItem(
                            id: "ex-1",
                            name: "上斜哑铃卧推",
                            targetMuscle: "胸大肌上束",
                            sets: 4,
                            reps: "8-10次",
                            weightKg: 22.5,
                            rpeTarget: 8.0,
                            restSeconds: 90,
                            coachingCue: "凳面调至 30°，沉肩锁背，下放控制 2 秒后爆发推起。",
                            pose: .pushing,
                            completedSets: 1
                        ),
                        ExerciseItem(
                            id: "ex-2",
                            name: "坐姿哑铃推举",
                            targetMuscle: "三角肌前 / 中束",
                            sets: 3,
                            reps: "10次",
                            weightKg: 15,
                            rpeTarget: 8.0,
                            restSeconds: 75,
                            coachingCue: "肘部略微向前内收 20°，核心收紧避免腰椎反弓。",
                            pose: .pushing
                        ),
                        ExerciseItem(
                            id: "ex-3",
                            name: "绳索下压",
                            targetMuscle: "肱三头肌",
                            sets: 3,
                            reps: "12-15次",
                            weightKg: 20,
                            rpeTarget: 8.5,
                            restSeconds: 60,
                            coachingCue: "大臂贴紧身体两侧固定，底端充分展开绳索顶峰收缩。",
                            pose: .idle
                        )
                    ],
                    isPrimary: true
                ),
                WorkoutSessionPlan(
                    id: "session-core-today",
                    title: "核心稳定与肩袖放松",
                    subtitle: "收尾加练 · 约 10 分钟",
                    iconName: "figure.core.training",
                    scheduledSlot: "练后加练",
                    modeQuestion: "核心训练强度选择？",
                    modeOptions: ["标准自重", "负重进阶", "仅拉伸放松"],
                    selectedMode: "标准自重",
                    exercises: [
                        ExerciseItem(
                            id: "ex-core-1",
                            name: "死虫式核心抗伸展",
                            targetMuscle: "腹横肌 / 深层核心",
                            sets: 3,
                            reps: "12次/侧",
                            weightKg: 0,
                            rpeTarget: 7.0,
                            restSeconds: 45,
                            coachingCue: "下背全程紧贴地面，缓慢交替伸展对侧手脚。",
                            pose: .core
                        ),
                        ExerciseItem(
                            id: "ex-core-2",
                            name: "悬垂举腿",
                            targetMuscle: "下腹 / 髂腰肌",
                            sets: 3,
                            reps: "10次",
                            weightKg: 0,
                            rpeTarget: 8.0,
                            restSeconds: 60,
                            coachingCue: "卷起骨盆而非单纯甩腿，下落保持慢速控制。",
                            pose: .core
                        )
                    ],
                    isPrimary: false
                )
            ],
            strengthScoreDeltaPercent: 12.4,
            progressPoints: [
                BodyProgressPoint(id: "w1", label: "第1周", withAgentScore: 62, baselineScore: 62),
                BodyProgressPoint(id: "w2", label: "第2周", withAgentScore: 69, baselineScore: 64),
                BodyProgressPoint(id: "w3", label: "第3周", withAgentScore: 68, baselineScore: 65),
                BodyProgressPoint(id: "w4", label: "第4周", withAgentScore: 76, baselineScore: 66),
                BodyProgressPoint(id: "w5", label: "本周", withAgentScore: 85, baselineScore: 66)
            ]
        )
    }
}
