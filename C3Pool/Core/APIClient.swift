import Foundation

// MARK: - 错误

enum APIError: LocalizedError {
    case badURL
    case http(Int, String?)
    case transport(String)
    case decoding(String)

    var errorDescription: String? {
        switch self {
        case .badURL:
            return "接口地址无效"
        case .http(let code, let body):
            if let body = body, !body.isEmpty {
                return "服务器返回 \(code)：\(body)"
            }
            return "服务器返回 HTTP \(code)"
        case .transport(let msg):
            return "网络连接失败：\(msg)"
        case .decoding(let msg):
            return "数据解析失败：\(msg)"
        }
    }
}

// MARK: - 接口清单（与 c3pool 官方 Web / Android 端一致）

enum APIEndpoints {
    // 矿池公共数据
    static let poolStats = "/pool/stats"
    static let poolStatsPPLNS = "/pool/stats/pplns"
    static let coinStats = "/pool/stats2"
    static let blocks = "/pool/blocks"
    static let payments = "/pool/payments"
    static let poolHashrate = "/pool/chart/hashrate"
    static let network = "/network/stats"
    static let ports = "/pool/ports"
    static let usdtChains = "/pool/usdt/chains"
    static let usdtRate = "/pool/usdt/exchange_rate"

    // 内容（挂在 /leaf 前缀下）
    static let announcements = "/public/announcements"
    static let help = "/public/help"
    static let channels = "/public/official-channels"
    static let release = "/public/app-release"
    static let xmrPrice = "/public/xmr-price"
    static let privacy = "/public/legal/privacy"
    static let terms = "/public/legal/terms"

    // 单个矿工（用地址即可，无需登录）
    static func minerStats(_ address: String) -> String { "/miner/\(esc(address))/stats" }
    static func minerWorkers(_ address: String) -> String { "/miner/\(esc(address))/stats/allWorkers" }
    static func minerPayments(_ address: String) -> String { "/miner/\(esc(address))/payments" }
    static func minerPaymentsCount(_ address: String) -> String { "/miner/\(esc(address))/payments_count" }
    static func minerBlockPayments(_ address: String) -> String { "/miner/\(esc(address))/block_payments" }
    static func minerDailyEarnings(_ address: String) -> String { "/miner/\(esc(address))/daily_earnings" }
    static func minerHashrate(_ address: String) -> String { "/miner/\(esc(address))/chart/hashrate" }
    static func minerHashrateAll(_ address: String) -> String { "/miner/\(esc(address))/chart/hashrate/allWorkers" }
    static func coinAltBlocks(_ port: Int) -> String { "/pool/coin_altblocks/\(port)" }
    static func user(_ address: String) -> String { "/user/\(esc(address))" }
    static func helpDetail(_ slug: String) -> String { "/public/help/\(esc(slug))" }

    static func esc(_ s: String) -> String {
        s.addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? s
    }
}

// MARK: - 客户端

struct APIClient {
    static let shared = APIClient()

    static let host = "https://api.blockschina.net"
    static let contentHost = "https://api.blockschina.net/leaf"

    private let session: URLSession = {
        let cfg = URLSessionConfiguration.default
        cfg.timeoutIntervalForRequest = 20
        cfg.timeoutIntervalForResource = 30
        cfg.requestCachePolicy = .reloadIgnoringLocalCacheData
        cfg.httpAdditionalHeaders = ["Accept": "application/json"]
        return URLSession(configuration: cfg)
    }()

    // MARK: 基础请求

    func rawData(_ path: String, host: String = APIClient.host, query: [URLQueryItem] = []) async throws -> Data {
        guard var comps = URLComponents(string: host + path) else { throw APIError.badURL }
        if !query.isEmpty { comps.queryItems = query }
        guard let url = comps.url else { throw APIError.badURL }

        var req = URLRequest(url: url)
        req.httpMethod = "GET"
        req.setValue("application/json", forHTTPHeaderField: "Accept")
        req.setValue("C3Pool-iOS/1.0 (iOS)", forHTTPHeaderField: "User-Agent")

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: req)
        } catch {
            throw APIError.transport((error as NSError).localizedDescription)
        }

        if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
            throw APIError.http(http.statusCode, Self.errorText(from: data))
        }
        return data
    }

    func get<T: Decodable>(_ path: String, host: String = APIClient.host) async throws -> T {
        let data = try await rawData(path, host: host)
        do {
            return try JSONDecoder().decode(T.self, from: data)
        } catch {
            throw APIError.decoding(Self.shortError(error))
        }
    }

    static func errorText(from data: Data) -> String? {
        guard let any = try? JSONSerialization.jsonObject(with: data),
              let obj = any as? [String: Any] else { return nil }
        return (obj["error"] as? String) ?? (obj["message"] as? String)
    }

    static func shortError(_ error: Error) -> String {
        if case let DecodingError.keyNotFound(key, _) = error {
            return "缺少字段 \(key.stringValue)"
        }
        if case let DecodingError.typeMismatch(type, ctx) = error {
            return "字段类型不符 \(ctx.codingPath.map { $0.stringValue }.joined(separator: "."))（期望 \(type)）"
        }
        if case let DecodingError.valueNotFound(type, ctx) = error {
            return "字段为空 \(ctx.codingPath.map { $0.stringValue }.joined(separator: "."))（期望 \(type)）"
        }
        if case let DecodingError.dataCorrupted(ctx) = error {
            return "数据格式错误：\(ctx.debugDescription)"
        }
        return error.localizedDescription
    }
}

// MARK: - 业务接口

extension APIClient {

    static func poolStatistics() async throws -> PoolStatistics {
        struct Wrapper: Decodable {
            let statistics: PoolStatistics
            enum CodingKeys: String, CodingKey { case statistics = "pool_statistics" }
            init(from d: Decoder) throws {
                let c = try d.container(keyedBy: CodingKeys.self)
                statistics = try c.decode(PoolStatistics.self, forKey: .statistics)
            }
        }
        let w: Wrapper = try await shared.get(APIEndpoints.poolStats)
        return w.statistics
    }

    static func poolHashrate() async -> [HashratePoint] {
        do {
            let v: [HashratePoint] = try await shared.get(APIEndpoints.poolHashrate)
            return v
        } catch { return [] }
    }

    static func recentBlocks() async -> [BlockItem] {
        do {
            let v: [BlockItem] = try await shared.get(APIEndpoints.blocks)
            return v
        } catch { return [] }
    }

    static func altBlocks(port: Int) async -> [BlockItem] {
        do {
            let v: [BlockItem] = try await shared.get(APIEndpoints.coinAltBlocks(port))
            return v
        } catch { return [] }
    }

    static func recentPayments() async -> [PaymentItem] {
        do {
            let v: [PaymentItem] = try await shared.get(APIEndpoints.payments)
            return v
        } catch { return [] }
    }

    static func coinStats() async -> [CoinStatEntry] {
        struct Wrapper: Decodable {
            let data: [CoinStatEntry]
            enum CodingKeys: String, CodingKey { case data }
            init(from d: Decoder) throws {
                let c = try d.container(keyedBy: CodingKeys.self)
                data = (try? c.decode([CoinStatEntry].self, forKey: .data)) ?? []
            }
        }
        let w: Wrapper? = try? await shared.get(APIEndpoints.coinStats)
        return w?.data ?? []
    }

    static func network() async -> NetworkSnapshot? {
        try? await shared.get(APIEndpoints.network)
    }

    static func ports() async -> PortsSnapshot? {
        try? await shared.get(APIEndpoints.ports)
    }

    static func usdtChains() async -> USDTChains? {
        try? await shared.get(APIEndpoints.usdtChains)
    }

    static func usdtRate() async -> USDTExchangeRate? {
        struct Wrapper: Decodable {
            let data: USDTExchangeRate?
            enum CodingKeys: String, CodingKey { case data }
            init(from d: Decoder) throws {
                let c = try d.container(keyedBy: CodingKeys.self)
                data = try? c.decode(USDTExchangeRate.self, forKey: .data)
            }
        }
        let w: Wrapper? = try? await shared.get(APIEndpoints.usdtRate)
        return w?.data
    }

    // MARK: 矿工

    static func minerStats(_ address: String) async throws -> MinerStats {
        try await shared.get(APIEndpoints.minerStats(address))
    }

    static func workers(_ address: String) async throws -> WorkersSnapshot {
        try await shared.get(APIEndpoints.minerWorkers(address))
    }

    static func minerPayments(_ address: String) async throws -> [PaymentItem] {
        try await shared.get(APIEndpoints.minerPayments(address))
    }

    static func minerPaymentsCount(_ address: String) async -> Int {
        struct CountWrapper: Decodable {
            let count: Int
            enum Keys: String, CodingKey { case count }
            init(from d: Decoder) throws {
                let c = try d.container(keyedBy: Keys.self)
                count = c.intVal(.count)
            }
        }
        do {
            let w: CountWrapper = try await shared.get(APIEndpoints.minerPaymentsCount(address))
            return w.count
        } catch { return 0 }
    }

    static func blockPayments(_ address: String) async -> [BlockPayment] {
        do {
            let v: [BlockPayment] = try await shared.get(APIEndpoints.minerBlockPayments(address))
            return v
        } catch { return [] }
    }

    static func dailyEarnings(_ address: String) async -> [DailyEarning] {
        do {
            let v: [DailyEarning] = try await shared.get(APIEndpoints.minerDailyEarnings(address))
            return v
        } catch { return [] }
    }

    static func minerHashrate(_ address: String) async -> [HashratePoint] {
        do {
            let v: [HashratePoint] = try await shared.get(APIEndpoints.minerHashrate(address))
            return v
        } catch { return [] }
    }

    static func user(_ address: String) async -> UserProfile? {
        try? await shared.get(APIEndpoints.user(address))
    }

    // MARK: 内容

    static func announcements() async -> [Announcement] {
        do {
            let v: [Announcement] = try await shared.get(APIEndpoints.announcements, host: contentHost)
            return v
        } catch { return [] }
    }

    static func helpItems() async -> [HelpItem] {
        do {
            let v: [HelpItem] = try await shared.get(APIEndpoints.help, host: contentHost)
            return v
        } catch { return [] }
    }

    static func helpDetail(_ slug: String) async throws -> HelpDetail {
        try await shared.get(APIEndpoints.helpDetail(slug), host: contentHost)
    }

    static func channels() async -> [ChannelItem] {
        do {
            let v: [ChannelItem] = try await shared.get(APIEndpoints.channels, host: contentHost)
            return v
        } catch { return [] }
    }

    static func release() async -> AppRelease? {
        try? await shared.get(APIEndpoints.release, host: contentHost)
    }

    static func xmrPrices() async -> PriceSeries? {
        try? await shared.get(APIEndpoints.xmrPrice, host: contentHost)
    }
}
