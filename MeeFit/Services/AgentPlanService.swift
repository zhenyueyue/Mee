import Foundation

/// 外部 Agent 计划同步服务（纯接口拉取 + 完整一周 7 天专业分化模拟数据）
final class AgentPlanService {
    static let shared = AgentPlanService()
    private init() {}

    /// 从外部 Agent 拉取整周健身计划（GET {baseURL}/plan）
    func fetchLatestPlan(config: ExternalAgentConfig) async throws -> AgentFitnessPlanPayload {
        if config.useMockMode {
            try await Task.sleep(nanoseconds: 400_000_000)
            return Self.makeDefaultWeeklyMockPlan()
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

    // MARK: - 默认模拟数据：外部 Agent 排好的完整 7 天分化课表
    static func makeDefaultWeeklyMockPlan() -> AgentFitnessPlanPayload {
        let monday = DailyWorkoutPlan(
            id: "day-mon",
            weekday: 1,
            weekdayShort: "一",
            dayLabel: "周一",
            isRestDay: false,
            restDayAdvice: nil,
            sessions: [
                WorkoutSessionPlan(
                    id: "mon-push",
                    title: "推日 · 胸 / 肩 / 三头",
                    subtitle: "增肌分化 · 预计 45 分钟",
                    iconName: "dumbbell.fill",
                    estimatedMinutes: 45,
                    exercises: [
                        ExerciseItem(
                            id: "mon-ex-1",
                            name: "上斜哑铃卧推",
                            targetMuscle: "胸大肌上束",
                            sets: 4,
                            reps: "8-10次",
                            weightKg: 22.5,
                            rpeTarget: 8.0,
                            restSeconds: 90,
                            tempoHint: "下放 2s · 停顿 1s · 爆发推起",
                            coachingCue: "凳面调至 30°，沉肩锁背，肘角保持约 45°。",
                            pose: .pushing
                        ),
                        ExerciseItem(
                            id: "mon-ex-2",
                            name: "坐姿哑铃推举",
                            targetMuscle: "三角肌前 / 中束",
                            sets: 3,
                            reps: "10次",
                            weightKg: 15,
                            rpeTarget: 8.0,
                            restSeconds: 75,
                            tempoHint: "下放 2s · 垂直推起 1s",
                            coachingCue: "核心收紧避免腰椎反弓，顶端保持肩胛稳定。",
                            pose: .pushing
                        ),
                        ExerciseItem(
                            id: "mon-ex-3",
                            name: "绳索下压",
                            targetMuscle: "肱三头肌",
                            sets: 3,
                            reps: "12-15次",
                            weightKg: 20,
                            rpeTarget: 8.5,
                            restSeconds: 60,
                            tempoHint: "下压 1s · 顶峰收缩 1s · 慢回 2s",
                            coachingCue: "大臂贴紧身体两侧固定，底端充分展开绳索。",
                            pose: .pulling
                        )
                    ]
                ),
                WorkoutSessionPlan(
                    id: "mon-core",
                    title: "核心抗伸展加练",
                    subtitle: "收尾核心 · 预计 10 分钟",
                    iconName: "figure.core.training",
                    estimatedMinutes: 10,
                    exercises: [
                        ExerciseItem(
                            id: "mon-core-1",
                            name: "仰卧卷腹",
                            targetMuscle: "腹直肌上束",
                            sets: 3,
                            reps: "15次",
                            weightKg: 0,
                            rpeTarget: 7.5,
                            restSeconds: 45,
                            tempoHint: "卷起 1s · 顶峰呼气 · 慢放 2s",
                            coachingCue: "下背紧贴垫面，用腹部折叠带动肩胛骨离地。",
                            pose: .core
                        )
                    ]
                )
            ]
        )

        let tuesday = DailyWorkoutPlan(
            id: "day-tue",
            weekday: 2,
            weekdayShort: "二",
            dayLabel: "周二",
            isRestDay: false,
            restDayAdvice: nil,
            sessions: [
                WorkoutSessionPlan(
                    id: "tue-pull",
                    title: "拉日 · 背部 / 二头 / 后束",
                    subtitle: "厚度与宽度 · 预计 45 分钟",
                    iconName: "figure.strengthtraining.traditional",
                    estimatedMinutes: 45,
                    exercises: [
                        ExerciseItem(
                            id: "tue-ex-1",
                            name: "高位下拉",
                            targetMuscle: "背阔肌上外侧",
                            sets: 4,
                            reps: "10次",
                            weightKg: 45,
                            rpeTarget: 8.0,
                            restSeconds: 90,
                            tempoHint: "下拉 1s · 沉肩夹背 · 慢放 2s",
                            coachingCue: "先下沉肩胛骨再屈肘拉向锁骨，避免手臂借力。",
                            pose: .pulling
                        ),
                        ExerciseItem(
                            id: "tue-ex-2",
                            name: "坐姿划船",
                            targetMuscle: "中下斜方 / 菱形肌",
                            sets: 4,
                            reps: "10-12次",
                            weightKg: 40,
                            rpeTarget: 8.0,
                            restSeconds: 75,
                            tempoHint: "后拉 1s · 夹背 1s · 控制回放 2s",
                            coachingCue: "挺胸稳住躯干，肘部贴身向后拉至下腹两侧。",
                            pose: .pulling
                        ),
                        ExerciseItem(
                            id: "tue-ex-3",
                            name: "哑铃交替弯举",
                            targetMuscle: "肱二头肌",
                            sets: 3,
                            reps: "12次/侧",
                            weightKg: 10,
                            rpeTarget: 8.5,
                            restSeconds: 60,
                            tempoHint: "上举 1s · 旋外顶峰 · 下放 2s",
                            coachingCue: "大臂固定在身体两侧，避免身体前后晃动借力。",
                            pose: .pushing
                        )
                    ]
                )
            ]
        )

        let wednesday = DailyWorkoutPlan(
            id: "day-wed",
            weekday: 3,
            weekdayShort: "三",
            dayLabel: "周三",
            isRestDay: true,
            restDayAdvice: "今日为 Agent 安排的主动恢复日：建议 20 分钟轻度散步或泡沫轴放松，保持 8 小时睡眠，不中断连胜。",
            sessions: []
        )

        let thursday = DailyWorkoutPlan(
            id: "day-thu",
            weekday: 4,
            weekdayShort: "四",
            dayLabel: "周四",
            isRestDay: false,
            restDayAdvice: nil,
            sessions: [
                WorkoutSessionPlan(
                    id: "thu-leg",
                    title: "腿日 · 股四 / 臀腿力量",
                    subtitle: "下肢主导 · 预计 50 分钟",
                    iconName: "figure.walk",
                    estimatedMinutes: 50,
                    exercises: [
                        ExerciseItem(
                            id: "thu-ex-1",
                            name: "高杠深蹲",
                            targetMuscle: "股四头肌 / 臀大肌",
                            sets: 4,
                            reps: "6-8次",
                            weightKg: 70,
                            rpeTarget: 8.5,
                            restSeconds: 120,
                            tempoHint: "下蹲 3s · 底部稳住 · 爆发起身",
                            coachingCue: "核心吸气绷紧，膝盖顺脚尖方向打开，蹲至大腿平行地面。",
                            pose: .squatting
                        ),
                        ExerciseItem(
                            id: "thu-ex-2",
                            name: "罗马尼亚硬拉",
                            targetMuscle: "腘绳肌 / 臀大肌",
                            sets: 3,
                            reps: "10次",
                            weightKg: 60,
                            rpeTarget: 8.0,
                            restSeconds: 90,
                            tempoHint: "屈髋 3s · 感受后链拉伸 · 夹臀起身",
                            coachingCue: "保持脊柱中立，杠铃贴紧大腿前侧下放至膝下。",
                            pose: .squatting
                        ),
                        ExerciseItem(
                            id: "thu-ex-3",
                            name: "保加利亚分腿蹲",
                            targetMuscle: "单侧臀腿稳定",
                            sets: 3,
                            reps: "10次/侧",
                            weightKg: 14,
                            rpeTarget: 8.0,
                            restSeconds: 75,
                            tempoHint: "慢下 2s · 前脚跟发力起身",
                            coachingCue: "躯干略微前倾，重心稳压在前脚掌中后部。",
                            pose: .squatting
                        )
                    ]
                )
            ]
        )

        let friday = DailyWorkoutPlan(
            id: "day-fri",
            weekday: 5,
            weekdayShort: "五",
            dayLabel: "周五",
            isRestDay: false,
            restDayAdvice: nil,
            sessions: [
                WorkoutSessionPlan(
                    id: "fri-upper",
                    title: "上肢综合 · 泵感与细节",
                    subtitle: "肩背雕刻 · 预计 40 分钟",
                    iconName: "flame.fill",
                    estimatedMinutes: 40,
                    exercises: [
                        ExerciseItem(
                            id: "fri-ex-1",
                            name: "哑铃侧平举",
                            targetMuscle: "三角肌中束",
                            sets: 4,
                            reps: "15次",
                            weightKg: 7.5,
                            rpeTarget: 8.5,
                            restSeconds: 45,
                            tempoHint: "上抬 1s · 略停 · 慢放 2s",
                            coachingCue: "手肘微屈，向斜前方 30° 抬起至与肩同高即可。",
                            pose: .pushing
                        ),
                        ExerciseItem(
                            id: "fri-ex-2",
                            name: "绳索面拉",
                            targetMuscle: "三角肌后束 / 肩袖",
                            sets: 3,
                            reps: "15次",
                            weightKg: 15,
                            rpeTarget: 7.5,
                            restSeconds: 45,
                            tempoHint: "后拉外旋 1s · 慢回 2s",
                            coachingCue: "拉向眉心位置并顺势外旋手腕，强化肩关节稳定。",
                            pose: .pulling
                        )
                    ]
                )
            ]
        )

        let saturday = DailyWorkoutPlan(
            id: "day-sat",
            weekday: 6,
            weekdayShort: "六",
            dayLabel: "周六",
            isRestDay: false,
            restDayAdvice: nil,
            sessions: [
                WorkoutSessionPlan(
                    id: "sat-core",
                    title: "核心稳态 + Zone 2 有氧",
                    subtitle: "心肺与核心 · 预计 30 分钟",
                    iconName: "heart.circle.fill",
                    estimatedMinutes: 30,
                    exercises: [
                        ExerciseItem(
                            id: "sat-ex-1",
                            name: "死虫式核心抗伸展",
                            targetMuscle: "腹横肌 / 深层核心",
                            sets: 3,
                            reps: "12次/侧",
                            weightKg: 0,
                            rpeTarget: 7.0,
                            restSeconds: 45,
                            tempoHint: "缓慢交替伸展 3s · 保持呼吸",
                            coachingCue: "腰部全程贴紧地面不留缝隙，控制对侧手脚伸展。",
                            pose: .core
                        )
                    ]
                )
            ]
        )

        let sunday = DailyWorkoutPlan(
            id: "day-sun",
            weekday: 7,
            weekdayShort: "日",
            dayLabel: "周日",
            isRestDay: true,
            restDayAdvice: "周日完全休息，外部 Agent 将在今晚根据本周完成度自动生成下周渐进超负荷课表。",
            sessions: []
        )

        return AgentFitnessPlanPayload(
            planVersion: "v2.0-weekly-ppl",
            updatedByAgent: "CoachAgent-Pro",
            updatedAt: Date(),
            greeting: "早安，按计划稳步推进！",
            agentNote: "本周已按推/拉/休/腿/上肢/核心排好，周三与周日为恢复保护日。",
            weeklyDays: [monday, tuesday, wednesday, thursday, friday, saturday, sunday],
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
