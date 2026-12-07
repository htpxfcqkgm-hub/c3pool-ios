import Foundation

// MARK: - 本地设置（钱包地址只需要存这一个）

@MainActor
final class AppSettings: ObservableObject {
    private enum Key {
        static let address = "c3pool.address"
        static let coinPort = "c3pool.coinPort"
    }

    private let defaults = UserDefaults.standard

    @Published var address: String {
        didSet { defaults.set(address, forKey: Key.address) }
    }

    @Published var coinPort: Int {
        didSet { defaults.set(coinPort, forKey: Key.coinPort) }
    }

    init() {
        address = defaults.string(forKey: Key.address) ?? ""
        let p = defaults.integer(forKey: Key.coinPort)
        coinPort = p == 0 ? CoinCatalog.primaryPort : p
    }

    var wallet: String {
        address.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var isConfigured: Bool { wallet.count >= 20 }

    var coin: CoinInfo {
        CoinCatalog.byPort(coinPort) ?? CoinCatalog.primary
    }

    func setAddress(_ text: String) {
        address = text.trimmingCharacters(in: .whitespacesAndNewlines)
        WatchSync.shared.push(address)
    }

    func signOut() {
        address = ""
        WatchSync.shared.push("")
    }
}
