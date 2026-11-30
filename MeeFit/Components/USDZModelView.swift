import SwiftUI
import SceneKit

/// 原生 SceneKit 3D 模型播放器：未来只要往项目里丢 .usdz 骨骼动画文件，即可直接真 3D 播放标准健身动作
struct USDZModelView: UIViewRepresentable {
    let modelName: String
    var allowsCameraControl: Bool = true

    func makeUIView(context: Context) -> SCNView {
        let view = SCNView()
        view.backgroundColor = .clear
        view.autoenablesDefaultLighting = true
        view.allowsCameraControl = allowsCameraControl
        view.antialiasingMode = .multisampling4X
        loadScene(into: view)
        return view
    }

    func updateUIView(_ uiView: SCNView, context: Context) {
        if uiView.scene == nil {
            loadScene(into: uiView)
        }
    }

    private func loadScene(into view: SCNView) {
        let cleanName = modelName.replacingOccurrences(of: ".usdz", with: "")
        if let url = Bundle.main.url(forResource: cleanName, withExtension: "usdz"),
           let scene = try? SCNScene(url: url, options: nil) {
            scene.background.contents = UIColor.clear
            view.scene = scene
            view.isPlaying = true
        }
    }
}
