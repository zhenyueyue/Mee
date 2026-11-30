import SwiftUI

/// AI Twin 动作姿态（支持连续循环运动演示）
enum TwinPose: String, CaseIterable, Codable {
    case idle        // 站立待机 / 组间放松呼吸
    case pushing     // 上肢推举 / 卧推循环发力
    case pulling     // 下拉 / 划船循环发力
    case squatting   // 下肢深蹲循环
    case core        // 核心仰卧卷腹循环
    case celebrate   // 训练完成欢呼庆祝
}

/// AI Twin 外观定制配置
struct TwinAppearance: Codable, Equatable {
    var skinToneIndex: Int = 1
    var bodyTypeIndex: Int = 0
    var hairstyleIndex: Int = 0
    var outfitColorIndex: Int = 0

    static let skinTones: [Color] = [
        Color(hex: 0xFCE3C8),
        Color(hex: 0xF5D0A9),
        Color(hex: 0xCFA987),
        Color(hex: 0xB48F6C),
        Color(hex: 0x8D746D)
    ]

    static let bodyLabels: [String] = ["标准体态", "力量健美", "精干敏捷"]
    static let hairLabels: [String] = ["侧分短发", "清爽寸头", "运动马尾", "蓬松卷发"]
    static let outfitColors: [Color] = [
        Color(hex: 0x6AA8FF),
        Color(hex: 0x4DD091),
        Color(hex: 0xFF8E6E),
        Color(hex: 0x343B44)
    ]

    var skinColor: Color {
        Self.skinTones[min(max(skinToneIndex, 0), Self.skinTones.count - 1)]
    }

    var shirtColor: Color {
        Self.outfitColors[min(max(outfitColorIndex, 0), Self.outfitColors.count - 1)]
    }

    var torsoWidthScale: CGFloat {
        switch bodyTypeIndex {
        case 1: return 1.15
        case 2: return 0.90
        default: return 1.0
        }
    }
}

/// 修复肢体连接并内置真实循环运动演示动画的 Q 版 AI Twin 角色
struct AITwinAvatarView: View {
    var appearance: TwinAppearance
    var pose: TwinPose = .idle
    var size: CGFloat = 180
    var isAnimating: Bool = true

    var body: some View {
        TimelineView(.animation(paused: !isAnimating)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            // 0...1 平滑往复周期（约 2.2 秒一次完整动作）
            let cycle = isAnimating ? (0.5 - 0.5 * cos(t * 2.8)) : 0.35
            let scale = size / 180.0

            ZStack {
                // 脚底柔和淡蓝色椭圆投影（贴合地面）
                Ellipse()
                    .fill(
                        RadialGradient(
                            colors: [Color(hex: 0x7AB8FF).opacity(0.32), Color(hex: 0x7AB8FF).opacity(0.0)],
                            center: .center,
                            startRadius: 6 * scale,
                            endRadius: 72 * scale
                        )
                    )
                    .frame(width: (pose == .core ? 156 : 128) * scale, height: 30 * scale)
                    .offset(y: 72 * scale)

                if pose == .core {
                    coreCrunchPose(scale: scale, cycle: cycle)
                } else {
                    uprightPose(scale: scale, cycle: cycle)
                }
            }
            .frame(width: size, height: size)
        }
    }

    // MARK: - 站立类动作（待机 / 推举 / 下拉 / 深蹲 / 庆祝）
    @ViewBuilder
    private func uprightPose(scale: CGFloat, cycle: Double) -> some View {
        let torsoW = 42 * appearance.torsoWidthScale * scale
        let squatOffset: CGFloat = (pose == .squatting) ? CGFloat(cycle) * 18 * scale : 0
        let bounceOffset: CGFloat = (pose == .celebrate) ? -CGFloat(cycle) * 12 * scale : (pose == .idle ? -CGFloat(cycle) * 3 * scale : 0)
        let bodyY = squatOffset + bounceOffset

        ZStack {
            // 双腿（固定在地面，深蹲时腿部微屈压缩，永不悬空脱节）
            HStack(spacing: 10 * scale) {
                legColumn(scale: scale, compress: squatOffset)
                legColumn(scale: scale, compress: squatOffset)
            }
            .offset(y: 44 * scale + bounceOffset)

            // 上半身整体（短裤 + 上衣 + 手臂 + 头部绑定在一起运动）
            ZStack {
                // 运动短裤
                RoundedRectangle(cornerRadius: 9 * scale, style: .continuous)
                    .fill(Color(hex: 0x26447D))
                    .frame(width: torsoW * 0.98, height: 22 * scale)
                    .offset(y: 26 * scale)

                // 左臂（严格以肩关节 .top 为锚点旋转）
                armWithProp(scale: scale, side: -1, cycle: cycle)
                    .offset(x: -(torsoW * 0.5 + 5 * scale), y: -12 * scale)

                // 右臂（严格以肩关节 .top 为锚点旋转）
                armWithProp(scale: scale, side: 1, cycle: cycle)
                    .offset(x: (torsoW * 0.5 + 5 * scale), y: -12 * scale)

                // 运动上衣（带高光渐变）
                RoundedRectangle(cornerRadius: 14 * scale, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [appearance.shirtColor.opacity(0.92), appearance.shirtColor],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .frame(width: torsoW, height: 42 * scale)
                    .offset(y: 2 * scale)

                // 头部
                headView(scale: scale, happy: pose == .celebrate)
                    .offset(y: -42 * scale)
            }
            .offset(y: bodyY)
        }
    }

    // MARK: - 带肩关节锚点的手臂 + 跟随移动的哑铃
    @ViewBuilder
    private func armWithProp(scale: CGFloat, side: CGFloat, cycle: Double) -> some View {
        // side = -1 左臂, +1 右臂
        let angleDeg: Double = {
            switch pose {
            case .pushing:
                // 哑铃从肩侧向上推举（120° -> 165° 循环）
                return Double(side) * -(115 + 50 * cycle)
            case .pulling:
                // 高位下拉/划船（155° -> 55° 循环）
                return Double(side) * -(155 - 95 * cycle)
            case .squatting:
                // 深蹲前平举平衡（20° -> 78° 循环）
                return Double(side) * -(18 + 58 * cycle)
            case .celebrate:
                // 高举双手欢呼摆动
                return Double(side) * -(140 + 22 * cycle)
            default:
                // 放松自然微摆
                return Double(side) * -(10 + 6 * cycle)
            }
        }()

        ZStack(alignment: .bottom) {
            Capsule()
                .fill(appearance.skinColor)
                .frame(width: 12 * scale, height: 34 * scale)

            // 推举 / 下拉时手部抓握哑铃并随手臂完全同步运动
            if pose == .pushing || pose == .pulling {
                dumbbellView(scale: scale)
                    .offset(y: 5 * scale)
            }
        }
        .frame(width: 24 * scale, height: 36 * scale, alignment: .top)
        .rotationEffect(.degrees(angleDeg), anchor: .top)
    }

    // MARK: - 腿部组件
    @ViewBuilder
    private func legColumn(scale: CGFloat, compress: CGFloat) -> some View {
        let legH = max(14 * scale, 26 * scale - compress * 0.55)
        VStack(spacing: -2 * scale) {
            Capsule()
                .fill(appearance.skinColor)
                .frame(width: 13 * scale, height: legH)
            RoundedRectangle(cornerRadius: 6 * scale, style: .continuous)
                .fill(Color.white)
                .frame(width: 16 * scale, height: 12 * scale)
                .shadow(color: .black.opacity(0.08), radius: 2, y: 1)
        }
        .frame(height: 38 * scale, alignment: .bottom)
    }

    // MARK: - 核心仰卧卷腹（彻底修复脱节 Bug：整体贴合瑜伽垫、以髋关节为轴心卷起）
    @ViewBuilder
    private func coreCrunchPose(scale: CGFloat, cycle: Double) -> some View {
        // 卷起角度：-12°（平躺）到 -48°（卷腹顶峰）
        let crunchAngle = -(14.0 + 34.0 * cycle)

        ZStack {
            // 瑜伽垫
            Capsule()
                .fill(Color(hex: 0xD2E8FF))
                .frame(width: 148 * scale, height: 10 * scale)
                .offset(y: 60 * scale)

            // 屈膝下肢（大腿 + 小腿 + 白袜，稳定连接在髋部左侧）
            ZStack {
                // 大腿斜向上
                Capsule()
                    .fill(appearance.skinColor)
                    .frame(width: 13 * scale, height: 32 * scale)
                    .rotationEffect(.degrees(42))
                    .offset(x: -24 * scale, y: 36 * scale)
                // 小腿斜向下踩垫
                Capsule()
                    .fill(appearance.skinColor)
                    .frame(width: 13 * scale, height: 30 * scale)
                    .rotationEffect(.degrees(-24))
                    .offset(x: -42 * scale, y: 40 * scale)
                // 运动白袜稳稳踩在垫面上
                RoundedRectangle(cornerRadius: 6 * scale)
                    .fill(Color.white)
                    .frame(width: 18 * scale, height: 11 * scale)
                    .offset(x: -49 * scale, y: 52 * scale)
                    .shadow(color: .black.opacity(0.07), radius: 2, y: 1)
            }

            // 髋部短裤（整个身体的锚点，始终稳贴垫面）
            RoundedRectangle(cornerRadius: 10 * scale, style: .continuous)
                .fill(Color(hex: 0x26447D))
                .frame(width: 30 * scale, height: 22 * scale)
                .offset(x: -8 * scale, y: 46 * scale)

            // 上半身 + 手臂 + 头部，严格以左端髋部 (.leading) 为轴心平滑卷腹！
            ZStack(alignment: .leading) {
                // 躯干上衣
                RoundedRectangle(cornerRadius: 12 * scale, style: .continuous)
                    .fill(appearance.shirtColor)
                    .frame(width: 44 * scale, height: 26 * scale)
                    .offset(x: 6 * scale)

                // 手臂前伸/扶耳发力
                Capsule()
                    .fill(appearance.skinColor)
                    .frame(width: 28 * scale, height: 10 * scale)
                    .rotationEffect(.degrees(-22))
                    .offset(x: 24 * scale, y: -14 * scale)

                // 头部紧连肩膀
                headView(scale: scale * 0.88, happy: false)
                    .offset(x: 42 * scale, y: -6 * scale)
            }
            .frame(width: 96 * scale, height: 50 * scale, alignment: .leading)
            .rotationEffect(.degrees(crunchAngle), anchor: .leading)
            .offset(x: 34 * scale, y: 44 * scale)
        }
    }

    // MARK: - 哑铃道具
    @ViewBuilder
    private func dumbbellView(scale: CGFloat) -> some View {
        HStack(spacing: 1.5 * scale) {
            RoundedRectangle(cornerRadius: 2 * scale)
                .fill(Color(hex: 0x2C3440))
                .frame(width: 5.5 * scale, height: 15 * scale)
            RoundedRectangle(cornerRadius: 1.5 * scale)
                .fill(Color(hex: 0x8F9BA8))
                .frame(width: 10 * scale, height: 3.5 * scale)
            RoundedRectangle(cornerRadius: 2 * scale)
                .fill(Color(hex: 0x2C3440))
                .frame(width: 5.5 * scale, height: 15 * scale)
        }
    }

    // MARK: - 头部（优化刘海不遮眼）
    @ViewBuilder
    private func headView(scale: CGFloat, happy: Bool) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 25 * scale, style: .continuous)
                .fill(appearance.skinColor)
                .frame(width: 56 * scale, height: 54 * scale)
                .shadow(color: .black.opacity(0.05), radius: 4, y: 2)

            hairOverlay(scale: scale)

            VStack(spacing: 4.5 * scale) {
                HStack(spacing: 15 * scale) {
                    Circle().fill(Color(hex: 0x1D1A18)).frame(width: 5.2 * scale, height: 5.2 * scale)
                    Circle().fill(Color(hex: 0x1D1A18)).frame(width: 5.2 * scale, height: 5.2 * scale)
                }
                HStack(spacing: 21 * scale) {
                    Ellipse().fill(Color(hex: 0xFF9482).opacity(0.45)).frame(width: 9.5 * scale, height: 4.8 * scale)
                    Ellipse().fill(Color(hex: 0xFF9482).opacity(0.45)).frame(width: 9.5 * scale, height: 4.8 * scale)
                }
                Capsule()
                    .fill(Color(hex: 0x9F6455))
                    .frame(width: happy ? 12 * scale : 7.5 * scale, height: 2.6 * scale)
            }
            .offset(y: 7 * scale)
        }
    }

    @ViewBuilder
    private func hairOverlay(scale: CGFloat) -> some View {
        let hairColor = Color(hex: 0x3D3530)
        switch appearance.hairstyleIndex {
        case 1: // 清爽寸头
            Capsule()
                .fill(hairColor)
                .frame(width: 54 * scale, height: 18 * scale)
                .offset(y: -22 * scale)
        case 2: // 运动马尾
            ZStack {
                Circle()
                    .fill(hairColor)
                    .frame(width: 22 * scale, height: 22 * scale)
                    .offset(x: 24 * scale, y: -20 * scale)
                Capsule()
                    .fill(hairColor)
                    .frame(width: 58 * scale, height: 21 * scale)
                    .offset(y: -22 * scale)
            }
        case 3: // 蓬松卷发
            HStack(spacing: -8 * scale) {
                Circle().fill(hairColor).frame(width: 24 * scale, height: 24 * scale)
                Circle().fill(hairColor).frame(width: 28 * scale, height: 28 * scale)
                Circle().fill(hairColor).frame(width: 24 * scale, height: 24 * scale)
            }
            .offset(y: -23 * scale)
        default: // 侧分短发（收窄侧鬓，不遮挡右眼）
            ZStack {
                RoundedRectangle(cornerRadius: 20 * scale, style: .continuous)
                    .fill(hairColor)
                    .frame(width: 58 * scale, height: 22 * scale)
                    .offset(y: -21 * scale)
                RoundedRectangle(cornerRadius: 8 * scale)
                    .fill(hairColor)
                    .frame(width: 10 * scale, height: 26 * scale)
                    .offset(x: 26 * scale, y: -6 * scale)
            }
        }
    }
}
