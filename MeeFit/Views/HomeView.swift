import SwiftUI

/// 首页：每周 7 天计划日历 + 亮蓝主训练卡片 + 当日动作清单预览（延续 Mee 冰蓝视觉语言）
struct HomeView: View {
    @Bindable var store: MeeFitStore
    @State private var launchTarget: WorkoutLaunchTarget?
    @State private var showStreakSheet = false
    @State private var showProgressSheet = false
    @State private var showCustomizeSheet = false
    @State private var showSettingsSheet = false
    @State private var hapticTrigger = 0

    struct WorkoutLaunchTarget: Identifiable {
        let id = UUID()
        let sessionId: String
        let startIndex: Int
    }

    var body: some View {
        ZStack {
            MeeTheme.skyBackground.ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) {
                    topBar
                    greetingHeader
                    weeklyCalendarStrip

                    if let day = store.selectedDayPlan {
                        if day.isRestDay {
                            restDayCard(day)
                        } else if let primary = day.primarySession {
                            primaryHeroCard(primary)
                            exerciseChecklistBubble(primary)

                            // 当日次级训练卡片（如核心加练）
                            ForEach(day.sessions.dropFirst()) { session in
                                secondarySessionCard(session)
                            }
                        }
                    }

                    // 底部场景入口：嫩绿身体进展 & AI 分身外观定制
                    quickSceneRow
                }
                .padding(.horizontal, 20)
                .padding(.top, 10)
                .padding(.bottom, 32)
            }
        }
        .sensoryFeedback(.selection, trigger: hapticTrigger)
        .fullScreenCover(item: $launchTarget) { target in
            WorkoutSessionView(
                store: store,
                sessionId: target.sessionId,
                initialExerciseIndex: target.startIndex
            )
        }
        .sheet(isPresented: $showStreakSheet) {
            StreakSheetView(store: store)
                .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showProgressSheet) {
            BodyProgressView(store: store)
                .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showCustomizeSheet) {
            CustomizeTwinView(store: store)
                .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showSettingsSheet) {
            AgentSettingsView(store: store)
                .presentationDragIndicator(.visible)
        }
    }

    // MARK: - 顶栏（左侧火焰连胜胶囊 + 右侧 Agent 同步 / 设置圆钮）
    private var topBar: some View {
        HStack {
            Button {
                hapticTrigger += 1
                showStreakSheet = true
            } label: {
                HStack(spacing: 6) {
                    Text("🔥")
                        .font(.system(size: 16))
                    Text("\(store.streakDays) 天连胜")
                        .font(.system(size: 15, weight: .semibold, design: .rounded))
                        .foregroundStyle(MeeTheme.textPrimary)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 9)
                .background(Color.white)
                .clipShape(Capsule())
                .overlay(Capsule().stroke(MeeTheme.softBlueBorder, lineWidth: 1))
                .shadow(color: Color.black.opacity(0.04), radius: 6, y: 2)
            }

            Spacer()

            HStack(spacing: 10) {
                Button {
                    hapticTrigger += 1
                    Task { await store.syncFromExternalAgent() }
                } label: {
                    Group {
                        if store.isSyncingAgent {
                            ProgressView().scaleEffect(0.8)
                        } else {
                            Image(systemName: "arrow.triangle.2.circlepath")
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(MeeTheme.brandBlue)
                        }
                    }
                    .frame(width: 40, height: 40)
                    .background(Color.white)
                    .clipShape(Circle())
                    .overlay(Circle().stroke(MeeTheme.softBlueBorder, lineWidth: 1))
                    .shadow(color: Color.black.opacity(0.04), radius: 6, y: 2)
                }

                Button {
                    hapticTrigger += 1
                    showSettingsSheet = true
                } label: {
                    Image(systemName: "hexagon")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundStyle(MeeTheme.textPrimary)
                        .frame(width: 40, height: 40)
                        .background(Color.white)
                        .clipShape(Circle())
                        .overlay(Circle().stroke(MeeTheme.softBlueBorder, lineWidth: 1))
                        .shadow(color: Color.black.opacity(0.04), radius: 6, y: 2)
                }
            }
        }
    }

    // MARK: - 问候语与外部 Agent 版本提示
    private var greetingHeader: some View {
        VStack(spacing: 5) {
            Text(store.plan.greeting)
                .font(.system(size: 16, weight: .semibold, design: .rounded))
                .foregroundStyle(MeeTheme.greetingBlue)

            HStack(spacing: 5) {
                Image(systemName: "sparkles")
                    .font(.system(size: 11, weight: .bold))
                Text("\(store.plan.updatedByAgent)：\(store.plan.agentNote)")
                    .font(.system(size: 12, weight: .medium))
                    .lineLimit(2)
                    .multilineTextAlignment(.center)
            }
            .foregroundStyle(MeeTheme.textSecondary)
            .padding(.horizontal, 8)
        }
    }

    // MARK: - 本周 7 天可切换计划日历条（一 ~ 日）
    private var weeklyCalendarStrip: some View {
        HStack(spacing: 6) {
            ForEach(store.plan.weeklyDays) { day in
                let isSelected = (day.weekday == store.selectedWeekday)
                Button {
                    hapticTrigger += 1
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                        store.selectedWeekday = day.weekday
                    }
                } label: {
                    VStack(spacing: 6) {
                        Text(day.weekdayShort)
                            .font(.system(size: 14, weight: isSelected ? .bold : .semibold, design: .rounded))
                            .foregroundStyle(isSelected ? Color.white : MeeTheme.textPrimary)

                        Circle()
                            .fill(dotColor(for: day, isSelected: isSelected))
                            .frame(width: 6, height: 6)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(isSelected ? MeeTheme.brandBlue : Color.white)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(isSelected ? Color.clear : MeeTheme.softBlueBorder, lineWidth: 1)
                    )
                    .shadow(color: isSelected ? MeeTheme.brandBlue.opacity(0.25) : Color.clear, radius: 6, y: 3)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func dotColor(for day: DailyWorkoutPlan, isSelected: Bool) -> Color {
        if isSelected {
            return day.isRestDay ? Color.white.opacity(0.75) : MeeTheme.ringYellow
        }
        return day.isRestDay ? MeeTheme.softBlueBorder : MeeTheme.brandBlue.opacity(0.75)
    }

    // MARK: - 亮蓝渐变主训练卡片
    private func primaryHeroCard(_ session: WorkoutSessionPlan) -> some View {
        Button {
            hapticTrigger += 1
            launchTarget = WorkoutLaunchTarget(sessionId: session.id, startIndex: 0)
        } label: {
            HStack(spacing: 14) {
                ZStack {
                    Circle()
                        .fill(Color.white.opacity(0.22))
                        .frame(width: 44, height: 44)
                    Image(systemName: session.iconName)
                        .font(.system(size: 19, weight: .semibold))
                        .foregroundStyle(.white)
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text(session.title)
                        .font(.system(size: 20, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                    Text(session.subtitle)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(Color.white.opacity(0.85))
                }

                Spacer()

                ZStack {
                    Circle()
                        .stroke(Color.white.opacity(0.28), lineWidth: 4.5)
                    Circle()
                        .trim(from: 0, to: max(session.progressRatio, 0.08))
                        .stroke(MeeTheme.ringYellow, style: StrokeStyle(lineWidth: 4.5, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                    Text("\(session.completedCount)/\(session.totalCount)")
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                }
                .frame(width: 48, height: 48)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 22)
            .background(MeeTheme.heroCardGradient)
            .clipShape(RoundedRectangle(cornerRadius: MeeTheme.cardRadius, style: .continuous))
            .shadow(color: MeeTheme.brandBlue.opacity(0.3), radius: 18, y: 10)
        }
        .buttonStyle(.plain)
    }

    // MARK: - 带尖角的当日动作清单卡片（取代原来的器械选择气泡）
    private func exerciseChecklistBubble(_ session: WorkoutSessionPlan) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            TrianglePointer()
                .fill(Color.white)
                .frame(width: 24, height: 11)
                .padding(.leading, 38)
                .zIndex(1)

            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("今日安排动作")
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .foregroundStyle(MeeTheme.textPrimary)
                    Spacer()
                    Text("共 \(session.exercises.count) 个动作 · \(session.estimatedMinutes) 分钟")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(MeeTheme.textSecondary)
                }

                VStack(spacing: 10) {
                    ForEach(Array(session.exercises.enumerated()), id: \.element.id) { idx, ex in
                        Button {
                            hapticTrigger += 1
                            launchTarget = WorkoutLaunchTarget(sessionId: session.id, startIndex: idx)
                        } label: {
                            HStack(spacing: 12) {
                                ZStack {
                                    Circle()
                                        .fill(ex.isCompleted ? MeeTheme.vitalityGreenSoft : MeeTheme.softBlueFill)
                                        .frame(width: 34, height: 34)
                                    if ex.isCompleted {
                                        Image(systemName: "checkmark")
                                            .font(.system(size: 13, weight: .bold))
                                            .foregroundStyle(MeeTheme.vitalityGreen)
                                    } else {
                                        Text("\(idx + 1)")
                                            .font(.system(size: 14, weight: .bold, design: .rounded))
                                            .foregroundStyle(MeeTheme.brandBlue)
                                    }
                                }

                                VStack(alignment: .leading, spacing: 2) {
                                    Text(ex.name)
                                        .font(.system(size: 15, weight: .bold, design: .rounded))
                                        .foregroundStyle(MeeTheme.textPrimary)
                                    Text("\(ex.sets)组 · \(ex.targetSpecText)")
                                        .font(.system(size: 12, weight: .medium))
                                        .foregroundStyle(MeeTheme.textSecondary)
                                }

                                Spacer()

                                Image(systemName: "chevron.right")
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(MeeTheme.textSecondary.opacity(0.6))
                            }
                            .padding(.horizontal, 14)
                            .padding(.vertical, 12)
                            .background(MeeTheme.optionIdleBg)
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                }

                Button {
                    hapticTrigger += 1
                    let firstIncomplete = session.exercises.firstIndex(where: { !$0.isCompleted }) ?? 0
                    launchTarget = WorkoutLaunchTarget(sessionId: session.id, startIndex: firstIncomplete)
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "play.fill")
                            .font(.system(size: 13))
                        Text("开始今日训练")
                            .font(.system(size: 15, weight: .bold, design: .rounded))
                    }
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(MeeTheme.brandBlue)
                    .clipShape(Capsule())
                }
                .padding(.top, 2)
            }
            .padding(20)
            .background(Color.white)
            .clipShape(RoundedRectangle(cornerRadius: MeeTheme.cardRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: MeeTheme.cardRadius, style: .continuous)
                    .stroke(MeeTheme.softBlueBorder, lineWidth: 1)
            )
            .shadow(color: MeeTheme.brandBlue.opacity(0.08), radius: 16, y: 8)
        }
        .padding(.top, -4)
    }

    // MARK: - 休息日专属卡片（周三 / 周日）
    private func restDayCard(_ day: DailyWorkoutPlan) -> some View {
        VStack(spacing: 14) {
            AITwinAvatarView(appearance: store.appearance, pose: .idle, size: 138)

            HStack(spacing: 6) {
                Image(systemName: "snowflake")
                    .font(.system(size: 13, weight: .bold))
                Text("\(day.dayLabel) · Agent 主动恢复日")
                    .font(.system(size: 14, weight: .bold, design: .rounded))
            }
            .foregroundStyle(MeeTheme.brandBlue)
            .padding(.horizontal, 14)
            .padding(.vertical, 6)
            .background(MeeTheme.softBlueFill)
            .clipShape(Capsule())

            Text(day.restDayAdvice ?? "好好休息，让肌肉充分超量恢复。")
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(MeeTheme.textSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 12)
        }
        .padding(.vertical, 24)
        .padding(.horizontal, 20)
        .frame(maxWidth: .infinity)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: MeeTheme.cardRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: MeeTheme.cardRadius, style: .continuous)
                .stroke(MeeTheme.softBlueBorder, lineWidth: 1)
        )
        .shadow(color: MeeTheme.brandBlue.opacity(0.06), radius: 14, y: 6)
    }

    // MARK: - 当日次级训练卡片
    private func secondarySessionCard(_ session: WorkoutSessionPlan) -> some View {
        Button {
            hapticTrigger += 1
            launchTarget = WorkoutLaunchTarget(sessionId: session.id, startIndex: 0)
        } label: {
            HStack(spacing: 14) {
                ZStack {
                    Circle()
                        .fill(MeeTheme.softBlueFill)
                        .frame(width: 42, height: 42)
                    Image(systemName: session.iconName)
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(MeeTheme.brandBlue)
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text(session.title)
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .foregroundStyle(MeeTheme.textPrimary)
                    Text(session.subtitle)
                        .font(.system(size: 13))
                        .foregroundStyle(MeeTheme.textSecondary)
                }

                Spacer()

                Text("\(session.completedCount)/\(session.totalCount)")
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundStyle(MeeTheme.brandBlue)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(MeeTheme.softBlueFill)
                    .clipShape(Capsule())
            }
            .padding(18)
            .background(Color.white)
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .stroke(MeeTheme.softBlueBorder, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }

    // MARK: - 底部场景入口卡片（嫩绿身体趋势 + AI 分身定制）
    private var quickSceneRow: some View {
        HStack(spacing: 12) {
            Button {
                hapticTrigger += 1
                showProgressSheet = true
            } label: {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Image(systemName: "chart.line.uptrend.xyaxis")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundStyle(MeeTheme.vitalityGreen)
                        Spacer()
                        Text("+\(String(format: "%.1f", store.plan.strengthScoreDeltaPercent))%")
                            .font(.system(size: 13, weight: .bold, design: .rounded))
                            .foregroundStyle(MeeTheme.vitalityGreen)
                    }
                    Text("身体进展")
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .foregroundStyle(MeeTheme.textPrimary)
                    Text("查看力量与容量曲线")
                        .font(.system(size: 12))
                        .foregroundStyle(MeeTheme.textSecondary)
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(MeeTheme.vitalityGreenSoft.opacity(0.65))
                .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            }
            .buttonStyle(.plain)

            Button {
                hapticTrigger += 1
                showCustomizeSheet = true
            } label: {
                HStack(spacing: 8) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("AI 分身")
                            .font(.system(size: 15, weight: .bold, design: .rounded))
                            .foregroundStyle(MeeTheme.textPrimary)
                        Text("定制外观与体态")
                            .font(.system(size: 12))
                            .foregroundStyle(MeeTheme.textSecondary)
                    }
                    Spacer(minLength: 0)
                    AITwinAvatarView(appearance: store.appearance, pose: .idle, size: 54, isAnimating: false)
                }
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.white)
                .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .stroke(MeeTheme.softBlueBorder, lineWidth: 1)
                )
            }
            .buttonStyle(.plain)
        }
    }
}

private struct TrianglePointer: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.midX, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        p.closeSubpath()
        return p
    }
}
