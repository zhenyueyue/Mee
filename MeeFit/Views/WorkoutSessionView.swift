import SwiftUI
import Combine

/// 训练执行页：做组态（大尺寸小人动态动作演示 + 简洁记录栏）⇄ 组间休息态（小人放松 + Mee 大圆环倒计时）⇄ 完成庆祝态
struct WorkoutSessionView: View {
    @Environment(\.dismiss) private var dismiss
    @Bindable var store: MeeFitStore
    let sessionId: String
    var initialExerciseIndex: Int = 0

    @State private var currentExerciseIndex: Int = 0
    @State private var remainingSeconds: Int = 90
    @State private var totalRestSeconds: Int = 90
    @State private var isResting: Bool = false
    @State private var isRestPaused: Bool = false
    @State private var editableWeightKg: Double = 20
    @State private var showCelebration: Bool = false
    @State private var hapticSuccessTrigger = 0

    private let ticker = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    private var session: WorkoutSessionPlan? {
        store.session(byId: sessionId)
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
                    .transition(.opacity.combined(with: .scale(scale: 0.96)))
            } else if isResting {
                restingContent
                    .transition(.opacity.combined(with: .move(edge: .bottom)))
            } else {
                workingSetContent
                    .transition(.opacity)
            }
        }
        .animation(.spring(response: 0.42, dampingFraction: 0.86), value: isResting)
        .animation(.spring(response: 0.45, dampingFraction: 0.82), value: showCelebration)
        .sensoryFeedback(.success, trigger: hapticSuccessTrigger)
        .onAppear {
            currentExerciseIndex = initialExerciseIndex
            loadCurrentExerciseDefaults()
        }
        .onDisappear {
            LiveActivityManager.shared.endWorkoutActivity()
        }
        .onReceive(ticker) { _ in
            guard isResting && !isRestPaused else { return }
            if remainingSeconds > 0 {
                remainingSeconds -= 1
            } else {
                // 休息结束，自动震动并切回「做组中」
                hapticSuccessTrigger += 1
                isResting = false
                isRestPaused = false
                syncLiveActivity()
            }
        }
    }

    // MARK: - 顶部多段式进度条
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

    // MARK: - 状态 A：正在做组（全宽大舞台展示 3D 小人动态动作 + 下方精简记录栏）
    private var workingSetContent: some View {
        VStack(spacing: 0) {
            topProgressBar

            if let exercise = currentExercise {
                // 全宽大舞台：占屏幕上半绝大部分空间，标签轻巧悬浮在角落与底边
                ZStack {
                    AITwinAvatarView(
                        appearance: store.appearance,
                        pose: exercise.pose,
                        size: 320,
                        fillStage: true,
                        isAnimating: true,
                        videoName: exercise.videoName,
                        videoUrl: exercise.videoUrl,
                        usdzModelName: exercise.usdzModelName,
                        mediaUrl: exercise.mediaUrl
                    )
                    .padding(.vertical, 6)

                    // 左上角悬浮肌群胶囊
                    VStack {
                        HStack {
                            Text(exercise.targetMuscle)
                                .font(.system(size: 12, weight: .bold, design: .rounded))
                                .foregroundStyle(MeeTheme.brandBlue)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(Color.white.opacity(0.88))
                                .clipShape(Capsule())
                                .overlay(Capsule().stroke(MeeTheme.softBlueBorder, lineWidth: 1))
                            Spacer()
                        }
                        Spacer()
                        // 底部居中悬浮节奏提示
                        HStack(spacing: 6) {
                            Image(systemName: "metronome.fill")
                                .font(.system(size: 11))
                            Text(exercise.tempoHint)
                                .font(.system(size: 12, weight: .semibold, design: .rounded))
                        }
                        .foregroundStyle(MeeTheme.textSecondary)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 5)
                        .background(Color.white.opacity(0.88))
                        .clipShape(Capsule())
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 8)
                    .allowsHitTesting(false)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                // 下半区精简紧凑发力记录卡片
                VStack(spacing: 12) {
                    HStack {
                        Text("第 \(min(exercise.completedSets + 1, exercise.sets)) / \(exercise.sets) 组")
                            .font(.system(size: 12, weight: .bold, design: .rounded))
                            .foregroundStyle(MeeTheme.brandBlue)
                            .padding(.horizontal, 11)
                            .padding(.vertical, 4)
                            .background(MeeTheme.softBlueFill)
                            .clipShape(Capsule())

                        Spacer()

                        Button {
                            store.voiceEnabled.toggle()
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: store.voiceEnabled ? "speaker.wave.2.fill" : "speaker.slash.fill")
                                    .font(.system(size: 11, weight: .semibold))
                                Text(store.voiceEnabled ? "语音开" : "静音")
                                    .font(.system(size: 11, weight: .bold))
                            }
                            .foregroundStyle(MeeTheme.brandBlue)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(MeeTheme.softBlueFill)
                            .clipShape(Capsule())
                        }
                    }

                    VStack(spacing: 4) {
                        Text(exercise.name)
                            .font(.system(size: 23, weight: .bold, design: .rounded))
                            .foregroundStyle(MeeTheme.textPrimary)
                            .multilineTextAlignment(.center)

                        Text(exercise.targetSpecText)
                            .font(.system(size: 14, weight: .semibold, design: .rounded))
                            .foregroundStyle(MeeTheme.textSecondary)

                        Text(exercise.coachingCue)
                            .font(.system(size: 12))
                            .foregroundStyle(MeeTheme.textSecondary)
                            .multilineTextAlignment(.center)
                            .lineLimit(2)
                    }

                    // 负重快捷微调
                    if exercise.weightKg > 0 {
                        HStack(spacing: 14) {
                            weightStepButton(delta: -2.5, label: "-2.5kg")
                            Text("\(formatWeight(editableWeightKg)) kg")
                                .font(.system(size: 16, weight: .bold, design: .rounded))
                                .foregroundStyle(MeeTheme.textPrimary)
                                .frame(minWidth: 72)
                            weightStepButton(delta: 2.5, label: "+2.5kg")
                        }
                    }

                    // 唯一主 CTA：完成本组 → 自动切入组间休息态
                    Button {
                        completeCurrentSet()
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.system(size: 17))
                            Text(exercise.completedSets + 1 >= exercise.sets ? "完成最后一组" : "完成本组 · 进入 \(exercise.restSeconds)s 休息")
                                .font(.system(size: 16, weight: .bold, design: .rounded))
                        }
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(MeeTheme.heroCardGradient)
                        .clipShape(Capsule())
                        .shadow(color: MeeTheme.brandBlue.opacity(0.32), radius: 10, y: 5)
                    }
                }
                .padding(.horizontal, 22)
                .padding(.top, 16)
                .padding(.bottom, 20)
                .background(Color.white)
                .clipShape(RoundedRectangle(cornerRadius: MeeTheme.sheetRadius, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: MeeTheme.sheetRadius, style: .continuous)
                        .stroke(MeeTheme.softBlueBorder, lineWidth: 1)
                )
                .shadow(color: MeeTheme.brandBlue.opacity(0.08), radius: 18, y: -4)
                .padding(.horizontal, 16)
                .padding(.bottom, 10)
            }
        }
    }

    // MARK: - 状态 B：组间休息态（小人站立放松呼吸 + Mee 图 1 同款大圆环倒计时三联控制区）
    private var restingContent: some View {
        VStack(spacing: 0) {
            topProgressBar

            if let exercise = currentExercise {
                Spacer(minLength: 10)

                VStack(spacing: 8) {
                    AITwinAvatarView(
                        appearance: store.appearance,
                        pose: .idle,
                        size: 168,
                        isAnimating: true
                    )

                    Text("下一组预告：第 \(min(exercise.completedSets + 1, exercise.sets)) / \(exercise.sets) 组 · \(exercise.name)")
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                        .foregroundStyle(MeeTheme.brandBlue)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 6)
                        .background(MeeTheme.softBlueFill)
                        .clipShape(Capsule())
                }

                Spacer(minLength: 14)

                // Mee 图 1 经典大圆环倒计时卡片（仅在休息时显示！）
                VStack(spacing: 18) {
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

                    VStack(spacing: 4) {
                        Text("组间休息，调整呼吸")
                            .font(.system(size: 25, weight: .bold, design: .rounded))
                            .foregroundStyle(MeeTheme.textPrimary)
                        Text("灵动岛已同步倒计时，锁屏也能看剩余秒数")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(MeeTheme.textSecondary)
                    }

                    // Mee 三联控制区：左重置 + 中大圆环 + 右暂停/继续
                    HStack(spacing: 28) {
                        Button {
                            remainingSeconds = exercise.restSeconds
                            totalRestSeconds = max(exercise.restSeconds, 1)
                            isRestPaused = false
                            syncLiveActivity()
                        } label: {
                            Image(systemName: "arrow.counterclockwise")
                                .font(.system(size: 20, weight: .semibold))
                                .foregroundStyle(MeeTheme.brandBlue)
                                .frame(width: 54, height: 54)
                                .background(MeeTheme.softBlueFill)
                                .clipShape(Circle())
                        }

                        ZStack {
                            Circle()
                                .stroke(MeeTheme.softBlueFill, lineWidth: 9)
                            Circle()
                                .trim(from: 0, to: timerProgress)
                                .stroke(MeeTheme.brandBlue, style: StrokeStyle(lineWidth: 9, lineCap: .round))
                                .rotationEffect(.degrees(-90))
                                .animation(.linear(duration: 0.35), value: remainingSeconds)

                            Text(formatTime(remainingSeconds))
                                .font(.system(size: 36, weight: .bold, design: .rounded))
                                .monospacedDigit()
                                .foregroundStyle(MeeTheme.textPrimary)
                        }
                        .frame(width: 136, height: 136)

                        Button {
                            isRestPaused.toggle()
                            syncLiveActivity()
                        } label: {
                            Image(systemName: isRestPaused ? "play.fill" : "pause.fill")
                                .font(.system(size: 20, weight: .bold))
                                .foregroundStyle(.white)
                                .frame(width: 54, height: 54)
                                .background(MeeTheme.brandBlue)
                                .clipShape(Circle())
                                .shadow(color: MeeTheme.brandBlue.opacity(0.35), radius: 8, y: 4)
                        }
                    }

                    // 跳过休息直接开练下一组
                    Button {
                        isResting = false
                        isRestPaused = false
                        syncLiveActivity()
                    } label: {
                        Text("跳过休息 · 直接开始下一组")
                            .font(.system(size: 15, weight: .bold, design: .rounded))
                            .foregroundStyle(MeeTheme.brandBlue)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(MeeTheme.softBlueFill)
                            .clipShape(Capsule())
                    }
                }
                .padding(.horizontal, 24)
                .padding(.top, 22)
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

    // MARK: - 状态 C：动作完成庆祝态（图 3 彩纸 + 实心亮蓝大卡片）
    private var celebrationContent: some View {
        ZStack {
            VStack(spacing: 0) {
                topProgressBar

                Spacer()

                AITwinAvatarView(
                    appearance: store.appearance,
                    pose: .celebrate,
                    size: 220,
                    isAnimating: true
                )

                Spacer()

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
                .padding(.horizontal, 13)
                .padding(.vertical, 7)
                .background(MeeTheme.softBlueFill)
                .clipShape(Capsule())
        }
    }

    private func loadCurrentExerciseDefaults() {
        guard let ex = currentExercise else { return }
        editableWeightKg = ex.weightKg
        remainingSeconds = ex.restSeconds
        totalRestSeconds = max(ex.restSeconds, 1)
        isResting = false
        isRestPaused = false
        syncLiveActivity()
    }

    private func completeCurrentSet() {
        guard let ex = currentExercise else { return }
        hapticSuccessTrigger += 1
        store.completeOneSet(sessionId: sessionId, exerciseId: ex.id, actualWeightKg: editableWeightKg)

        if let updatedEx = currentExercise, updatedEx.isCompleted {
            isResting = false
            isRestPaused = false
            LiveActivityManager.shared.endWorkoutActivity()
            showCelebration = true
        } else {
            remainingSeconds = ex.restSeconds
            totalRestSeconds = max(ex.restSeconds, 1)
            isResting = true
            isRestPaused = false
            syncLiveActivity()
        }
    }

    private func advanceOrFinish() {
        if hasNextExercise {
            currentExerciseIndex += 1
            showCelebration = false
            loadCurrentExerciseDefaults()
        } else {
            if let session {
                let totalVol = session.exercises.reduce(0) { $0 + $1.estimatedVolumeKg }
                Task {
                    await HealthKitManager.shared.saveStrengthWorkout(
                        durationMinutes: Double(session.estimatedMinutes),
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
            isPaused: isRestPaused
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
