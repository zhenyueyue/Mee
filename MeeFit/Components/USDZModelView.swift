import SwiftUI
import SceneKit

/// 生产级原生 SceneKit 3D 骨骼动作播放器：
/// - 只要把 .usdz 放到 MeeFit/Resources/Models/ 并在动作里填 usdzModelName 即可自动播放
/// - 支持切换动作自动刷新、骨骼动画无限循环、自动归一化尺寸与居中、Mee 同款柔和棚拍打光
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

        // 容器节点：将任意单位（cm/m）导出的 3D 角色自动缩放到标准高度并脚底居中
        let modelContainer = SCNNode()
        for child in loadedScene.rootNode.childNodes {
            modelContainer.addChildNode(child)
        }

        let (minVec, maxVec) = modelContainer.boundingBox
        let rawHeight = max(maxVec.y - minVec.y, 0.001)
        let targetHeight: Float = 1.65
        let scaleFactor = targetHeight / rawHeight
        modelContainer.scale = SCNVector3(scaleFactor, scaleFactor, scaleFactor)

        let centerX = (minVec.x + maxVec.x) * 0.5 * scaleFactor
        let centerZ = (minVec.z + maxVec.z) * 0.5 * scaleFactor
        let bottomY = minVec.y * scaleFactor
        modelContainer.position = SCNVector3(-centerX, -bottomY - targetHeight * 0.5, -centerZ)

        // 强制模型内所有骨骼动画无限循环播放
        modelContainer.enumerateHierarchy { node, _ in
            for key in node.animationKeys {
                if let player = node.animationPlayer(forKey: key) {
                    player.animation.repeatCount = .greatestFiniteMagnitude
                    player.play()
                }
            }
        }
        stageScene.rootNode.addChildNode(modelContainer)

        // 配置柔和棚拍三点光（还原 Mee 明亮柔和的 3D 黏土质感）
        let ambientNode = SCNNode()
        ambientNode.light = SCNLight()
        ambientNode.light?.type = .ambient
        ambientNode.light?.intensity = 650
        ambientNode.light?.color = UIColor(red: 0.94, green: 0.97, blue: 1.0, alpha: 1.0)
        stageScene.rootNode.addChildNode(ambientNode)

        let keyLightNode = SCNNode()
        keyLightNode.light = SCNLight()
        keyLightNode.light?.type = .directional
        keyLightNode.light?.intensity = 900
        keyLightNode.light?.castsShadow = false
        keyLightNode.eulerAngles = SCNVector3(-Float.pi / 4, Float.pi / 5, 0)
        stageScene.rootNode.addChildNode(keyLightNode)

        let fillLightNode = SCNNode()
        fillLightNode.light = SCNLight()
        fillLightNode.light?.type = .directional
        fillLightNode.light?.intensity = 420
        fillLightNode.light?.color = UIColor(red: 0.85, green: 0.94, blue: 1.0, alpha: 1.0)
        fillLightNode.eulerAngles = SCNVector3(-Float.pi / 6, -Float.pi / 3, 0)
        stageScene.rootNode.addChildNode(fillLightNode)

        // 标准 3/4 正面微俯视镜头
        let cameraNode = SCNNode()
        cameraNode.camera = SCNCamera()
        cameraNode.camera?.fieldOfView = 36
        cameraNode.position = SCNVector3(0, 0.15, 3.2)
        cameraNode.look(at: SCNVector3(0, 0.0, 0))
        stageScene.rootNode.addChildNode(cameraNode)

        view.scene = stageScene
        view.pointOfView = cameraNode
        view.isPlaying = true
    }
}
