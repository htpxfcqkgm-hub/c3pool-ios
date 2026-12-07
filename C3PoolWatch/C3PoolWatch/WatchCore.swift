import Foundation
import WatchConnectivity

// MARK: - 容错解码

extension KeyedDecodingContainer {
    func wDbl(_ k: K) -> Double {
        if let v = try? decode(Double.self, forKey: k) { return v }
        if let v = try? decode(Int.self, forKey: k) { return Double(v) }
        if let v = try? decode(String.self, forKey: k), let d = Double(v) { return d }
        return 0
    }
}

// MARK: - 数据

struct WatchMiner: Decodable {
    let hash: Double
    var amtDue: Double

    enum CodingKeys: String, CodingKey { case hash, amtDue }

    init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        hash = c.wDbl(.hash)
        amtDue = c.wDbl(.amtDue)
    }
}

struct WatchPool: Decodable {
    let hashRate: Double
    enum CodingKeys: String, CodingKey { case hashRate }
    init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        hashRate = c.wDbl(.hashRate)
    }
}

// MARK: - 网络

enum WatchAPI {
    static let host = "https://api.blockschina.net"

    private static let session: URLSession = {
        let cfg = URLSessionConfiguration.default
        cfg.timeoutIntervalForRequest = 15
        cfg.timeoutIntervalForResource = 20
        cfg.requestCachePolicy = .reloadIgnoringLocalCacheData
        return URLSession(configuration: cfg)
    }()

    static func esc(_ s: String) -> String {
        s.addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? s
    }

    private static func data(_ path: String) async throws -> Data {
        guard let url = URL(string: host + path) else { throw URLError(.badURL) }
        var req = URLRequest(url: url)
        req.setValue("application/json", forHTTPHeaderField: "Accept")
        req.setValue("C3Pool-Watch/1.1 (watchOS)", forHTTPHeaderField: "User-Agent")
        let (d, _) = try await session.data(for: req)
        return d
    }

    static func miner(_ address: String) async throws -> WatchMiner {
        let d = try await data("/miner/\(esc(address))/stats")
        return try JSONDecoder().decode(WatchMiner.self, from: d)
    }

    static func pool() async throws -> WatchPool {
        let d = try await data("/pool/stats")
        return try JSONDecoder().decode(WatchPool.self, from: d)
    }
}

// MARK: - 数字格式化

enum WatchFmt {
    static func hash(_ h: Double) -> String {
        guard h.isFinite, h > 0 else { return "0 H/s" }
        let units = ["H/s", "kH/s", "MH/s", "GH/s", "TH/s", "PH/s", "EH/s"]
        var v = h
        var i = 0
        while v >= 1000 && i < units.count - 1 { v /= 1000; i += 1 }
        let digits = v >= 100 ? 0 : (v >= 10 ? 1 : 2)
        return String(format: "%.\(digits)f", v) + " " + units[i]
    }

    static func xmr(_ raw: Double) -> String {
        guard raw.isFinite else { return "0" }
        let v = raw / 1e12
        if v >= 100 { return String(format: "%.2f", v) }
        if v >= 1 { return String(format: "%.4f", v) }
        if v >= 0.0001 { return String(format: "%.6f", v) }
        return String(format: "%.8f", v)
    }
}

// MARK: - 状态

@MainActor
final class WatchModel: ObservableObject {
    @Published var myHash: Double = 0
    @Published var due: Double = 0
    @Published var poolHash: Double = 0
    @Published var updated: Date?
    @Published var error: String?
    @Published var loading = false

    func load(address: String) async {
        let addr = address.trimmingCharacters(in: .whitespacesAndNewlines)
        guard addr.count >= 20 else {
            error = "先在 iPhone 上的 C3Pool 里填好钱包地址"
            return
        }
        loading = true
        defer { loading = false }
        do {
            let m = try await WatchAPI.miner(addr)
            myHash = m.hash
            due = m.amtDue
            error = nil
        } catch {
            self.error = "读取失败，检查网络后重试"
        }
        if let p = try? await WatchAPI.pool() {
            poolHash = p.hashRate
        }
        updated = Date()
    }
}

// MARK: - 与 iPhone 通信

final class WatchLink: NSObject, ObservableObject, WCSessionDelegate {
    @Published var address: String = ""

    override init() {
        super.init()
        address = UserDefaults.standard.string(forKey: "c3pool.address") ?? ""
        if WCSession.isSupported() {
            WCSession.default.delegate = self
            WCSession.default.activate()
        }
    }

    func session(_ session: WCSession,
                 activationDidCompleteWith activationState: WCSessionActivationState,
                 error: Error?) {
        let ctx = session.receivedApplicationContext
        if let a = ctx["address"] as? String {
            DispatchQueue.main.async { self.apply(a) }
        }
    }

    func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String: Any]) {
        if let a = applicationContext["address"] as? String {
            DispatchQueue.main.async { self.apply(a) }
        }
    }

    private func apply(_ a: String) {
        address = a
        UserDefaults.standard.set(a, forKey: "c3pool.address")
    }
}
