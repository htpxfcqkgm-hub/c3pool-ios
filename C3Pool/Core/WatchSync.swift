import Foundation
import WatchConnectivity

/// 把钱包地址同步给配对的手表。没有手表 App 时完全静默，不影响主流程。
final class WatchSync: NSObject, WCSessionDelegate {
    static let shared = WatchSync()

    private static let addressKey = "c3pool.address"

    func activate() {
        guard WCSession.isSupported() else { return }
        let s = WCSession.default
        s.delegate = self
        s.activate()
    }

    func push(_ address: String) {
        guard WCSession.isSupported() else { return }
        let s = WCSession.default
        guard s.activationState == .activated else { return }
        let ctx: [String: Any] = ["address": address]
        try? s.updateApplicationContext(ctx)
    }

    func pushStored() {
        let addr = UserDefaults.standard.string(forKey: Self.addressKey) ?? ""
        push(addr)
    }

    // MARK: - WCSessionDelegate

    func session(_ session: WCSession,
                 activationDidCompleteWith activationState: WCSessionActivationState,
                 error: Error?) {
        guard activationState == .activated else { return }
        pushStored()
    }

    func sessionDidBecomeInactive(_ session: WCSession) {}

    func sessionDidDeactivate(_ session: WCSession) {
        session.activate()
    }
}
