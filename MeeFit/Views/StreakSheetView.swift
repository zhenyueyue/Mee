import SwiftUI

/// 连续打卡与恢复日历页（1:1 复刻图 5 深棕暗黑火焰沉浸场景）
struct StreakSheetView: View {
    @Environment(\.dismiss) private var dismiss
    @Bindable var store: MeeFitStore
    @State private var pulse = false

    var body: some View {
        ZStack {
            MeeTheme.streakBackground.ignoresSafeArea()

            VStack(spacing: 24) {
                HStack {
                    Spacer()
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(.white.opacity(0.8))
                            .frame(width: 36, height: 36)
                            .background(Color.white.opacity(0.1))
                            .clipShape(Circle())
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)

                Spacer()

                // 发光火焰主视觉（图 5 核心）
                ZStack {
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [MeeTheme.flameGlow.opacity(0.55), Color.clear],
                                center: .center,
                                startRadius: 10,
                                endRadius: 96
                            )
                        )
                        .frame(width: 190, height: 190)
                        .scaleEffect(pulse ? 1.08 : 0.94)

                    Image(systemName: "flame.fill")
                        .font(.system(size: 96))
                        .foregroundStyle(
                            LinearGradient(
                                colors: [Color(hex: 0xFF512F), MeeTheme.flameOrange, Color(hex: 0xFFF3B0)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .shadow(color: MeeTheme.flameOrange.opacity(0.6), radius: 18, y: 6)
                }

                // 超大橙色连胜数字
                VStack(spacing: 4) {
                    Text("\(store.streakDays)")
                        .font(.system(size: 64, weight: .heavy, design: .rounded))
                        .foregroundStyle(MeeTheme.flameOrange)
                    Text("天连续坚持")
                        .font(.system(size: 22, weight: .bold, design: .rounded))
                        .foregroundStyle(MeeTheme.flameOrange.opacity(0.92))
                }

                // 底部深棕半透明周历胶囊（橙勾完成 + 冰蓝保护恢复日）
                VStack(spacing: 14) {
                    HStack(spacing: 0) {
                        ForEach(store.streakCalendar) { day in
                            VStack(spacing: 10) {
                                Text(day.weekdayLabel)
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(Color.white.opacity(0.65))

                                dayBadge(for: day.status)
                            }
                            .frame(maxWidth: .infinity)
                        }
                    }
                    .padding(.vertical, 18)
                    .padding(.horizontal, 12)
                    .background(MeeTheme.streakCardFill)
                    .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))

                    HStack(spacing: 16) {
                        Label("训练达标", systemImage: "checkmark.circle.fill")
                            .foregroundStyle(MeeTheme.flameOrange)
                        Label("Agent 恢复保护日", systemImage: "snowflake.circle.fill")
                            .foregroundStyle(MeeTheme.freezeIceBlue)
                    }
                    .font(.system(size: 12, weight: .medium))
                }
                .padding(.horizontal, 24)

                Spacer()
            }
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 2.0).repeatForever(autoreverses: true)) {
                pulse = true
            }
        }
    }

    @ViewBuilder
    private func dayBadge(for status: StreakDayStatus) -> some View {
        switch status {
        case .completed:
            ZStack {
                Circle()
                    .fill(MeeTheme.flameOrange)
                    .frame(width: 28, height: 28)
                Image(systemName: "checkmark")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(.white)
            }
        case .recovery:
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [Color(hex: 0x8ED8FF), MeeTheme.freezeIceBlue],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 28, height: 28)
                Image(systemName: "drop.fill")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(.white.opacity(0.9))
            }
        case .pending:
            Circle()
                .fill(Color.white.opacity(0.14))
                .frame(width: 28, height: 28)
        }
    }
}
