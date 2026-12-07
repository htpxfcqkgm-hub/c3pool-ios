import Foundation

// MARK: - 容错解码工具
// 该接口里同一字段可能是数字、字符串，甚至 false（无数据时），所以统一走宽松解析。

extension KeyedDecodingContainer {

    func dbl(_ k: K) -> Double {
        if let v = try? decode(Double.self, forKey: k) { return v }
        if let v = try? decode(Int.self, forKey: k) { return Double(v) }
        if let v = try? decode(String.self, forKey: k), let d = Double(v) { return d }
        return 0
    }

    func optDbl(_ k: K) -> Double? {
        if let v = try? decode(Double.self, forKey: k) { return v }
        if let v = try? decode(Int.self, forKey: k) { return Double(v) }
        if let v = try? decode(String.self, forKey: k) { return Double(v) }
        return nil
    }

    func intVal(_ k: K) -> Int { Int(dbl(k)) }

    func optInt(_ k: K) -> Int? { optDbl(k).map { Int($0) } }

    func boolVal(_ k: K) -> Bool {
        if let v = try? decode(Bool.self, forKey: k) { return v }
        if let v = try? decode(Int.self, forKey: k) { return v != 0 }
        if let v = try? decode(String.self, forKey: k) {
            return v == "1" || v.lowercased() == "true"
        }
        return false
    }

    func optStr(_ k: K) -> String? {
        if let v = try? decode(String.self, forKey: k) { return v }
        if let v = try? decode(Int.self, forKey: k) { return String(v) }
        if let v = try? decode(Double.self, forKey: k) { return String(v) }
        return nil
    }
}

// MARK: - 矿池统计

struct PoolStatistics: Decodable {
    let hashRate: Double
    let miners: Int
    let totalHashes: Double
    let lastBlockFoundTime: Double?
    let lastBlockFound: Int?
    let totalBlocksFound: Int?
    let totalMinersPaid: Int?
    let totalPayments: Int?
    let roundHashes: Double?
    let totalAltBlocksFound: Int?
    let altBlocksFound: [String: Int]?
    let activePort: Int?
    let activePorts: [Int]?
    let coinProfit: [String: Double]?

    enum CodingKeys: String, CodingKey {
        case hashRate, miners, totalHashes, lastBlockFoundTime, lastBlockFound,
             totalBlocksFound, totalMinersPaid, totalPayments, roundHashes,
             totalAltBlocksFound, altBlocksFound, activePort, activePorts, coinProfit
    }

    init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        hashRate = c.dbl(.hashRate)
        miners = c.intVal(.miners)
        totalHashes = c.dbl(.totalHashes)
        lastBlockFoundTime = c.optDbl(.lastBlockFoundTime)
        lastBlockFound = c.optInt(.lastBlockFound)
        totalBlocksFound = c.optInt(.totalBlocksFound)
        totalMinersPaid = c.optInt(.totalMinersPaid)
        totalPayments = c.optInt(.totalPayments)
        roundHashes = c.optDbl(.roundHashes)
        totalAltBlocksFound = c.optInt(.totalAltBlocksFound)
        altBlocksFound = try? c.decode([String: Int].self, forKey: .altBlocksFound)
        activePort = c.optInt(.activePort)
        activePorts = try? c.decode([Int].self, forKey: .activePorts)
        coinProfit = try? c.decode([String: Double].self, forKey: .coinProfit)
    }
}

struct PoolSnapshot: Decodable {
    let statistics: PoolStatistics
    let lastPayment: Double?

    enum CodingKeys: String, CodingKey {
        case statistics = "pool_statistics", lastPayment = "last_payment"
    }

    init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        statistics = try c.decode(PoolStatistics.self, forKey: .statistics)
        lastPayment = c.optDbl(.lastPayment)
    }
}

// MARK: - 区块

struct BlockItem: Decodable, Identifiable {
    let ts: Double
    let hash: String
    let difficulty: Double
    let shares: Double
    let height: Int
    let valid: Bool
    let unlocked: Bool
    let poolType: String?
    let value: Double
    let payValue: Double?
    let payStage: String?
    let port: Int?

    var id: String { hash + "\(height)" }

    enum CodingKeys: String, CodingKey {
        case ts, hash, height, valid, unlocked, value, port
        case difficulty = "diff"
        case shares, poolType = "pool_type"
        case payValue = "pay_value"
        case payStage = "pay_stage"
    }

    init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        ts = c.dbl(.ts)
        hash = c.optStr(.hash) ?? ""
        difficulty = c.dbl(.difficulty)
        shares = c.dbl(.shares)
        height = c.intVal(.height)
        valid = c.boolVal(.valid)
        unlocked = c.boolVal(.unlocked)
        poolType = c.optStr(.poolType)
        value = c.dbl(.value)
        payValue = c.optDbl(.payValue)
        payStage = c.optStr(.payStage)
        port = c.optInt(.port)
    }
}

// MARK: - 支付

struct PaymentItem: Decodable, Identifiable {
    let id: Int
    let hash: String
    let mixins: Int
    let payees: Int
    let fee: Double
    let value: Double
    let network: String?
    let chain: String?
    let usdtAmount: Double?
    let ts: Double
    let poolType: String?

    enum CodingKeys: String, CodingKey {
        case id, hash, mixins, payees, fee, value, network, chain, usdtAmount, ts
        case poolType = "pool_type"
    }

    init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        id = c.intVal(.id)
        hash = c.optStr(.hash) ?? ""
        mixins = c.intVal(.mixins)
        payees = c.intVal(.payees)
        fee = c.dbl(.fee)
        value = c.dbl(.value)
        network = c.optStr(.network)
        chain = c.optStr(.chain)
        usdtAmount = c.optDbl(.usdtAmount)
        ts = c.dbl(.ts)
        poolType = c.optStr(.poolType)
    }
}

struct BlockPayment: Decodable, Identifiable {
    let id: Int
    let ts: Double
    let tsFound: Double?
    let port: Int
    let hash: String
    let valuePercent: Double
    let value: Double

    enum CodingKeys: String, CodingKey {
        case id, ts, port, hash, value
        case tsFound = "ts_found"
        case valuePercent = "value_percent"
    }

    init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        id = c.intVal(.id)
        ts = c.dbl(.ts)
        tsFound = c.optDbl(.tsFound)
        port = c.intVal(.port)
        hash = c.optStr(.hash) ?? ""
        valuePercent = c.dbl(.valuePercent)
        value = c.dbl(.value)
    }
}

// MARK: - 算力曲线

struct HashratePoint: Decodable, Identifiable {
    let ts: Double
    let hs: Double
    let hs2: Double

    var id: Double { ts }

    enum CodingKeys: String, CodingKey { case ts, hs, hs2 }

    init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        ts = c.dbl(.ts)
        hs = c.dbl(.hs)
        hs2 = c.dbl(.hs2)
    }
}

// MARK: - 网络（各币种最新块）

struct NetworkCoin: Identifiable {
    let port: Int
    let difficulty: Double
    let height: Int
    let blockHash: String
    let reward: Double
    let updatedAt: Double?

    var id: Int { port }

    /// 有币种前缀时取出来（如 "nexa:abc..." → "nexa"）
    var hashPrefix: String? {
        guard let idx = blockHash.firstIndex(of: ":") else { return nil }
        let p = String(blockHash[blockHash.startIndex..<idx])
        return p.isEmpty ? nil : p.uppercased()
    }
}

struct NetworkSnapshot: Decodable {
    var coins: [NetworkCoin] = []
    var mainHeight: Int?

    init(from d: Decoder) throws {
        let single = try d.singleValueContainer()
        let raw = try single.decode([String: JSONValue].self)
        var out: [NetworkCoin] = []
        for (key, value) in raw {
            guard let port = Int(key), case .object(let dict) = value else { continue }
            let coin = NetworkCoin(
                port: port,
                difficulty: dict["difficulty"]?.numberValue ?? 0,
                height: dict["height"]?.intValue ?? 0,
                blockHash: dict["hash"]?.stringValue ?? "",
                reward: dict["value"]?.numberValue ?? 0,
                updatedAt: dict["ts"]?.numberValue
            )
            out.append(coin)
        }
        coins = out.sorted { $0.port < $1.port }
        mainHeight = raw["main_height"]?.intValue ?? raw["height"]?.intValue
    }
}

// MARK: - 矿机

struct MinerStats: Decodable {
    let hash: Double
    let hash2: Double
    let identifier: String
    let lastHash: Double
    let lastShareAlgo: String?
    let totalHashes: Double
    let validShares: Double
    let invalidShares: Double
    let amtPaid: Double
    let amtDue: Double
    let txnCount: Int

    enum CodingKeys: String, CodingKey {
        case hash, hash2, identifier, lastHash, lastShareAlgo, totalHashes,
             validShares, invalidShares, amtPaid, amtDue, txnCount
    }

    init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        hash = c.dbl(.hash)
        hash2 = c.dbl(.hash2)
        identifier = c.optStr(.identifier) ?? ""
        lastHash = c.dbl(.lastHash)
        lastShareAlgo = c.optStr(.lastShareAlgo)
        totalHashes = c.dbl(.totalHashes)
        validShares = c.dbl(.validShares)
        invalidShares = c.dbl(.invalidShares)
        amtPaid = c.dbl(.amtPaid)
        amtDue = c.dbl(.amtDue)
        txnCount = c.intVal(.txnCount)
    }
}

/// 矿机列表结构不稳定（不同矿工字段有差异），整体以 JSONValue 承载
struct WorkersSnapshot: Decodable {
    let active: [String: JSONValue]
    let inactive: [String: JSONValue]

    enum CodingKeys: String, CodingKey {
        case active = "activeWorkers", inactive = "inactiveWorkers"
    }

    init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        active = (try? c.decode([String: JSONValue].self, forKey: .active)) ?? [:]
        inactive = (try? c.decode([String: JSONValue].self, forKey: .inactive)) ?? [:]
    }

    var isEmpty: Bool { active.isEmpty && inactive.isEmpty }
    var count: Int { active.count + inactive.count }
}

// MARK: - 收益

struct DailyEarning: Decodable, Identifiable {
    let day: String
    let value: Double

    var id: String { day }

    enum CodingKeys: String, CodingKey { case day, value }

    init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        day = c.optStr(.day) ?? ""
        value = c.dbl(.value)
    }
}

// MARK: - 用户设置

struct UserProfile: Decodable {
    let payoutThreshold: Double
    let usdtPayoutThreshold: Double
    let usdtChain: String?
    let emailEnabled: Bool
    let telegramEnabled: Bool

    enum CodingKeys: String, CodingKey {
        case payoutThreshold = "payout_threshold"
        case usdtPayoutThreshold = "usdt_payout_threshold"
        case usdtChain = "usdt_chain"
        case emailEnabled = "email_enabled"
        case telegramEnabled = "telegram_enabled"
    }

    init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        payoutThreshold = c.dbl(.payoutThreshold)
        usdtPayoutThreshold = c.dbl(.usdtPayoutThreshold)
        usdtChain = c.optStr(.usdtChain)
        emailEnabled = c.boolVal(.emailEnabled)
        telegramEnabled = c.boolVal(.telegramEnabled)
    }
}

// MARK: - USDT

struct USDTChains: Decodable {
    let success: Bool
    let enabled: [String]
    let multichainEnabled: Bool
    let minPayout: [String: Double]

    enum CodingKeys: String, CodingKey { case success, data }
    enum DataKeys: String, CodingKey { case enabled, multichainEnabled, minPayout }

    init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        success = c.boolVal(.success)
        let data = try? c.nestedContainer(keyedBy: DataKeys.self, forKey: .data)
        enabled = (try? data?.decode([String].self, forKey: .enabled)) ?? []
        multichainEnabled = data?.boolVal(.multichainEnabled) ?? false
        minPayout = (try? data?.decode([String: Double].self, forKey: .minPayout)) ?? [:]
    }
}

// MARK: - 价格

struct PriceSeries: Decodable {
    let prices: [[Double]]

    enum CodingKeys: String, CodingKey { case prices }

    init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        prices = (try? c.decode([[Double]].self, forKey: .prices)) ?? []
    }

    var points: [(ts: Double, usd: Double)] {
        prices.compactMap { row in
            guard row.count >= 2 else { return nil }
            return (row[0], row[1])
        }
    }

    var latest: Double? { points.last?.usd }

    /// 与 24 小时前相比的涨跌幅
    var change24h: Double? {
        let p = points
        guard p.count >= 2, let last = p.last?.usd, last > 0 else { return nil }
        let target = (p.last?.ts ?? 0) - 86_400_000
        let base = p.first { $0.ts >= target }?.usd ?? p.first?.usd ?? last
        guard base > 0 else { return nil }
        return (last - base) / base * 100
    }

    var values: [Double] { points.map { $0.usd } }
}

// MARK: - 多语言文本

struct LocText: Decodable {
    let map: [String: String]
    let plain: String?

    init(empty: Void) {
        map = [:]
        plain = nil
    }

    init(from d: Decoder) throws {
        if let m = try? d.singleValueContainer().decode([String: String].self) {
            map = m
            plain = nil
        } else if let s = try? d.singleValueContainer().decode(String.self) {
            map = [:]
            plain = s
        } else {
            map = [:]
            plain = nil
        }
    }

    /// 简体中文优先，其次繁体、英文
    var zh: String {
        if let s = map["zh-CN"] ?? map["zh-HK"] ?? map["en"] { return s }
        return plain ?? map.values.first ?? ""
    }

    func lang(_ key: String) -> String? { map[key] }
}

// MARK: - 公告 / 帮助 / 渠道 / 版本

struct Announcement: Decodable, Identifiable {
    let id: String
    let titleEN: String?
    let titleCN: String?
    let titleHK: String?
    let contentEN: String?
    let contentCN: String?
    let contentHK: String?
    let category: String?
    let createdAt: String?

    enum CodingKeys: String, CodingKey {
        case id, category
        case titleEN = "title_en", titleCN = "title_zhCN", titleHK = "title_zhHK"
        case contentEN = "content_en", contentCN = "content_zhCN", contentHK = "content_zhHK"
        case createdAt = "created_at"
    }

    var title: String { titleCN ?? titleHK ?? titleEN ?? "公告" }
    var html: String { contentCN ?? contentHK ?? contentEN ?? "" }
}

struct HelpItem: Decodable, Identifiable {
    let slug: String
    let category: String?
    let sortOrder: Int
    let title: LocText
    let summary: LocText?

    var id: String { slug }

    enum CodingKeys: String, CodingKey { case slug, category, sortOrder, title, summary }

    init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        slug = c.optStr(.slug) ?? ""
        category = c.optStr(.category)
        sortOrder = c.intVal(.sortOrder)
        title = (try? c.decode(LocText.self, forKey: .title)) ?? LocText(empty: ())
        summary = try? c.decode(LocText.self, forKey: .summary)
    }

    var categoryName: String {
        switch category ?? "" {
        case "start": return "快速开始"
        case "earnings": return "收益与打款"
        case "account": return "账号与提醒"
        case "security": return "安全"
        case "troubleshoot": return "故障排查"
        default: return "其他"
        }
    }
}

struct HelpDetail: Decodable {
    let slug: String
    let title: LocText
    let body: LocText

    enum CodingKeys: String, CodingKey { case slug, title, body }

    init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        slug = c.optStr(.slug) ?? ""
        title = (try? c.decode(LocText.self, forKey: .title)) ?? LocText(empty: ())
        body = (try? c.decode(LocText.self, forKey: .body)) ?? LocText(empty: ())
    }
}

struct ChannelItem: Decodable, Identifiable {
    let type: String
    let value: String
    let label: String
    let url: String
    let section: String

    var id: String { url + label }

    enum CodingKeys: String, CodingKey { case type, value, label, url, section }

    init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        type = c.optStr(.type) ?? ""
        value = c.optStr(.value) ?? ""
        label = c.optStr(.label) ?? ""
        url = c.optStr(.url) ?? ""
        section = c.optStr(.section) ?? ""
    }

    var sectionName: String {
        switch section {
        case "site": return "官网"
        case "social": return "社交"
        case "dev": return "开发"
        case "support": return "支持"
        default: return "其他"
        }
    }

    var iconName: String {
        switch type {
        case "github": return "chevron.left.forwardslash.chevron.right"
        case "telegram": return "paperplane.fill"
        case "twitter", "x": return "bird.fill"
        case "discord": return "bubble.left.and.bubble.right.fill"
        case "email": return "envelope.fill"
        case "domain": return "globe"
        default: return "link"
        }
    }
}

struct AppRelease: Decodable {
    let version: String
    let platform: String
    let downloadUrl: String?
    let notesCN: String?
    let notesEN: String?

    enum CodingKeys: String, CodingKey {
        case version, platform
        case downloadUrl = "download_url"
        case notesCN = "notes_zhCN", notesEN = "notes_en"
    }

    var notes: String { notesCN ?? notesEN ?? "" }
}

// MARK: - 币种概览（/pool/stats2）

struct CoinStatEntry: Decodable, Identifiable {
    let name: String
    let icon: String?
    let netHash: String
    let poolHash: Double
    let minerCount: Int
    let blockFound: Int
    let award: String
    let profit: String
    let usdPrice: Double

    var id: String { name }

    enum CodingKeys: String, CodingKey {
        case name, icon, netHash, poolHash, minerCount, blockFound, award, profit
        case usdPrice = "doller"
    }

    init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        name = c.optStr(.name) ?? "?"
        icon = c.optStr(.icon)
        netHash = c.optStr(.netHash) ?? "—"
        poolHash = c.dbl(.poolHash)
        minerCount = c.intVal(.minerCount)
        blockFound = c.intVal(.blockFound)
        award = c.optStr(.award) ?? "—"
        profit = c.optStr(.profit) ?? "—"
        usdPrice = c.dbl(.usdPrice)
    }

    var knownCoin: CoinInfo? { CoinCatalog.bySymbol(name) }
}

// MARK: - 端口（/pool/ports）

struct PortHost: Decodable {
    let hostname: String
    enum CodingKeys: String, CodingKey { case hostname }
    init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        hostname = c.optStr(.hostname) ?? "mine.c3pool.com"
    }
}

struct PortEntry: Decodable, Identifiable {
    let port: Int
    let hostname: String
    let poolType: String?
    let difficulty: Double
    let miners: Int
    let description: String?
    let tls: Bool

    var id: String { "\(hostname):\(port)" }

    enum CodingKeys: String, CodingKey {
        case port, host, difficulty, miners, description, tls
        case poolType = "pool_type"
    }

    init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        port = c.intVal(.port)
        hostname = (try? c.decode(PortHost.self, forKey: .host))?.hostname ?? "mine.c3pool.com"
        poolType = c.optStr(.poolType)
        difficulty = c.dbl(.difficulty)
        miners = c.intVal(.miners)
        description = c.optStr(.description)
        tls = c.boolVal(.tls)
    }

    var coin: CoinInfo? { CoinCatalog.byPort(port) }
}

struct PortsSnapshot: Decodable {
    let global: [PortEntry]
    let pplns: [PortEntry]

    enum CodingKeys: String, CodingKey { case global, pplns }

    init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        global = (try? c.decode([PortEntry].self, forKey: .global)) ?? []
        pplns = (try? c.decode([PortEntry].self, forKey: .pplns)) ?? []
    }

    var all: [PortEntry] {
        var seen: Set<String> = []
        var out: [PortEntry] = []
        for e in global + pplns where !seen.contains(e.id) {
            seen.insert(e.id)
            out.append(e)
        }
        return out
    }
}

// MARK: - USDT 汇率

struct USDTExchangeRate: Decodable {
    let rate: Double
    let currency: String
    let withdrawalFee: Double
    let usdtMinPayout: Double

    enum CodingKeys: String, CodingKey {
        case rate = "exchange_rate"
        case currency
        case withdrawalFee
        case usdtMinPayout
    }

    init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        rate = c.dbl(.rate)
        currency = c.optStr(.currency) ?? "USD"
        withdrawalFee = c.dbl(.withdrawalFee)
        usdtMinPayout = c.dbl(.usdtMinPayout)
    }
}
