import SwiftUI
import Combine

/// 训练执行页 + 完成庆祝页（1:1 复刻图 1 大圆环计时交互 & 图 3 彩纸蓝卡庆祝态）
struct WorkoutSessionView: View {
    @Environment(\.dismiss) private var dismiss
    @Bindable var store: MeeFitStore
    let sessionId: String

    @State private var currentExerciseIndex: Int = 0
    @State private var remainingSeconds: Int = 90
    @State private var totalRestSeconds: Int = 90
    @State private var isTimerRunning: Bool = false
    @State private var isResting: Bool = false
    @State private var editableWeightKg: Double = 20
    @State private var showCelebration: Bool = false
    @State private var hapticSuccessTrigger = 0

    private let ticker = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    private var session: WorkoutSessionPlan? {
        store.plan.sessions.first(where: { $0.id == sessionId })
    }

    private var currentExercise: ExerciseItem? {
        guard let session, currentExerciseIndex < session.exercises.count else { return nil }
        return session.exercises[currentExerciseIndex]
    }

    var body: some View {
        ZStack {
            MeeTheme.skyBackground.ignoresSafeArea()

            if showCelebration {
                celebrationContent
            } else {
                activeWorkoutContent
            }
        }
        .sensoryFeedback(.success, trigger: hapticSuccessTrigger)
        .onAppear {
            loadCurrentExerciseDefaults()
        }
        .onDisappear {
            LiveActivityManager.shared.endWorkoutActivity()
        }
        .onReceive(ticker) { _ in
            guard isTimerRunning else { return }
            if remainingSeconds > 0 {
                remainingSeconds -= 1
            } else {
                isTimerRunning = false
                isResting = false
                hapticSuccessTrigger += 1
            }
        }
    }

    // MARK: - 顶部多段式进度条（对应图 3 顶部）
    private var topProgressBar: some View {
        HStack(spacing: 12) {
            Button {
                LiveActivityManager.shared.endWorkoutActivity()
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(MeeTheme.textPrimary)
                    .frame(width: 34, height: 34)
            }

            if let session {
                HStack(spacing: 6) {
                    ForEach(Array(session.exercises.enumerated()), id: \.element.id) { idx, ex in
                        Capsule()
                            .fill(idx <= currentExerciseIndex || ex.isCompleted ? MeeTheme.brandBlue : MeeTheme.softBlueBorder)
                            .frame(height: 5)
                    }
                }
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 8)
    }

    // MARK: - 训练执行主界面（图 1 复刻）
    private var activeWorkoutContent: some View {
        VStack(spacing: 0) {
            topProgressBar

            Spacer(minLength: 10)

            // 居中 AI Twin 动作演示
            if let exercise = currentExercise {
                VStack(spacing: 6) {
                    AITwinAvatarView(
                        appearance: store.appearance,
                        pose: isResting ? .idle : exercise.pose,
                        size: 205
                    )
                    Text(exercise.targetMuscle)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(MeeTheme.brandBlue)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 5)
                        .background(MeeTheme.softBlueFill)
                        .clipShape(Capsule())
                }
            }

            Spacer(minLength: 12)

            // 下半区大圆角白色浮层卡片（1:1 对齐图 1）
            if let exercise = currentExercise {
                VStack(spacing: 16) {
                    // 🔊 语音开关胶囊
                    Button {
                        store.voiceEnabled.toggle()
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: store.voiceEnabled ? "speaker.wave.2.fill" : "speaker.slash.fill")
                                .font(.system(size: 12, weight: .semibold))
                            Text(store.voiceEnabled ? "语音开" : "已静音")
                                .font(.system(size: 12, weight: .bold))
                        }
                        .foregroundStyle(MeeTheme.brandBlue)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 6)
                        .background(MeeTheme.softBlueFill)
                        .clipShape(Capsule())
                    }

                    // 动作大标题 + 组数与负重微调
                    VStack(spacing: 6) {
                        Text(isResting ? "组间休息，调整呼吸！" : exercise.name)
                            .font(.system(size: 26, weight: .bold, design: .rounded))
                            .foregroundStyle(MeeTheme.textPrimary)
                            .multilineTextAlignment(.center)

                        Text("第 \(min(exercise.completedSets + 1, exercise.sets)) / \(exercise.sets) 组 · \(exercise.targetSpecText)")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(MeeTheme.textSecondary)

                        Text(exercise.coachingCue)
                            .font(.system(size: 13))
                            .foregroundStyle(MeeTheme.textSecondary)
                            .multilineTextAlignment(.center)
                            .lineLimit(2)
                            .padding(.horizontal, 8)
                    }

                    // 专业健身微调条：负重快速增减
                    if exercise.weightKg > 0 {
                        HStack(spacing: 16) {
                            weightStepButton(delta: -2.5, label: "-2.5kg")
                            Text("\(formatWeight(editableWeightKg)) kg")
                                .font(.system(size: 16, weight: .bold, design: .rounded))
                                .foregroundStyle(MeeTheme.textPrimary)
                                .frame(minWidth: 74)
                            weightStepButton(delta: 2.5, label: "+2.5kg")
                        }
                        .padding(.vertical, 4)
                    }

                    // 底部三联控制区（图 1 核心：左重置 + 中大圆环计时 + 右暂停/开练）
                    HStack(spacing: 28) {
                        // 重置按钮
                        Button {
                            remainingSeconds = exercise.restSeconds
                            totalRestSeconds = max(exercise.restSeconds, 1)
                            isTimerRunning = false
                            isResting = false
                        } label: {
                            Image(systemName: "arrow.counterclockwise")
                                .font(.system(size: 20, weight: .semibold))
                                .foregroundStyle(MeeTheme.brandBlue)
                                .frame(width: 52, height: 52)
                                .background(MeeTheme.softBlueFill)
                                .clipShape(Circle())
                        }

                        // 超大圆环倒计时
                        ZStack {
                            Circle()
                                .stroke(MeeTheme.softBlueFill, lineWidth: 8)
                            Circle()
                                .trim(from: 0, to: timerProgress)
                                .stroke(MeeTheme.brandBlue, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                                .rotationEffect(.degrees(-90))
                                .animation(.linear(duration: 0.35), value: remainingSeconds)

                            VStack(spacing: 2) {
                                Text(formatTime(remainingSeconds))
                                    .font(.system(size: 32, weight: .bold, design: .rounded))
                                    .monospacedDigit()
                                    .foregroundStyle(MeeTheme.textPrimary)
                                Text(isResting ? "休息中" : "组间休息")
                                    .font(.system(size: 11, weight: .medium))
                                    .foregroundStyle(MeeTheme.textSecondary)
                            }
                        }
                        .frame(width: 122, height: 122)

                        // 右侧主操作：暂停/继续计时
                        Button {
                            isTimerRunning.toggle()
                            if isTimerRunning { isResting = true }
                            syncLiveActivity()
                        } label: {
                            Image(systemName: isTimerRunning ? "pause.fill" : "play.fill")
                                .font(.system(size: 20, weight: .bold))
                                .foregroundStyle(.white)
                                .frame(width: 52, height: 52)
                                .background(MeeTheme.brandBlue)
                                .clipShape(Circle())
                                .shadow(color: MeeTheme.brandBlue.opacity(0.35), radius: 8, y: 4)
                        }
                    }

                    // 专业力量训练核心 CTA：完成本组并启动组间倒计时（同步灵动岛）
                    Button {
                        completeCurrentSet()
                    } label: {
                        Text(exercise.completedSets + 1 >= exercise.sets ? "完成最后一组" : "完成本组 · 开始 \(exercise.restSeconds)s 休息")
                            .font(.system(size: 16, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 15)
                            .background(MeeTheme.heroCardGradient)
                            .clipShape(Capsule())
                    }
                }
                .padding(.horizontal, 24)
                .padding(.top, 20)
                .padding(.bottom, 26)
                .background(Color.white)
                .clipShape(RoundedRectangle(cornerRadius: MeeTheme.sheetRadius, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: MeeTheme.sheetRadius, style: .continuous)
                        .stroke(MeeTheme.softBlueBorder, lineWidth: 1)
                )
                .shadow(color: MeeTheme.brandBlue.opacity(0.08), radius: 20, y: -4)
                .padding(.horizontal, 16)
                .padding(.bottom, 14)
            }
        }
    }

    // MARK: - 动作完成庆祝态（1:1 复刻图 3 彩纸 + 实心亮蓝大卡片）
    private var celebrationContent: some View {
        ZStack {
            VStack(spacing: 0) {
                topProgressBar

                Spacer()

                AITwinAvatarView(
                    appearance: store.appearance,
                    pose: .celebrate,
                    size: 220
                )

                Spacer()

                // 底部实心亮蓝大卡片
                VStack(spacing: 18) {
                    HStack(spacing: 5) {
                        Image(systemName: "speaker.wave.2.fill")
                            .font(.system(size: 12, weight: .semibold))
                        Text(store.voiceEnabled ? "语音开" : "已静音")
                            .font(.system(size: 12, weight: .bold))
                    }
                    .foregroundStyle(.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 6)
                    .background(Color.white.opacity(0.22))
                    .clipShape(Capsule())

                    Text("动作已完成")
                        .font(.system(size: 34, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)

                    if let exercise = currentExercise {
                        Text("\(exercise.name) · 累计训练容量 \(Int(exercise.estimatedVolumeKg)) kg")
                            .font(.system(size: 15, weight: .medium))
                            .foregroundStyle(Color.white.opacity(0.9))
                    }

                    Button {
                        advanceOrFinish()
                    } label: {
                        Text(hasNextExercise ? "进入下一个动作" : "完成本次训练并同步健康")
                            .font(.system(size: 17, weight: .bold, design: .rounded))
                            .foregroundStyle(MeeTheme.brandBlue)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .background(Color.white)
                            .clipShape(Capsule())
                    }
                    .padding(.top, 8)
                }
                .padding(.horizontal, 26)
                .padding(.top, 26)
                .padding(.bottom, 34)
                .frame(maxWidth: .infinity)
                .background(MeeTheme.heroCardGradient)
                .clipShape(RoundedRectangle(cornerRadius: MeeTheme.sheetRadius, style: .continuous))
                .padding(.horizontal, 16)
                .padding(.bottom, 14)
            }

            ConfettiOverlayView()
        }
    }

    // MARK: - 辅助逻辑
    private var hasNextExercise: Bool {
        guard let session else { return false }
        return currentExerciseIndex + 1 < session.exercises.count
    }

    private var timerProgress: Double {
        guard totalRestSeconds > 0 else { return 0 }
        return Double(remainingSeconds) / Double(totalRestSeconds)
    }

    private func weightStepButton(delta: Double, label: String) -> some View {
        Button {
            editableWeightKg = max(0, editableWeightKg + delta)
        } label: {
            Text(label)
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .foregroundStyle(MeeTheme.brandBlue)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(MeeTheme.softBlueFill)
                .clipShape(Capsule())
        }
    }

    private func loadCurrentExerciseDefaults() {
        guard let ex = currentExercise else { return }
        editableWeightKg = ex.weightKg
        remainingSeconds = ex.restSeconds
        totalRestSeconds = max(ex.restSeconds, 1)
        isTimerRunning = false
        isResting = false
        syncLiveActivity()
    }

    private func completeCurrentSet() {
        guard let ex = currentExercise else { return }
        hapticSuccessTrigger += 1
        store.completeOneSet(sessionId: sessionId, exerciseId: ex.id, actualWeightKg: editableWeightKg)

        if let updatedEx = currentExercise, updatedEx.isCompleted {
            isTimerRunning = false
            isResting = false
            LiveActivityManager.shared.endWorkoutActivity()
            withAnimation(.spring(response: 0.45, dampingFraction: 0.8)) {
                showCelebration = true
            }
        } else {
            remainingSeconds = ex.restSeconds
            totalRestSeconds = max(ex.restSeconds, 1)
            isResting = true
            isTimerRunning = true
            syncLiveActivity()
        }
    }

    private func advanceOrFinish() {
        if hasNextExercise {
            currentExerciseIndex += 1
            showCelebration = false
            loadCurrentExerciseDefaults()
        } else {
            // 训练结束，尝试写入 Apple Health（若已授权）
            if let session {
                let totalVol = session.exercises.reduce(0) { $0 + $1.estimatedVolumeKg }
                Task {
                    await HealthKitManager.shared.saveStrengthWorkout(
                        durationMinutes: 35,
                        estimatedCalories: max(180, totalVol * 0.08)
                    )
                }
            }
            LiveActivityManager.shared.endWorkoutActivity()
            dismiss()
        }
    }

    private func syncLiveActivity() {
        guard let session, let ex = currentExercise else { return }
        LiveActivityManager.shared.startOrUpdateWorkoutActivity(
            sessionTitle: session.title,
            exerciseName: ex.name,
            currentSet: min(ex.completedSets + 1, ex.sets),
            totalSets: ex.sets,
            targetSpec: ex.targetSpecText,
            isResting: isResting,
            remainingSeconds: remainingSeconds,
            isPaused: !isTimerRunning
        )
    }

    private func formatTime(_ seconds: Int) -> String {
        let mins = seconds / 60
        let secs = seconds % 60
        return String(format: "%d:%02d", mins, secs)
    }

    private func formatWeight(_ w: Double) -> String {
        w.truncatingRemainder(dividingBy: 1) == 0 ? String(format: "%.0f", w) : String(format: "%.1f", w)
    }
}
