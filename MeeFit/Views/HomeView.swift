import SwiftUI

/// 首页时间线与场景选择气泡（1:1 复刻图 2 视觉结构与交互）
struct HomeView: View {
    @Bindable var store: MeeFitStore
    @State private var activeSession: WorkoutSessionPlan?
    @State private var showStreakSheet = false
    @State private var showProgressSheet = false
    @State private var showChatSheet = false
    @State private var showCustomizeSheet = false
    @State private var showSettingsSheet = false
    @State private var hapticTrigger = 0

    var body: some View {
        ZStack {
            MeeTheme.skyBackground.ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 18) {
                    topBar
                    greetingHeader

                    if let primary = store.primarySession {
                        primaryHeroCard(primary)
                        modeSelectionBubble(primary)
                    }

                    // 次级训练模块卡片（对应图 2 底部露出的 Midday break 卡片）
                    ForEach(store.plan.sessions.dropFirst()) { session in
                        secondarySessionCard(session)
                    }

                    // 场景快捷入口：嫩绿身体趋势 & 形象定制
                    quickSceneRow
                }
                .padding(.horizontal, 20)
                .padding(.top, 10)
                .padding(.bottom, 32)
            }
        }
        .sensoryFeedback(.selection, trigger: hapticTrigger)
        .fullScreenCover(item: $activeSession) { session in
            WorkoutSessionView(store: store, sessionId: session.id)
        }
        .sheet(isPresented: $showStreakSheet) {
            StreakSheetView(store: store)
                .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showProgressSheet) {
            BodyProgressView(store: store)
                .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showChatSheet) {
            ReflectChatView(store: store)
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

    // MARK: - 顶栏（左侧火焰连胜胶囊 + 右侧对话/设置圆钮）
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
                .overlay(
                    Capsule().stroke(MeeTheme.softBlueBorder, lineWidth: 1)
                )
                .shadow(color: Color.black.opacity(0.04), radius: 6, y: 2)
            }

            Spacer()

            HStack(spacing: 10) {
                circleIconButton(systemName: "envelope") {
                    showChatSheet = true
                }
                circleIconButton(systemName: "hexagon") {
                    showSettingsSheet = true
                }
            }
        }
    }

    private func circleIconButton(systemName: String, action: @escaping () -> Void) -> some View {
        Button {
            hapticTrigger += 1
            action()
        } label: {
            Image(systemName: systemName)
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(MeeTheme.textPrimary)
                .frame(width: 40, height: 40)
                .background(Color.white)
                .clipShape(Circle())
                .overlay(Circle().stroke(MeeTheme.softBlueBorder, lineWidth: 1))
                .shadow(color: Color.black.opacity(0.04), radius: 6, y: 2)
        }
    }

    // MARK: - 居中浅蓝问候语 + 外部 Agent 动态提示
    private var greetingHeader: some View {
        VStack(spacing: 6) {
            Text(store.plan.greeting)
                .font(.system(size: 16, weight: .semibold, design: .rounded))
                .foregroundStyle(MeeTheme.greetingBlue)

            HStack(spacing: 6) {
                Image(systemName: "sparkles")
                    .font(.system(size: 11, weight: .bold))
                Text("\(store.plan.updatedByAgent)：\(store.plan.agentNote)")
                    .font(.system(size: 12, weight: .medium))
                    .lineLimit(2)
                    .multilineTextAlignment(.center)
            }
            .foregroundStyle(MeeTheme.textSecondary)
            .padding(.horizontal, 12)
        }
        .padding(.top, 4)
    }

    // MARK: - 亮蓝渐变主训练卡片（对应图 2 Morning boost 卡片）
    private func primaryHeroCard(_ session: WorkoutSessionPlan) -> some View {
        Button {
            hapticTrigger += 1
            activeSession = session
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

                // 右侧黄色高亮进度环（2/3 风格）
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
            .shadow(color: MeeTheme.brandBlue.opacity(0.32), radius: 18, y: 10)
        }
        .buttonStyle(.plain)
    }

    // MARK: - 带向上尖角的白色弹出选择气泡（对应图 2 What position should we start in?）
    private func modeSelectionBubble(_ session: WorkoutSessionPlan) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            // 顶部小尖角
            TrianglePointer()
                .fill(Color.white)
                .frame(width: 24, height: 12)
                .padding(.leading, 38)
                .zIndex(1)

            VStack(spacing: 14) {
                Text(session.modeQuestion)
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                    .foregroundStyle(MeeTheme.textPrimary)
                    .padding(.top, 4)

                VStack(spacing: 10) {
                    ForEach(session.modeOptions, id: \.self) { option in
                        let isSelected = (session.selectedMode == option)
                        Button {
                            hapticTrigger += 1
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                                store.selectMode(sessionId: session.id, mode: option)
                            }
                        } label: {
                            Text(option)
                                .font(.system(size: 16, weight: .semibold, design: .rounded))
                                .foregroundStyle(isSelected ? Color.white : MeeTheme.textPrimary)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 16)
                                .background(isSelected ? MeeTheme.brandBlue : MeeTheme.optionIdleBg)
                                .clipShape(Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }

                // 快捷开练按钮
                Button {
                    hapticTrigger += 1
                    activeSession = session
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "play.fill")
                            .font(.system(size: 13))
                        Text("立即开始今日训练")
                            .font(.system(size: 14, weight: .bold, design: .rounded))
                    }
                    .foregroundStyle(MeeTheme.brandBlue)
                    .padding(.top, 4)
                }
            }
            .padding(22)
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

    // MARK: - 下方次级训练卡片（对应图 2 Midday break）
    private func secondarySessionCard(_ session: WorkoutSessionPlan) -> some View {
        Button {
            hapticTrigger += 1
            activeSession = session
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

    // MARK: - 底部场景入口卡片（嫩绿身体趋势 + AI 分身形象定制）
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
                    AITwinAvatarView(appearance: store.appearance, pose: .idle, size: 54)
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
