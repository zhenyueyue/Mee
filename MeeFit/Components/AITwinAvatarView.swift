import SwiftUI

/// AI Twin 动作姿态（与 Assets.xcassets 中的 3D 渲染素材一一对应）
enum TwinPose: String, CaseIterable, Codable {
    case idle        // 站立待机 / 组间放松
    case pushing     // 上肢推举 / 卧推
    case pulling     // 绳索划船 / 下拉
    case squatting   // 下肢深蹲
    case core        // 核心仰卧卷腹
    case celebrate   // 训练完成欢呼庆祝

    var assetName: String {
        switch self {
        case .idle: return "twin_idle"
        case .pushing: return "twin_pushing"
        case .pulling: return "twin_pulling"
        case .squatting: return "twin_squatting"
        case .core: return "twin_core"
        case .celebrate: return "twin_celebrate"
        }
    }
}

/// AI Twin 外观定制配置（保留给未来真 3D 换装与个性化偏好扩展）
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

    /// 穿搭色调微调（用于外观定制页实时预览差异化效果）
    var outfitHueRotation: Angle {
        switch outfitColorIndex {
        case 1: return .degrees(-48)  // 薄荷绿系
        case 2: return .degrees(145)  // 珊瑚橙系
        case 3: return .degrees(0)    // 暗夜系（配合低饱和度）
        default: return .degrees(0)
        }
    }

    var outfitSaturation: Double {
        outfitColorIndex == 3 ? 0.25 : 1.0
    }
}

/// 统一可扩展的 AI Twin 角色渲染器：
/// 1. 若外部 Agent 指定了本地 .usdz 3D 骨骼模型 → 直接使用原生 SceneKit 真 3D 播放
/// 2. 若外部 Agent 指定了远程 mediaUrl → 动态加载远程高清动作示范图（无限扩展动作库）
/// 3. 默认加载内置 Mee 同款柔和 3D 黏土渲染角色素材 + 自然呼吸/发力微动效 + 边缘羽化融合
struct AITwinAvatarView: View {
    var appearance: TwinAppearance
    var pose: TwinPose = .idle
    var size: CGFloat = 180
    var isAnimating: Bool = true
    var usdzModelName: String? = nil
    var mediaUrl: String? = nil

    private var resolvedUSDZName: String? {
        // 1. 优先使用外部 Agent 指定的专属动作模型（如 "bench_press"）
        if let custom = usdzModelName, !custom.isEmpty {
            let clean = custom.replacingOccurrences(of: ".usdz", with: "")
            if Bundle.main.url(forResource: clean, withExtension: "usdz") != nil {
                return clean
            }
        }
        // 2. 其次自动探测与当前姿态同名的默认 3D 模型（如 "twin_squatting.usdz"）
        if Bundle.main.url(forResource: pose.assetName, withExtension: "usdz") != nil {
            return pose.assetName
        }
        return nil
    }

    var body: some View {
        Group {
            if let usdz = resolvedUSDZName {
                USDZModelView(modelName: usdz)
                    .frame(width: size, height: size)
            } else if let urlStr = mediaUrl, let url = URL(string: urlStr) {
                AsyncImage(url: url) { phase in
                    switch phase {
                    case .success(let image):
                        styledCharacterImage(image)
                    default:
                        styledCharacterImage(Image(pose.assetName))
                    }
                }
            } else {
                styledCharacterImage(Image(pose.assetName))
            }
        }
        .frame(width: size, height: size)
    }

    @ViewBuilder
    private func styledCharacterImage(_ image: Image) -> some View {
        TimelineView(.animation(paused: !isAnimating)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            let wave = isAnimating ? sin(t * 2.6) : 0
            let yOffset: CGFloat = {
                switch pose {
                case .celebrate: return CGFloat(-abs(wave)) * (size * 0.05)
                case .squatting: return CGFloat(wave) * (size * 0.03)
                case .pushing, .pulling: return CGFloat(wave) * (size * 0.02)
                default: return CGFloat(wave) * (size * 0.015)
                }
            }()
            let scaleAnim: CGFloat = {
                switch pose {
                case .pushing, .pulling, .core:
                    return 1.0 + CGFloat(wave) * 0.022
                default:
                    return 1.0 + CGFloat(wave) * 0.01
                }
            }()

            image
                .resizable()
                .scaledToFit()
                .hueRotation(appearance.outfitHueRotation)
                .saturation(appearance.outfitSaturation)
                .clipShape(RoundedRectangle(cornerRadius: size * 0.24, style: .continuous))
                // 柔和径向羽化遮罩，使 3D 图的浅冰蓝背景与 App 渐变背景无缝融合
                .mask(
                    RadialGradient(
                        gradient: Gradient(stops: [
                            .init(color: .black, location: 0.0),
                            .init(color: .black, location: 0.78),
                            .init(color: .clear, location: 1.0)
                        ]),
                        center: .center,
                        startRadius: 0,
                        endRadius: size * 0.56
                    )
                )
                .scaleEffect(scaleAnim)
                .offset(y: yOffset)
        }
    }
}
