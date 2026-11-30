import Foundation

/// 外部 Agent 计划同步服务（内置用户真实的 3 天哑铃专业上下肢分化课表 + 标准 REST 接口）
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

    // MARK: - 默认整周课表：Gemini 定制 3 天哑铃上下肢分化（一/三/五训练，二/四/六/日恢复）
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
                    id: "mon-upper-a",
                    title: "上肢 A · 胸 / 背 / 肩 / 臂",
                    subtitle: "哑铃分化 · 5 个动作 · 约 50 分钟",
                    iconName: "dumbbell.fill",
                    estimatedMinutes: 50,
                    exercises: [
                        ExerciseItem(
                            id: "ua-1",
                            name: "平板哑铃卧推",
                            targetMuscle: "胸大肌中束",
                            sets: 3,
                            reps: "8-12次（单手）",
                            weightKg: 7.5,
                            rpeTarget: 8.0,
                            restSeconds: 150,
                            tempoHint: "下放 2s · 底部微停 · 推起 1s",
                            coachingCue: "参考单手 7.5–10 kg，沉肩收胛，肘角约 45° 不耸肩。",
                            pose: .pushing,
                            usdzModelName: "bench_press"
                        ),
                        ExerciseItem(
                            id: "ua-2",
                            name: "单臂哑铃划船（手膝扶凳）",
                            targetMuscle: "背阔肌 / 中背",
                            sets: 3,
                            reps: "8-12次/侧（单手）",
                            weightKg: 10.0,
                            rpeTarget: 8.0,
                            restSeconds: 120,
                            tempoHint: "向髋部后拉 1s · 夹背 · 慢放 2s",
                            coachingCue: "参考单手 10–12.5 kg，背部平直，肘部贴身向后上方提拉。",
                            pose: .pulling,
                            usdzModelName: "one_arm_row"
                        ),
                        ExerciseItem(
                            id: "ua-3",
                            name: "坐姿哑铃推举（靠背 80°）",
                            targetMuscle: "三角肌前 / 中束",
                            sets: 3,
                            reps: "8-12次（单手）",
                            weightKg: 5.0,
                            rpeTarget: 8.0,
                            restSeconds: 120,
                            tempoHint: "垂直推起 1s · 控制下放 2s",
                            coachingCue: "参考单手 5–7.5 kg，肘部略微前收 20°，核心收紧贴紧靠背。",
                            pose: .pushing,
                            usdzModelName: "shoulder_press"
                        ),
                        ExerciseItem(
                            id: "ua-4",
                            name: "站姿哑铃弯举",
                            targetMuscle: "肱二头肌",
                            sets: 3,
                            reps: "10-12次（单手）",
                            weightKg: 5.0,
                            rpeTarget: 8.0,
                            restSeconds: 90,
                            tempoHint: "弯举 1s · 顶峰挤压 · 慢放 2s",
                            coachingCue: "参考单手 5 kg，大臂贴紧体侧固定，避免身体前后晃动借力。",
                            pose: .pushing,
                            usdzModelName: "bicep_curl"
                        ),
                        ExerciseItem(
                            id: "ua-5",
                            name: "俯卧上斜反向飞鸟（30° 凳）",
                            targetMuscle: "三角肌后束",
                            sets: 3,
                            reps: "12-15次（单手）",
                            weightKg: 2.5,
                            rpeTarget: 8.0,
                            restSeconds: 90,
                            tempoHint: "外展 1s · 顶峰停 1s · 慢回 2s",
                            coachingCue: "参考单手 2–3 kg，胸贴 30° 斜凳，沉肩以肩后束发力向两侧打开。",
                            pose: .pulling,
                            usdzModelName: "reverse_fly"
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
            isRestDay: true,
            restDayAdvice: "上肢 A 练后恢复日：注意补充优质蛋白与睡眠，可做 10 分钟肩胸拉伸。",
            sessions: []
        )

        let wednesday = DailyWorkoutPlan(
            id: "day-wed",
            weekday: 3,
            weekdayShort: "三",
            dayLabel: "周三",
            isRestDay: false,
            restDayAdvice: nil,
            sessions: [
                WorkoutSessionPlan(
                    id: "wed-lower-core",
                    title: "下肢 + 核心力量",
                    subtitle: "臀腿与稳定 · 5 个动作 · 约 55 分钟",
                    iconName: "figure.walk",
                    estimatedMinutes: 55,
                    exercises: [
                        ExerciseItem(
                            id: "lc-1",
                            name: "哑铃高脚杯深蹲",
                            targetMuscle: "股四头肌 / 臀大肌",
                            sets: 3,
                            reps: "8-12次（单只）",
                            weightKg: 15.0,
                            rpeTarget: 8.0,
                            restSeconds: 150,
                            tempoHint: "下蹲 3s · 底部稳住 · 站起 1s",
                            coachingCue: "参考单只 15–17.5 kg，双手托举哑铃于胸前，膝盖顺脚尖方向打开。",
                            pose: .squatting,
                            usdzModelName: "goblet_squat"
                        ),
                        ExerciseItem(
                            id: "lc-2",
                            name: "哑铃罗马尼亚硬拉（RDL）",
                            targetMuscle: "腘绳肌 / 臀大肌",
                            sets: 3,
                            reps: "8-12次（单手）",
                            weightKg: 10.0,
                            rpeTarget: 8.0,
                            restSeconds: 150,
                            tempoHint: "屈髋推臀 3s · 夹臀起身 1s",
                            coachingCue: "参考单手 10–12.5 kg，哑铃贴紧大腿前侧滑下，保持脊柱中立。",
                            pose: .squatting,
                            usdzModelName: "rdl"
                        ),
                        ExerciseItem(
                            id: "lc-3",
                            name: "保加利亚分腿蹲（后脚搭凳）",
                            targetMuscle: "单侧臀腿力量",
                            sets: 3,
                            reps: "8-10次/侧（单手）",
                            weightKg: 5.0,
                            rpeTarget: 8.5,
                            restSeconds: 120,
                            tempoHint: "慢下 2s · 前脚跟稳推起身",
                            coachingCue: "参考单手 5–7.5 kg，躯干微微前倾，重心稳压在前脚中后部。",
                            pose: .squatting,
                            usdzModelName: "split_squat"
                        ),
                        ExerciseItem(
                            id: "lc-4",
                            name: "哑铃臀推（上背靠凳）",
                            targetMuscle: "臀大肌",
                            sets: 3,
                            reps: "10-12次（单只）",
                            weightKg: 15.0,
                            rpeTarget: 8.0,
                            restSeconds: 120,
                            tempoHint: "顶髋 1s · 顶峰夹臀 1s · 慢放 2s",
                            coachingCue: "参考单只 15–20 kg 压于髋部，下巴微收，顶起时小腿垂直地面。",
                            pose: .core,
                            usdzModelName: "hip_thrust"
                        ),
                        ExerciseItem(
                            id: "lc-5",
                            name: "死虫式 或 平板支撑",
                            targetMuscle: "深层核心 / 腹横肌",
                            sets: 3,
                            reps: "1 组（至力竭前保留 1-2 次）",
                            weightKg: 0,
                            rpeTarget: 7.5,
                            restSeconds: 90,
                            tempoHint: "全程匀速呼吸 · 保持骨盆稳定",
                            coachingCue: "自重训练，死虫式保持下背紧贴地面，平板支撑避免塌腰。",
                            pose: .core,
                            usdzModelName: "plank"
                        )
                    ]
                )
            ]
        )

        let thursday = DailyWorkoutPlan(
            id: "day-thu",
            weekday: 4,
            weekdayShort: "四",
            dayLabel: "周四",
            isRestDay: true,
            restDayAdvice: "下肢练后恢复日：建议轻度散步 15–20 分钟促进腿部血液循环。",
            sessions: []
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
                    id: "fri-upper-b",
                    title: "上肢 B · 上胸 / 背 / 侧束 / 手臂",
                    subtitle: "哑铃分化 · 5 个动作 · 约 45 分钟",
                    iconName: "flame.fill",
                    estimatedMinutes: 45,
                    exercises: [
                        ExerciseItem(
                            id: "ub-1",
                            name: "上斜哑铃卧推（靠背 30°）",
                            targetMuscle: "胸大肌上束",
                            sets: 3,
                            reps: "8-12次（单手）",
                            weightKg: 7.5,
                            rpeTarget: 8.0,
                            restSeconds: 150,
                            tempoHint: "下放 2s · 爆发推起 1s",
                            coachingCue: "参考单手 7.5–10 kg，靠背调至 30°，感受上胸充分拉伸与收缩。",
                            pose: .pushing,
                            usdzModelName: "incline_press"
                        ),
                        ExerciseItem(
                            id: "ub-2",
                            name: "俯卧上斜划船（胸贴 30° 凳）",
                            targetMuscle: "中背 / 背阔肌",
                            sets: 3,
                            reps: "10-12次（单手）",
                            weightKg: 7.5,
                            rpeTarget: 8.0,
                            restSeconds: 120,
                            tempoHint: "后拉夹背 1s · 慢放 2s",
                            coachingCue: "参考单手 7.5–10 kg，胸紧贴斜凳消除腰部借力，专注背部收缩。",
                            pose: .pulling,
                            usdzModelName: "chest_supported_row"
                        ),
                        ExerciseItem(
                            id: "ub-3",
                            name: "哑铃侧平举",
                            targetMuscle: "三角肌中束",
                            sets: 3,
                            reps: "12-15次（单手）",
                            weightKg: 3.0,
                            rpeTarget: 8.5,
                            restSeconds: 90,
                            tempoHint: "抬至肩高 1s · 控制慢放 2s",
                            coachingCue: "参考单手 3–4 kg，手肘微屈向斜前方 30° 抬起，切忌耸肩。",
                            pose: .pushing,
                            usdzModelName: "lateral_raise"
                        ),
                        ExerciseItem(
                            id: "ub-4",
                            name: "仰卧哑铃臂屈伸（三头）",
                            targetMuscle: "肱三头肌长头",
                            sets: 3,
                            reps: "10-15次（单手）",
                            weightKg: 4.0,
                            rpeTarget: 8.0,
                            restSeconds: 90,
                            tempoHint: "慢放至耳侧 2s · 伸肘发力 1s",
                            coachingCue: "参考单手 4–5 kg，固定大臂角度不动，纯靠肘关节屈伸发力。",
                            pose: .pushing,
                            usdzModelName: "skull_crusher"
                        ),
                        ExerciseItem(
                            id: "ub-5",
                            name: "哑铃锤式弯举（二头 + 小臂）",
                            targetMuscle: "肱肌 / 肱桡肌",
                            sets: 2,
                            reps: "10-12次（单手）",
                            weightKg: 5.0,
                            rpeTarget: 8.0,
                            restSeconds: 90,
                            tempoHint: "对握上举 1s · 控制下放 2s",
                            coachingCue: "参考单手 5–6 kg，掌心相对中立握法，强化二头外侧与小臂握力。",
                            pose: .pushing,
                            usdzModelName: "bicep_curl"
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
            isRestDay: true,
            restDayAdvice: "周末主动恢复日：可根据体感安排户外步行、拉伸或完全休息。",
            sessions: []
        )

        let sunday = DailyWorkoutPlan(
            id: "day-sun",
            weekday: 7,
            weekdayShort: "日",
            dayLabel: "周日",
            isRestDay: true,
            restDayAdvice: "本周 3 次分化已完成，等待外部 Agent 根据训练日志更新下周目标重量。",
            sessions: []
        )

        return AgentFitnessPlanPayload(
            planVersion: "v2.1-gemini-dumbbell-3day",
            updatedByAgent: "Gemini Coach",
            updatedAt: Date(),
            greeting: "早安，今天稳扎稳打！",
            agentNote: "本周 3 天哑铃上下肢分化已就绪：周一上肢 A · 周三下肢核心 · 周五上肢 B。",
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
