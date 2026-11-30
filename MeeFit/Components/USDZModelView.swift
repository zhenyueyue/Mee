import SwiftUI
import SceneKit

/// 生产级原生 SceneKit 3D 骨骼动作播放器：
/// - 自动修正 Blender (Z-up) → SceneKit (Y-up) 坐标系，确保小人直立正面朝向用户
/// - 保留完整 USDZ 骨骼层级与无限循环动画
/// - 按真实世界 boundingSphere 自动计算相机距离与动态 zNear/zFar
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
              let loadedScene = try? SCNScene(url: url, options: [.checkConsistency: true]) else {
            return
        }

        let stageScene = SCNScene()
        stageScene.background.contents = UIColor.clear

        // 将 Blender Z-up 坐标系转为 SceneKit Y-up（+Z 头顶转到 +Y，-Y 正脸转到 +Z 面向屏幕）
        let orientNode = SCNNode()
        orientNode.eulerAngles = SCNVector3(-Float.pi / 2, 0, 0)
        for child in loadedScene.rootNode.childNodes {
            orientNode.addChildNode(child)
        }
        stageScene.rootNode.addChildNode(orientNode)

        // 强制模型内所有骨骼动画无限循环播放
        orientNode.enumerateHierarchy { node, _ in
            for key in node.animationKeys {
                if let player = node.animationPlayer(forKey: key) {
                    player.animation.repeatCount = .greatestFiniteMagnitude
                    player.play()
                }
            }
        }

        // 计算旋转直立后的真实世界包围球
        let sphere = stageScene.rootNode.boundingSphere
        let center = sphere.center
        let radius = max(sphere.radius, 0.005)

        // 配置柔和棚拍三点光（还原 Mee 明亮柔和的 3D 黏土质感）
        let ambientNode = SCNNode()
        ambientNode.light = SCNLight()
        ambientNode.light?.type = .ambient
        ambientNode.light?.intensity = 760
        ambientNode.light?.color = UIColor(red: 0.95, green: 0.98, blue: 1.0, alpha: 1.0)
        stageScene.rootNode.addChildNode(ambientNode)

        let keyLightNode = SCNNode()
        keyLightNode.light = SCNLight()
        keyLightNode.light?.type = .directional
        keyLightNode.light?.intensity = 880
        keyLightNode.light?.castsShadow = false
        keyLightNode.eulerAngles = SCNVector3(-Float.pi / 4, Float.pi / 5, 0)
        stageScene.rootNode.addChildNode(keyLightNode)

        let fillLightNode = SCNNode()
        fillLightNode.light = SCNLight()
        fillLightNode.light?.type = .directional
        fillLightNode.light?.intensity = 420
        fillLightNode.light?.color = UIColor(red: 0.86, green: 0.94, blue: 1.0, alpha: 1.0)
        fillLightNode.eulerAngles = SCNVector3(-Float.pi / 6, -Float.pi / 3, 0)
        stageScene.rootNode.addChildNode(fillLightNode)

        // 拉近镜头让小人饱满占满上方展示区
        let fovDegrees: CGFloat = 32
        let fovRadians = Float(fovDegrees * .pi / 180.0)
        let distance = (radius / sin(fovRadians * 0.5)) * 0.86

        let cameraNode = SCNNode()
        let camera = SCNCamera()
        camera.fieldOfView = fovDegrees
        camera.zNear = max(0.0002, Double(radius * 0.04))
        camera.zFar = max(50.0, Double(radius * 60.0))
        cameraNode.camera = camera

        // 经典 3/4 正面微俯视视角
        cameraNode.position = SCNVector3(
            center.x + distance * 0.20,
            center.y + distance * 0.08,
            center.z + distance
        )
        cameraNode.look(at: center)
        stageScene.rootNode.addChildNode(cameraNode)

        view.scene = stageScene
        view.pointOfView = cameraNode
        view.isPlaying = true
    }
}
