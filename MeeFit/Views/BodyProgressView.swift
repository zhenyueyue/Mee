import SwiftUI

/// 身体响应与训练进展页（1:1 复刻图 4 嫩绿清新场景氛围与微倾双曲线卡片）
struct BodyProgressView: View {
    @Environment(\.dismiss) private var dismiss
    @Bindable var store: MeeFitStore

    var body: some View {
        ZStack {
            MeeTheme.greenBackground.ignoresSafeArea()

            VStack(spacing: 26) {
                HStack {
                    Spacer()
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(MeeTheme.textPrimary)
                            .frame(width: 36, height: 36)
                            .background(Color.white.opacity(0.8))
                            .clipShape(Circle())
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)

                Spacer(minLength: 4)

                // 居中大标题（对应图 4 Our healthspan increased by 1.2 days）
                VStack(spacing: 6) {
                    Text("我们的力量综合指数")
                        .font(.system(size: 28, weight: .bold, design: .rounded))
                        .foregroundStyle(MeeTheme.textPrimary)
                    HStack(spacing: 6) {
                        Text("已提升")
                            .font(.system(size: 28, weight: .bold, design: .rounded))
                            .foregroundStyle(MeeTheme.textPrimary)
                        Text("+\(String(format: "%.1f", store.plan.strengthScoreDeltaPercent))%")
                            .font(.system(size: 30, weight: .heavy, design: .rounded))
                            .foregroundStyle(MeeTheme.vitalityGreen)
                    }
                }
                .multilineTextAlignment(.center)

                // 微倾白色双曲线趋势卡片（1:1 复刻图 4）
                VStack(alignment: .leading, spacing: 14) {
                    Text("力量与容量指数")
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .foregroundStyle(MeeTheme.textPrimary)

                    DualTrendCurveView(points: store.plan.progressPoints)
                        .frame(height: 190)
                }
                .padding(22)
                .background(Color.white)
                .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
                .shadow(color: MeeTheme.vitalityGreen.opacity(0.14), radius: 22, y: 12)
                .rotationEffect(.degrees(-2.2))
                .padding(.horizontal, 28)

                Spacer()

                // 底部浅嫩绿指标说明横条（对应图 4 底部）
                HStack(spacing: 12) {
                    ZStack {
                        Circle()
                            .fill(Color(hex: 0xDCF3B5))
                            .frame(width: 36, height: 36)
                        Image(systemName: "leaf.fill")
                            .font(.system(size: 16))
                            .foregroundStyle(MeeTheme.vitalityGreen)
                    }
                    Text("力量综合指数结合你的周有效训练容量、RPE 与外部 Agent 周期负荷模型动态计算。")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(MeeTheme.textPrimary.opacity(0.85))
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(16)
                .background(MeeTheme.vitalityGreenSoft)
                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                .padding(.horizontal, 22)
                .padding(.bottom, 24)
            }
        }
    }
}

/// 手绘平滑双曲线对比图（嫩绿实线「使用 Agent」vs 灰色虚线「常规计划」）
private struct DualTrendCurveView: View {
    let points: [BodyProgressPoint]

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let leftPad: CGFloat = 14
            let bottomPad: CGFloat = 18
            let usableW = w - leftPad - 24
            let usableH = h - bottomPad - 24

            ZStack {
                // 极淡坐标轴
                Path { p in
                    p.move(to: CGPoint(x: leftPad, y: 10))
                    p.addLine(to: CGPoint(x: leftPad, y: h - bottomPad))
                    p.addLine(to: CGPoint(x: w - 8, y: h - bottomPad))
                }
                .stroke(Color.gray.opacity(0.15), lineWidth: 1)

                // 灰色虚线（常规基线）
                Path { p in
                    p.move(to: CGPoint(x: leftPad, y: h - bottomPad - usableH * 0.2))
                    p.addQuadCurve(
                        to: CGPoint(x: leftPad + usableW * 0.82, y: h - bottomPad - usableH * 0.26),
                        control: CGPoint(x: leftPad + usableW * 0.45, y: h - bottomPad - usableH * 0.34)
                    )
                }
                .stroke(Color.gray.opacity(0.45), style: StrokeStyle(lineWidth: 2.5, lineCap: .round, dash: [6, 6]))

                // 嫩绿实线（外部 Agent 动态周期）
                let startPt = CGPoint(x: leftPad, y: h - bottomPad - usableH * 0.2)
                let endPt = CGPoint(x: leftPad + usableW * 0.92, y: 28)

                Path { p in
                    p.move(to: startPt)
                    p.addCurve(
                        to: CGPoint(x: leftPad + usableW * 0.56, y: h - bottomPad - usableH * 0.46),
                        control1: CGPoint(x: leftPad + usableW * 0.14, y: h - bottomPad - usableH * 0.66),
                        control2: CGPoint(x: leftPad + usableW * 0.38, y: h - bottomPad - usableH * 0.42)
                    )
                    p.addCurve(
                        to: endPt,
                        control1: CGPoint(x: leftPad + usableW * 0.78, y: h - bottomPad - usableH * 0.48),
                        control2: CGPoint(x: leftPad + usableW * 0.90, y: 66)
                    )
                }
                .stroke(MeeTheme.vitalityGreen, style: StrokeStyle(lineWidth: 4, lineCap: .round))

                // 起点空心绿圆
                Circle()
                    .fill(Color.white)
                    .frame(width: 11, height: 11)
                    .overlay(Circle().stroke(MeeTheme.vitalityGreen, lineWidth: 3))
                    .position(startPt)

                // 终点实心绿圆
                Circle()
                    .fill(MeeTheme.vitalityGreen)
                    .frame(width: 11, height: 11)
                    .position(endPt)

                // 绿色高亮标签胶囊（对应 with Mee）
                Text("Agent 定制")
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 5)
                    .background(MeeTheme.vitalityGreen)
                    .clipShape(Capsule())
                    .rotationEffect(.degrees(-8))
                    .position(x: endPt.x - 16, y: endPt.y - 22)

                // 灰色基线胶囊（对应 before）
                Text("常规训练")
                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Color.gray.opacity(0.45))
                    .clipShape(Capsule())
                    .position(x: leftPad + usableW * 0.88, y: h - bottomPad - usableH * 0.22)
            }
        }
    }
}
