import SwiftUI

// MARK: - 收益数据

@MainActor
final class EarningsModel: ObservableObject {
    @Published private(set) var daily: [DailyEarning] = []
    @Published private(set) var payments: [PaymentItem] = []
    @Published private(set) var blockPayments: [BlockPayment] = []
    @Published private(set) var paymentsCount: Int = 0
    @Published private(set) var user: UserProfile?
    @Published private(set) var miner: MinerStats?
    @Published private(set) var error: String?
    @Published private(set) var isLoading = false
    @Published private(set) var updatedAt: Date?

    func reload(address: String) async {
        if miner == nil { isLoading = true }
        defer { isLoading = false }

        async let dailyTask: [DailyEarning] = APIClient.dailyEarnings(address)
        async let paymentsTask: [PaymentItem] = APIClient.minerPaymentsThrowing(address)
        async let blockTask: [BlockPayment] = APIClient.blockPayments(address)
        async let countTask: Int = APIClient.minerPaymentsCount(address)
        async let userTask: UserProfile? = APIClient.user(address)
        async let minerTask: MinerStats = APIClient.minerStats(address)

        daily = await dailyTask
        do {
            payments = try await paymentsTask
            error = nil
        } catch let err {
            error = Self.message(err)
        }
        blockPayments = await blockTask
        paymentsCount = await countTask
        user = await userTask
        miner = try? await minerTask
        updatedAt = Date()
    }

    static func message(_ err: Error) -> String {
        if let le = err as? LocalizedError, let d = le.errorDescription { return d }
        return err.localizedDescription
    }
}

extension APIClient {
    static func minerPaymentsThrowing(_ address: String) async throws -> [PaymentItem] {
        try await shared.get(APIEndpoints.minerPayments(address))
    }
}

// MARK: - 收益页

struct EarningsView: View {
    @EnvironmentObject private var settings: AppSettings
    @StateObject private var model = EarningsModel()

    private var coin: CoinInfo { CoinCatalog.primary }

    private var divisor: Double { coin.divisor }

    private var usdtThresholdText: String? {
        let v = model.user?.usdtPayoutThreshold ?? 0
        guard v > 0 else { return nil }
        return "阈值 " + Fmt.coin(v, divisor: 1e6) + " USDT"
    }

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 14) {
                    if model.isLoading && model.miner == nil {
                        CardBox { LoadingBlock(text: "正在读取收益…") }
                    }

                    balanceCard
                    dailyCard
                    payoutCard
                    paymentsCard
                    blockCard

                    if let t = model.updatedAt {
                        Text("更新于 " + Fmt.timeHMS(t.timeIntervalSince1970))
                            .font(.system(size: 11))
                            .foregroundColor(Theme.text3)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 6)
                .padding(.bottom, 28)
            }
            .background(Theme.bg.ignoresSafeArea())
            .navigationTitle("收益")
            .navigationBarTitleDisplayMode(.inline)
            .refreshable { await model.reload(address: settings.wallet) }
            .task {
                if model.miner == nil { await model.reload(address: settings.wallet) }
            }
        }
        .navigationViewStyle(.stack)
    }

    // MARK: 余额

    private var balanceCard: some View {
        let due = model.miner?.amtDue ?? 0
        let threshold = model.user?.payoutThreshold ?? 0
        let progress = threshold > 0 ? min(due / threshold, 1) : 0

        return CardBox {
            VStack(alignment: .leading, spacing: 12) {
                CardTitle("待支付余额", systemImage: "banknote.fill", trailing: "XMR")

                HStack(alignment: .firstTextBaseline, spacing: 5) {
                    Text(Fmt.coin(due, divisor: divisor))
                        .font(.system(size: 30, weight: .bold, design: .rounded))
                        .foregroundColor(Theme.text)
                        .monospacedDigit()
                    Text("XMR")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(Theme.text3)
                    Spacer()
                }

                if threshold > 0 {
                    VStack(alignment: .leading, spacing: 6) {
                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                Capsule().fill(Theme.stroke)
                                Capsule()
                                    .fill(Theme.accent)
                                    .frame(width: max(3, geo.size.width * CGFloat(progress)))
                            }
                        }
                        .frame(height: 6)

                        HStack {
                            Text("起付 " + Fmt.coin(threshold, divisor: divisor) + " XMR")
                            Spacer()
                            Text(Fmt.pct(progress * 100, digits: 1))
                        }
                        .font(.system(size: 11))
                        .foregroundColor(Theme.text3)
                    }
                }

                DividerLine()

                HStack(spacing: 10) {
                    StatTile(title: "已支付", value: Fmt.coin(model.miner?.amtPaid ?? 0, divisor: divisor), unit: "XMR")
                    StatTile(title: "打款次数", value: "\(model.paymentsCount)", unit: "次")
                    StatTile(title: "USDT 链",
                             value: (model.user?.usdtChain?.uppercased()) ?? "未设置",
                             sub: usdtThresholdText)
                }
            }
        }
    }

    // MARK: 每日收益

    private var dailyCard: some View {
        let recent = Array(model.daily.suffix(14))
        let values = recent.map { $0.value / divisor }
        let total = values.reduce(0, +)

        return CardBox {
            VStack(alignment: .leading, spacing: 10) {
                CardTitle("近 14 天收益", systemImage: "chart.bar.fill",
                          trailing: Fmt.trim(String(format: "%.6f", total)) + " XMR")

                if values.count < 2 || values.allSatisfy({ $0 <= 0 }) {
                    EmptyBlock(icon: "chart.bar", title: "这 14 天还没有收益",
                               message: "开始挖矿后，每天结算的收益会显示在这里。")
                } else {
                    ColumnChart(values: values, color: Theme.accent)
                        .frame(height: 92)
                    AxisLabels(leading: Fmt.day(recent.first?.day ?? ""),
                               trailing: Fmt.day(recent.last?.day ?? ""))
                }
            }
        }
    }

    // MARK: 打款设置

    private var payoutCard: some View {
        CardBox {
            VStack(alignment: .leading, spacing: 6) {
                CardTitle("打款与通知", systemImage: "slider.horizontal.3")
                KeyValueRow(key: "XMR 起付阈值",
                            value: Fmt.coin(model.user?.payoutThreshold ?? 0, divisor: divisor) + " XMR")
                DividerLine()
                KeyValueRow(key: "USDT 起付阈值",
                            value: (model.user?.usdtPayoutThreshold ?? 0) > 0
                                ? Fmt.coin(model.user?.usdtPayoutThreshold ?? 0, divisor: 1e6) + " USDT"
                                : "未开启")
                DividerLine()
                KeyValueRow(key: "邮件提醒", value: (model.user?.emailEnabled ?? false) ? "已开启" : "未开启",
                            valueColor: (model.user?.emailEnabled ?? false) ? Theme.accent : Theme.text3)
                DividerLine()
                KeyValueRow(key: "Telegram 提醒", value: (model.user?.telegramEnabled ?? false) ? "已开启" : "未开启",
                            valueColor: (model.user?.telegramEnabled ?? false) ? Theme.accent : Theme.text3)
                Text("修改阈值与通知方式请到 c3pool.com 个人后台操作。")
                    .font(.system(size: 11))
                    .foregroundColor(Theme.text3)
                    .padding(.top, 4)
            }
        }
    }

    // MARK: 支付记录

    private var paymentsCard: some View {
        CardBox {
            VStack(alignment: .leading, spacing: 8) {
                CardTitle("支付记录", systemImage: "arrow.up.right.circle.fill",
                          trailing: model.payments.isEmpty ? nil : "\(model.payments.count) 条")

                if model.payments.isEmpty {
                    EmptyBlock(icon: "tray", title: "还没有支付记录")
                } else {
                    ForEach(Array(model.payments.prefix(8).indices), id: \.self) { i in
                        paymentRow(model.payments[i])
                        if i < min(model.payments.count, 8) - 1 { DividerLine() }
                    }
                }
            }
        }
    }

    private func paymentRow(_ p: PaymentItem) -> some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 3) {
                Text(p.usdtAmount != nil ? "USDT" : (p.network ?? coin.symbol))
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(Theme.text)
                Text(Fmt.time(p.ts))
                    .font(.system(size: 11))
                    .foregroundColor(Theme.text3)
            }
            Spacer()
            Text(p.usdtAmount != nil
                 ? Fmt.trim(String(format: "%.2f", p.usdtAmount ?? 0)) + " USDT"
                 : Fmt.coin(p.value, divisor: divisor) + " " + (p.network ?? coin.symbol))
                .font(.system(size: 13, weight: .medium, design: .rounded))
                .foregroundColor(Theme.text)
                .monospacedDigit()
        }
        .padding(.vertical, 3)
    }

    // MARK: 出块贡献

    private var blockCard: some View {
        CardBox {
            VStack(alignment: .leading, spacing: 8) {
                CardTitle("我的出块", systemImage: "cube.fill",
                          trailing: model.blockPayments.isEmpty ? nil : "\(model.blockPayments.count) 条")

                if model.blockPayments.isEmpty {
                    EmptyBlock(icon: "cube", title: "还没有出块记录")
                } else {
                    ForEach(Array(model.blockPayments.prefix(6).indices), id: \.self) { i in
                        let b = model.blockPayments[i]
                        HStack {
                            VStack(alignment: .leading, spacing: 3) {
                                Text(CoinCatalog.label(forPort: b.port))
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundColor(Theme.text)
                                Text(Fmt.time(b.tsFound ?? b.ts))
                                    .font(.system(size: 11))
                                    .foregroundColor(Theme.text3)
                            }
                            Spacer()
                            Text(Fmt.coin(b.value, divisor: CoinCatalog.byPort(b.port)?.divisor ?? 1e12))
                                .font(.system(size: 13, weight: .medium, design: .rounded))
                                .foregroundColor(Theme.text)
                        }
                        .padding(.vertical, 3)
                        if i < min(model.blockPayments.count, 6) - 1 { DividerLine() }
                    }
                }
            }
        }
    }
}
