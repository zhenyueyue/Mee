import SwiftUI
import SceneKit

/// 生产级原生 SceneKit 3D 骨骼动作播放器：
/// - 保留完整 USDZ 骨骼层级与无限循环动画
/// - 按真实世界 boundingSphere 自动计算相机距离与动态 zNear/zFar（彻底杜绝近裁剪穿模）
/// - 配置 Mee 同款柔和三点棚拍光
struct USDZModelView: UIViewRepresentable {
    let modelName: String
    var allowsCameraControl: Bool = true

    final class Coordinator {
        var loadedModelName: String = ""
    }

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIView(context: Context) -> SCNView {
        let view = SCNView()
        view.backgroundColor = .clear
        view.allowsCameraControl = allowsCameraControl
        view.antialiasingMode = .multisampling4X
        view.autoenablesDefaultLighting = false
        view.loops = true
        view.isPlaying = true
        loadScene(into: view, coordinator: context.coordinator)
        return view
    }

    func updateUIView(_ uiView: SCNView, context: Context) {
        if context.coordinator.loadedModelName != modelName {
            loadScene(into: uiView, coordinator: context.coordinator)
        }
    }

    private func loadScene(into view: SCNView, coordinator: Coordinator) {
        let cleanName = modelName.replacingOccurrences(of: ".usdz", with: "")
        coordinator.loadedModelName = modelName

        guard let url = Bundle.main.url(forResource: cleanName, withExtension: "usdz"),
              let scene = try? SCNScene(url: url, options: [.checkConsistency: true]) else {
            return
        }

        scene.background.contents = UIColor.clear

        // 强制模型内所有骨骼动画无限循环播放
        scene.rootNode.enumerateHierarchy { node, _ in
            for key in node.animationKeys {
                if let player = node.animationPlayer(forKey: key) {
                    player.animation.repeatCount = .greatestFiniteMagnitude
                    player.play()
                }
            }
        }

        // 计算真实世界包围球（自动适配 0.01 厘米缩放或 1.0 米缩放）
        let sphere = scene.rootNode.boundingSphere
        let center = sphere.center
        let radius = max(sphere.radius, 0.005)

        // 配置柔和棚拍三点光
        let ambientNode = SCNNode()
        ambientNode.light = SCNLight()
        ambientNode.light?.type = .ambient
        ambientNode.light?.intensity = 720
        ambientNode.light?.color = UIColor(red: 0.95, green: 0.98, blue: 1.0, alpha: 1.0)
        scene.rootNode.addChildNode(ambientNode)

        let keyLightNode = SCNNode()
        keyLightNode.light = SCNLight()
        keyLightNode.light?.type = .directional
        keyLightNode.light?.intensity = 880
        keyLightNode.light?.castsShadow = false
        keyLightNode.eulerAngles = SCNVector3(-Float.pi / 4, Float.pi / 5, 0)
        scene.rootNode.addChildNode(keyLightNode)

        let fillLightNode = SCNNode()
        fillLightNode.light = SCNLight()
        fillLightNode.light?.type = .directional
        fillLightNode.light?.intensity = 420
        fillLightNode.light?.color = UIColor(red: 0.86, green: 0.94, blue: 1.0, alpha: 1.0)
        fillLightNode.eulerAngles = SCNVector3(-Float.pi / 6, -Float.pi / 3, 0)
        scene.rootNode.addChildNode(fillLightNode)

        // 按包围球半径精确推算相机距离与动态 zNear / zFar，确保全身居中完整入画
        let fovDegrees: CGFloat = 34
        let fovRadians = Float(fovDegrees * .pi / 180.0)
        let distance = (radius / sin(fovRadians * 0.5)) * 1.18

        let cameraNode = SCNNode()
        let camera = SCNCamera()
        camera.fieldOfView = fovDegrees
        camera.zNear = max(0.0002, Double(radius * 0.05))
        camera.zFar = max(50.0, Double(radius * 60.0))
        cameraNode.camera = camera

        // 轻微 3/4 侧面微俯视视角（正面表情清晰，深蹲/平板支撑侧面幅度也清晰）
        cameraNode.position = SCNVector3(
            center.x + distance * 0.22,
            center.y + distance * 0.14,
            center.z + distance
        )
        cameraNode.look(at: center)
        scene.rootNode.addChildNode(cameraNode)

        view.scene = scene
        view.pointOfView = cameraNode
        view.isPlaying = true
    }
}
