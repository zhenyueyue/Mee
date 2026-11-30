import Foundation
#if canImport(WatchConnectivity)
import WatchConnectivity
#endif

/// Apple Watch 通信同步骨架（后续扩展 watchOS Target 后可直接推送课表与心率）
final class WatchSyncManager: NSObject {
    static let shared = WatchSyncManager()

    var connectionStatusText: String {
        #if canImport(WatchConnectivity)
        if WCSession.isSupported() {
            return WCSession.default.isPaired ? "已配对（待安装手表端）" : "框架已就绪"
        }
        #endif
        return "框架已就绪"
    }

    private override init() {
        super.init()
        #if canImport(WatchConnectivity)
        if WCSession.isSupported() {
            WCSession.default.delegate = self
            WCSession.default.activate()
        }
        #endif
    }

    func pushTodayPlanSummary(title: String, exercisesCount: Int) {
        #if canImport(WatchConnectivity)
        guard WCSession.isSupported(), WCSession.default.activationState == .activated else { return }
        try? WCSession.default.updateApplicationContext([
            "sessionTitle": title,
            "exercisesCount": exercisesCount,
            "syncedAt": Date().timeIntervalSince1970
        ])
        #endif
    }
}

#if canImport(WatchConnectivity)
extension WatchSyncManager: WCSessionDelegate {
    func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {}
    func sessionDidBecomeInactive(_ session: WCSession) {}
    func sessionDidDeactivate(_ session: WCSession) {
        session.activate()
    }
}
#endif
