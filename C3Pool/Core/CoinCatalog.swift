import Foundation

// MARK: - 币种表（来自 c3pool 官方 Web 端的币种配置，端口 → 币种）

struct CoinInfo: Identifiable, Hashable {
    let symbol: String
    let name: String
    let port: Int
    /// 1 币 = divisor 个最小单位（XMR 为 1e12）
    let divisor: Double
    /// 目标出块秒数
    let blockTime: Double

    var id: Int { port }
}

enum CoinCatalog {
    /// 首页默认币种（矿池主币）
    static let primaryPort = 18081
    static let primarySymbol = "XMR"

    static let all: [CoinInfo] = [
        CoinInfo(symbol: "XMR", name: "Monero", port: 18081, divisor: 1_000_000_000_000, blockTime: 120),
        CoinInfo(symbol: "ZEPH", name: "Zephyr", port: 17767, divisor: 1_000_000_000_000, blockTime: 120),
        CoinInfo(symbol: "SAL", name: "Salvium", port: 19081, divisor: 100_000_000, blockTime: 120),
        CoinInfo(symbol: "XTM", name: "Tari", port: 18144, divisor: 1_000_000, blockTime: 120),
        CoinInfo(symbol: "XTM-T", name: "Tari", port: 18146, divisor: 1_000_000, blockTime: 120),
        CoinInfo(symbol: "XTM-C", name: "Tari", port: 18148, divisor: 1_000_000, blockTime: 120),
        CoinInfo(symbol: "ARQ", name: "ArQmA", port: 19994, divisor: 1_000_000_000, blockTime: 120),
        CoinInfo(symbol: "CCX", name: "Conceal", port: 16000, divisor: 1_000_000, blockTime: 120),
        CoinInfo(symbol: "LTHN", name: "Lethean", port: 48782, divisor: 100_000_000, blockTime: 120),
        CoinInfo(symbol: "MSR", name: "Masari", port: 38081, divisor: 1_000_000_000_000, blockTime: 60),
        CoinInfo(symbol: "RTM", name: "Raptoreum", port: 9998, divisor: 100_000_000, blockTime: 120),
        CoinInfo(symbol: "TUBE", name: "BitTube", port: 25182, divisor: 1_000_000_000, blockTime: 120),
        CoinInfo(symbol: "XHV", name: "Haven", port: 17750, divisor: 1_000_000_000_000, blockTime: 120),
        CoinInfo(symbol: "XLA", name: "Scala", port: 11812, divisor: 100, blockTime: 120),
        CoinInfo(symbol: "XWP", name: "Swap", port: 19950, divisor: 1_000_000_000_000, blockTime: 15),
        CoinInfo(symbol: "KCN", name: "Kishu", port: 5110, divisor: 100_000_000, blockTime: 60),
        CoinInfo(symbol: "SUMO", name: "Sumokoin", port: 19734, divisor: 1_000_000_000, blockTime: 240),
        CoinInfo(symbol: "RYO", name: "Ryo Currency", port: 12211, divisor: 1_000_000_000, blockTime: 240),
        CoinInfo(symbol: "XMV", name: "MoneroV", port: 19281, divisor: 100_000_000_000, blockTime: 60),
        CoinInfo(symbol: "RVN", name: "Ravencoin", port: 8766, divisor: 100_000_000, blockTime: 60),
        CoinInfo(symbol: "XNA", name: "Neurai", port: 19001, divisor: 100_000_000, blockTime: 60),
        CoinInfo(symbol: "ETH", name: "Ethereum", port: 8545, divisor: 1_000_000_000_000_000_000, blockTime: 13),
        CoinInfo(symbol: "ETC", name: "Ethereum Classic", port: 8645, divisor: 1_000_000_000_000_000_000, blockTime: 13),
        CoinInfo(symbol: "BTRM", name: "Beratrum", port: 10225, divisor: 100_000_000, blockTime: 120),
        CoinInfo(symbol: "BLOC", name: "BLOC.money", port: 2086, divisor: 10_000, blockTime: 120),
        CoinInfo(symbol: "ERG", name: "Ergo", port: 9053, divisor: 1_000_000_000, blockTime: 100),
        CoinInfo(symbol: "DERO", name: "Dero", port: 20206, divisor: 100_000, blockTime: 27),
        CoinInfo(symbol: "TRTL", name: "TurtleCoin", port: 11898, divisor: 100, blockTime: 30),
        CoinInfo(symbol: "PRL", name: "Pearl", port: 44107, divisor: 100_000_000, blockTime: 194),
        CoinInfo(symbol: "QTC", name: "Quantus", port: 9944, divisor: 1_000_000_000_000, blockTime: 12)
    ]

    private static let byPortMap: [Int: CoinInfo] = {
        var m: [Int: CoinInfo] = [:]
        for c in all { m[c.port] = c }
        return m
    }()

    static func byPort(_ port: Int) -> CoinInfo? { byPortMap[port] }

    static func bySymbol(_ sym: String) -> CoinInfo? {
        all.first { $0.symbol.caseInsensitiveCompare(sym) == .orderedSame }
    }

    static var primary: CoinInfo {
        byPort(primaryPort) ?? all[0]
    }

    /// 端口对应的展示名，未知端口就显示端口号
    static func label(forPort port: Int) -> String {
        if let c = byPort(port) { return c.symbol }
        return "Port \(port)"
    }
}
