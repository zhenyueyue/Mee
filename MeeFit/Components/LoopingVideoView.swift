import SwiftUI
import AVFoundation

/// 原生无缝循环动画播放器（基于 AVQueuePlayer + AVPlayerLooper）：
/// - 静音播放且不抢占系统音乐（健身时听歌完全不受影响）
/// - 支持本地 Bundle `.mp4` 与外部 Agent 下发的远程 `videoUrl`
/// - 自动释放内存，切换动作时无缝替换视频源
struct LoopingVideoView: UIViewRepresentable {
    let videoURL: URL

    final class Coordinator {
        var currentURL: URL?
        var queuePlayer: AVQueuePlayer?
        var looper: AVPlayerLooper?
    }

    final class PlayerContainerView: UIView {
        override static var layerClass: AnyClass { AVPlayerLayer.self }
        var playerLayer: AVPlayerLayer { layer as! AVPlayerLayer }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIView(context: Context) -> PlayerContainerView {
        // 确保静音动画不会打断用户正在播放的后台音乐
        try? AVAudioSession.sharedInstance().setCategory(.ambient, options: [.mixWithOthers])

        let view = PlayerContainerView()
        view.backgroundColor = .clear
        view.playerLayer.videoGravity = .resizeAspect
        view.playerLayer.backgroundColor = UIColor.clear.cgColor
        loadVideo(url: videoURL, into: view, coordinator: context.coordinator)
        return view
    }

    func updateUIView(_ uiView: PlayerContainerView, context: Context) {
        if context.coordinator.currentURL != videoURL {
            loadVideo(url: videoURL, into: uiView, coordinator: context.coordinator)
        }
    }

    static func dismantleUIView(_ uiView: PlayerContainerView, coordinator: Coordinator) {
        coordinator.queuePlayer?.pause()
        coordinator.looper?.disableLooping()
        coordinator.looper = nil
        coordinator.queuePlayer = nil
        uiView.playerLayer.player = nil
    }

    private func loadVideo(url: URL, into view: PlayerContainerView, coordinator: Coordinator) {
        coordinator.queuePlayer?.pause()
        coordinator.looper?.disableLooping()

        let item = AVPlayerItem(url: url)
        let player = AVQueuePlayer()
        player.isMuted = true
        player.actionAtItemEnd = .none

        let looper = AVPlayerLooper(player: player, templateItem: item)
        coordinator.currentURL = url
        coordinator.queuePlayer = player
        coordinator.looper = looper

        view.playerLayer.player = player
        player.play()
    }
}
