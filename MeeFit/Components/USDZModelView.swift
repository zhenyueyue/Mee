import SwiftUI
import SceneKit

/// 生产级原生 SceneKit 3D 骨骼动作播放器：
/// - 自动修正 Blender (Z-up) → SceneKit (Y-up) 坐标系
/// - 锁定仅绕 Y 轴水平平面 360° 旋转（禁止上下乱翻），支持外部手势控制与一键平滑回正
/// - 按真实世界 boundingSphere 自动计算相机距离与动态 zNear/zFar
struct USDZModelView: UIViewRepresentable {
    let modelName: String
    /// 水平旋转角度（弧度，0 为默认 3/4 正面视角）
    var yawRadians: Float = 0

    final class Coordinator {
        var loadedModelName: String = ""
        weak var turntableNode: SCNNode?
    }

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIView(context: Context) -> SCNView {
        let view = SCNView()
        view.backgroundColor = .clear
        // 关闭自由乱翻相机，改为外层手势控制水平转台旋转
        view.allowsCameraControl = false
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
        if let turntable = context.coordinator.turntableNode {
            SCNTransaction.begin()
            SCNTransaction.animationDuration = 0.12
            turntable.eulerAngles.y = yawRadians
            SCNTransaction.commit()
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

        // 外层转台节点：只绕 Y 轴水平旋转
        let turntableNode = SCNNode()
        turntableNode.eulerAngles.y = yawRadians
        coordinator.turntableNode = turntableNode

        // 内层坐标系修正节点：Blender Z-up → SceneKit Y-up
        let orientNode = SCNNode()
        orientNode.eulerAngles = SCNVector3(-Float.pi / 2, 0, 0)
        for child in loadedScene.rootNode.childNodes {
            orientNode.addChildNode(child)
        }
        turntableNode.addChildNode(orientNode)
        stageScene.rootNode.addChildNode(turntableNode)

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

        // 将转台旋转中心对齐角色水平中心，保证原地平稳转圈不偏心
        orientNode.position = SCNVector3(-center.x, 0, -center.z)
        let focusCenter = SCNVector3(0, center.y, 0)

        // 柔和棚拍三点光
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

        // 舒适构图距离：确保头顶与脚底完整不裁切且占比饱满
        let fovDegrees: CGFloat = 34
        let fovRadians = Float(fovDegrees * .pi / 180.0)
        let distance = (radius / sin(fovRadians * 0.5)) * 0.96

        let cameraNode = SCNNode()
        let camera = SCNCamera()
        camera.fieldOfView = fovDegrees
        camera.zNear = max(0.0002, Double(radius * 0.04))
        camera.zFar = max(50.0, Double(radius * 60.0))
        cameraNode.camera = camera

        cameraNode.position = SCNVector3(
            distance * 0.16,
            focusCenter.y + distance * 0.06,
            distance
        )
        cameraNode.look(at: focusCenter)
        stageScene.rootNode.addChildNode(cameraNode)

        view.scene = stageScene
        view.pointOfView = cameraNode
        view.isPlaying = true
    }
}
