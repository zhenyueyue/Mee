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

    var outfitHueRotation: Angle {
        switch outfitColorIndex {
        case 1: return .degrees(-48)
        case 2: return .degrees(145)
        case 3: return .degrees(0)
        default: return .degrees(0)
        }
    }

    var outfitSaturation: Double {
        outfitColorIndex == 3 ? 0.25 : 1.0
    }
}

/// 统一可扩展的 AI Twin 角色渲染器（渲染优先级）：
/// 1. 本地 / 远程 `.mp4` 无缝循环动画（最精致、零穿模、外部 Agent 可通过 videoUrl 无限扩展）
/// 2. 本地 `.usdz` 真 3D 骨骼模型（支持仅水平面 360° 滑动旋转 + 一键回正）
/// 3. 远程 / 本地高清 3D 渲染静态图（自然呼吸微动效兜底）
struct AITwinAvatarView: View {
    var appearance: TwinAppearance
    var pose: TwinPose = .idle
    var size: CGFloat = 180
    var fillStage: Bool = false
    var isAnimating: Bool = true
    var videoName: String? = nil
    var videoUrl: String? = nil
    var usdzModelName: String? = nil
    var mediaUrl: String? = nil

    @State private var yawRadians: Float = 0
    @State private var dragStartYaw: Float = 0
    @State private var isDragging: Bool = false

    private var resolvedVideoURL: URL? {
        // 1. 优先匹配本地专属动作视频（如 "bench_press.mp4"）
        if let vName = videoName, !vName.isEmpty {
            let clean = vName.replacingOccurrences(of: ".mp4", with: "")
            if let local = Bundle.main.url(forResource: clean, withExtension: "mp4") {
                return local
            }
        }
        // 2. 兼容直接按 usdzModelName 同名放的 .mp4（方便平滑迁移）
        if let uName = usdzModelName, !uName.isEmpty {
            let clean = uName.replacingOccurrences(of: ".usdz", with: "")
            if let local = Bundle.main.url(forResource: clean, withExtension: "mp4") {
                return local
            }
        }
        // 3. 外部 Agent 下发的远程循环动画 URL
        if let remoteStr = videoUrl, !remoteStr.isEmpty, let url = URL(string: remoteStr) {
            return url
        }
        // 4. 默认姿态同名本地视频（如 "twin_idle.mp4"）
        if let fallbackLocal = Bundle.main.url(forResource: pose.assetName, withExtension: "mp4") {
            return fallbackLocal
        }
        return nil
    }

    private var resolvedUSDZName: String? {
        if let custom = usdzModelName, !custom.isEmpty {
            let clean = custom.replacingOccurrences(of: ".usdz", with: "")
            if Bundle.main.url(forResource: clean, withExtension: "usdz") != nil {
                return clean
            }
        }
        if Bundle.main.url(forResource: pose.assetName, withExtension: "usdz") != nil {
            return pose.assetName
        }
        return nil
    }

    var body: some View {
        Group {
            if let vURL = resolvedVideoURL {
                LoopingVideoView(videoURL: vURL)
                    .mask(
                        RadialGradient(
                            gradient: Gradient(stops: [
                                .init(color: .black, location: 0.0),
                                .init(color: .black, location: 0.80),
                                .init(color: .clear, location: 1.0)
                            ]),
                            center: .center,
                            startRadius: 0,
                            endRadius: (fillStage ? max(size, 300) : size) * 0.58
                        )
                    )
            } else if let usdz = resolvedUSDZName {
                ZStack(alignment: .topTrailing) {
                    USDZModelView(modelName: usdz, yawRadians: yawRadians)
                        .contentShape(Rectangle())
                        .gesture(
                            DragGesture(minimumDistance: 4)
                                .onChanged { value in
                                    if !isDragging {
                                        isDragging = true
                                        dragStartYaw = yawRadians
                                    }
                                    // 仅水平方向控制 Y 轴旋转（约滑过 180pt 转 180°）
                                    yawRadians = dragStartYaw + Float(value.translation.width) * 0.015
                                }
                                .onEnded { _ in
                                    isDragging = false
                                }
                        )

                    // 旋转偏离默认角度时，右上角浮现极简「回正」按钮
                    if abs(yawRadians) > 0.12 {
                        Button {
                            withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                                yawRadians = 0
                            }
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: "arrow.counterclockwise")
                                    .font(.system(size: 11, weight: .bold))
                                Text("回正")
                                    .font(.system(size: 11, weight: .bold, design: .rounded))
                            }
                            .foregroundStyle(MeeTheme.brandBlue)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(Color.white.opacity(0.9))
                            .clipShape(Capsule())
                            .overlay(Capsule().stroke(MeeTheme.softBlueBorder, lineWidth: 1))
                            .shadow(color: Color.black.opacity(0.06), radius: 4, y: 2)
                        }
                        .padding(.top, 8)
                        .padding(.trailing, 14)
                        .transition(.opacity.combined(with: .scale(scale: 0.85)))
                    }
                }
                .onChange(of: usdz) { _, _ in
                    yawRadians = 0
                }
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
        .modifier(StageFrameModifier(fillStage: fillStage, size: size))
    }

    @ViewBuilder
    private func styledCharacterImage(_ image: Image) -> some View {
        let effectiveSize = fillStage ? max(size, 280) : size
        TimelineView(.animation(paused: !isAnimating)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            let wave = isAnimating ? sin(t * 2.6) : 0
            let yOffset: CGFloat = {
                switch pose {
                case .celebrate: return CGFloat(-abs(wave)) * (effectiveSize * 0.04)
                case .squatting: return CGFloat(wave) * (effectiveSize * 0.025)
                default: return CGFloat(wave) * (effectiveSize * 0.015)
                }
            }()
            let scaleAnim: CGFloat = 1.0 + CGFloat(wave) * 0.015

            image
                .resizable()
                .scaledToFit()
                .hueRotation(appearance.outfitHueRotation)
                .saturation(appearance.outfitSaturation)
                .clipShape(RoundedRectangle(cornerRadius: effectiveSize * 0.22, style: .continuous))
                .mask(
                    RadialGradient(
                        gradient: Gradient(stops: [
                            .init(color: .black, location: 0.0),
                            .init(color: .black, location: 0.78),
                            .init(color: .clear, location: 1.0)
                        ]),
                        center: .center,
                        startRadius: 0,
                        endRadius: effectiveSize * 0.56
                    )
                )
                .scaleEffect(scaleAnim)
                .offset(y: yOffset)
        }
    }
}

private struct StageFrameModifier: ViewModifier {
    let fillStage: Bool
    let size: CGFloat

    func body(content: Content) -> some View {
        if fillStage {
            content.frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            content.frame(width: size, height: size)
        }
    }
}
