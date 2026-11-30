import SwiftUI

/// AI Twin 动作姿态
enum TwinPose: String, CaseIterable, Codable {
    case idle        // 站立待机
    case pushing     // 上肢推举/发力
    case squatting   // 下肢深蹲
    case core        // 核心训练（仰卧起坐/平板）
    case celebrate   // 训练完成庆祝
    case chatting    // 对话互动挥手
}

/// AI Twin 外观定制配置（对应图 7）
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
        Color(hex: 0x6AA8FF), // Mee 经典天蓝运动衫
        Color(hex: 0x4DD091), // 活力薄荷绿
        Color(hex: 0xFF8E6E), // 燃脂珊瑚橙
        Color(hex: 0x343B44)  // 专业暗夜黑
    ]

    var skinColor: Color {
        Self.skinTones[min(max(skinToneIndex, 0), Self.skinTones.count - 1)]
    }

    var shirtColor: Color {
        Self.outfitColors[min(max(outfitColorIndex, 0), Self.outfitColors.count - 1)]
    }

    var torsoWidthScale: CGFloat {
        switch bodyTypeIndex {
        case 1: return 1.16
        case 2: return 0.90
        default: return 1.0
        }
    }
}

/// 1:1 复刻 Mee Q 版清新 3D 扁平插画风 AI Twin 角色（支持实时换装与多姿态呼吸动画）
struct AITwinAvatarView: View {
    var appearance: TwinAppearance
    var pose: TwinPose = .idle
    var size: CGFloat = 170

    @State private var floatOffset: CGFloat = 0

    var body: some View {
        let scale = size / 180.0

        ZStack {
            // 脚底柔和淡蓝色椭圆投影
            Ellipse()
                .fill(
                    RadialGradient(
                        colors: [Color(hex: 0x7AB8FF).opacity(0.32), Color(hex: 0x7AB8FF).opacity(0.0)],
                        center: .center,
                        startRadius: 6 * scale,
                        endRadius: 68 * scale
                    )
                )
                .frame(width: 136 * scale, height: 34 * scale)
                .offset(y: 72 * scale)

            // 角色本体
            Group {
                switch pose {
                case .core:
                    corePoseBody(scale: scale)
                default:
                    standingPoseBody(scale: scale)
                }
            }
            .offset(y: floatOffset)
        }
        .frame(width: size, height: size)
        .onAppear {
            withAnimation(.easeInOut(duration: 1.8).repeatForever(autoreverses: true)) {
                floatOffset = -4.5 * scale
            }
        }
    }

    // MARK: - 站立 / 推举 / 深蹲 / 庆祝 / 对话姿态
    @ViewBuilder
    private func standingPoseBody(scale: CGFloat) -> some View {
        let torsoWidth = 44 * appearance.torsoWidthScale * scale
        let squatDrop: CGFloat = (pose == .squatting) ? 10 * scale : 0

        ZStack {
            // 腿部 + 运动短裤 + 白袜
            HStack(spacing: 10 * scale) {
                legView(scale: scale, lifted: pose == .chatting)
                legView(scale: scale, lifted: false)
            }
            .offset(y: 44 * scale + squatDrop * 0.4)

            // 短裤主体
            RoundedRectangle(cornerRadius: 10 * scale, style: .continuous)
                .fill(Color(hex: 0x26447D))
                .frame(width: torsoWidth * 0.96, height: 22 * scale)
                .offset(y: 26 * scale + squatDrop)

            // 手臂
            HStack(spacing: torsoWidth + 6 * scale) {
                armView(scale: scale, angle: leftArmAngle)
                armView(scale: scale, angle: rightArmAngle)
            }
            .offset(y: armOffsetY(scale: scale) + squatDrop)

            // 上衣
            RoundedRectangle(cornerRadius: 14 * scale, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [appearance.shirtColor.opacity(0.95), appearance.shirtColor],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .frame(width: torsoWidth, height: 42 * scale)
                .offset(y: 2 * scale + squatDrop)

            // 哑铃道具（专业健身推举/深蹲姿态专属）
            if pose == .pushing {
                HStack(spacing: torsoWidth + 14 * scale) {
                    dumbbellView(scale: scale)
                    dumbbellView(scale: scale)
                }
                .offset(y: -30 * scale)
            }

            // 头部
            headView(scale: scale)
                .offset(y: -44 * scale + squatDrop)
        }
    }

    // MARK: - 核心仰卧姿态（对应图 3 卷腹）
    @ViewBuilder
    private func corePoseBody(scale: CGFloat) -> some View {
        ZStack {
            // 屈膝腿部
            HStack(spacing: 6 * scale) {
                RoundedRectangle(cornerRadius: 8 * scale)
                    .fill(appearance.skinColor)
                    .frame(width: 16 * scale, height: 32 * scale)
                    .rotationEffect(.degrees(38))
                RoundedRectangle(cornerRadius: 8 * scale)
                    .fill(Color.white)
                    .frame(width: 14 * scale, height: 18 * scale)
                    .offset(x: -10 * scale, y: 12 * scale)
            }
            .offset(x: -36 * scale, y: 26 * scale)

            // 倾斜身体
            RoundedRectangle(cornerRadius: 14 * scale)
                .fill(appearance.shirtColor)
                .frame(width: 44 * scale, height: 34 * scale)
                .rotationEffect(.degrees(-28))
                .offset(x: 4 * scale, y: 24 * scale)

            // 头部
            headView(scale: scale)
                .rotationEffect(.degrees(-14))
                .offset(x: 34 * scale, y: -4 * scale)
        }
    }

    // MARK: - 子部件
    private var leftArmAngle: Double {
        switch pose {
        case .pushing: return 145
        case .celebrate: return 152
        case .chatting: return 118
        case .squatting: return 45
        default: return 12
        }
    }

    private var rightArmAngle: Double {
        switch pose {
        case .pushing: return -145
        case .celebrate: return -152
        case .chatting: return -16
        case .squatting: return -45
        default: return -12
        }
    }

    private func armOffsetY(scale: CGFloat) -> CGFloat {
        switch pose {
        case .pushing, .celebrate: return -12 * scale
        default: return 4 * scale
        }
    }

    @ViewBuilder
    private func armView(scale: CGFloat, angle: Double) -> some View {
        Capsule()
            .fill(appearance.skinColor)
            .frame(width: 12 * scale, height: 34 * scale)
            .rotationEffect(.degrees(angle))
    }

    @ViewBuilder
    private func legView(scale: CGFloat, lifted: Bool) -> some View {
        VStack(spacing: -2 * scale) {
            Capsule()
                .fill(appearance.skinColor)
                .frame(width: 14 * scale, height: 26 * scale)
            RoundedRectangle(cornerRadius: 6 * scale)
                .fill(Color.white)
                .frame(width: 16 * scale, height: 14 * scale)
                .shadow(color: .black.opacity(0.06), radius: 2, y: 1)
        }
        .rotationEffect(.degrees(lifted ? 24 : 0))
        .offset(y: lifted ? -6 * scale : 0)
    }

    @ViewBuilder
    private func dumbbellView(scale: CGFloat) -> some View {
        HStack(spacing: 2 * scale) {
            RoundedRectangle(cornerRadius: 2 * scale)
                .fill(Color(hex: 0x2C3440))
                .frame(width: 6 * scale, height: 16 * scale)
            RoundedRectangle(cornerRadius: 1.5 * scale)
                .fill(Color(hex: 0x8F9BA8))
                .frame(width: 10 * scale, height: 4 * scale)
            RoundedRectangle(cornerRadius: 2 * scale)
                .fill(Color(hex: 0x2C3440))
                .frame(width: 6 * scale, height: 16 * scale)
        }
    }

    @ViewBuilder
    private func headView(scale: CGFloat) -> some View {
        ZStack {
            // 脸型
            RoundedRectangle(cornerRadius: 26 * scale, style: .continuous)
                .fill(appearance.skinColor)
                .frame(width: 58 * scale, height: 56 * scale)
                .shadow(color: .black.opacity(0.05), radius: 4, y: 2)

            // 发型
            hairOverlay(scale: scale)

            // 眼睛与腮红
            VStack(spacing: 5 * scale) {
                HStack(spacing: 16 * scale) {
                    Circle().fill(Color(hex: 0x1D1A18)).frame(width: 5.5 * scale, height: 5.5 * scale)
                    Circle().fill(Color(hex: 0x1D1A18)).frame(width: 5.5 * scale, height: 5.5 * scale)
                }
                HStack(spacing: 22 * scale) {
                    Ellipse().fill(Color(hex: 0xFF9482).opacity(0.45)).frame(width: 10 * scale, height: 5 * scale)
                    Ellipse().fill(Color(hex: 0xFF9482).opacity(0.45)).frame(width: 10 * scale, height: 5 * scale)
                }
                // 微笑嘴型
                Capsule()
                    .fill(Color(hex: 0x9F6455))
                    .frame(width: pose == .celebrate ? 12 * scale : 8 * scale, height: 2.8 * scale)
            }
            .offset(y: 6 * scale)
        }
    }

    @ViewBuilder
    private func hairOverlay(scale: CGFloat) -> some View {
        let hairColor = Color(hex: 0x3D3530)
        switch appearance.hairstyleIndex {
        case 1: // 清爽寸头
            Capsule()
                .fill(hairColor)
                .frame(width: 56 * scale, height: 20 * scale)
                .offset(y: -22 * scale)
        case 2: // 运动马尾
            ZStack {
                Circle()
                    .fill(hairColor)
                    .frame(width: 24 * scale, height: 24 * scale)
                    .offset(x: 24 * scale, y: -22 * scale)
                Capsule()
                    .fill(hairColor)
                    .frame(width: 60 * scale, height: 24 * scale)
                    .offset(y: -22 * scale)
            }
        case 3: // 蓬松卷发
            HStack(spacing: -8 * scale) {
                Circle().fill(hairColor).frame(width: 26 * scale, height: 26 * scale)
                Circle().fill(hairColor).frame(width: 30 * scale, height: 30 * scale)
                Circle().fill(hairColor).frame(width: 26 * scale, height: 26 * scale)
            }
            .offset(y: -24 * scale)
        default: // Mee 默认侧分短发
            ZStack {
                RoundedRectangle(cornerRadius: 24 * scale, style: .continuous)
                    .fill(hairColor)
                    .frame(width: 62 * scale, height: 28 * scale)
                    .offset(y: -20 * scale)
                RoundedRectangle(cornerRadius: 10 * scale)
                    .fill(hairColor)
                    .frame(width: 16 * scale, height: 34 * scale)
                    .offset(x: 25 * scale, y: -2 * scale)
            }
        }
    }
}
