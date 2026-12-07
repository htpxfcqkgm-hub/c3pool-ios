import SwiftUI

// MARK: - 概览数据

@MainActor
final class DashboardModel: ObservableObject {
    @Published private(set) var pool: PoolStatistics?
    @Published private(set) var poolChart: [HashratePoint] = []
    @Published private(set) var miner: MinerStats?
    @Published private(set) var minerChart: [HashratePoint] = []
    @Published private(set) var price: PriceSeries?
    @Published private(set) var blocks: [BlockItem] = []
    @Published private(set) var error: String?
    @Published private(set) var isLoading = false
    @Published private(set) var updatedAt: Date?

    func reload(address: String) async {
        if pool == nil { isLoading = true }
        defer { isLoading = false }

        async let poolTask: PoolStatistics = APIClient.poolStatistics()
        async let poolChartTask: [HashratePoint] = APIClient.poolHashrate()
        async let minerTask: MinerStats = APIClient.minerStats(address)
        async let minerChartTask: [HashratePoint] = APIClient.minerHashrate(address)
        async let priceTask: PriceSeries? = APIClient.xmrPrices()
        async let blocksTask: [BlockItem] = APIClient.recentBlocks()

        do {
            pool = try await poolTask
            error = nil
        } catch let err {
            error = loaderMessage(err)
        }

        poolChart = await poolChartTask
        miner = try? await minerTask
        minerChart = await minerChartTask
        price = await priceTask
        blocks = await blocksTask
        updatedAt = Date()
    }

    private func loaderMessage(_ err: Error) -> String {
        if let le = err as? LocalizedError, let d = le.errorDescription { return d }
        return err.localizedDescription
    }
}

// MARK: - 概览页

struct DashboardView: View {
    @EnvironmentObject private var settings: AppSettings
    @StateObject private var model = DashboardModel()
    @State private var showAnnouncements = false
    @State private var showAddressSheet = false

    private var coin: CoinInfo { CoinCatalog.primary }

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 14) {
                    addressBar

                    if model.isLoading && model.pool == nil {
                        CardBox { LoadingBlock(text: "正在读取矿池数据…") }
                    }

                    if let err = model.error, model.pool == nil {
                        CardBox {
                            ErrorBlock(message: err) {
                                Task { await model.reload(address: settings.wallet) }
                            }
                        }
                    }

                    myCard
                    poolCard
                    priceCard
                    blocksCard

                    if let t = model.updatedAt {
                        Text("更新于 " + Fmt.timeHMS(t.timeIntervalSince1970))
                            .font(.system(size: 11))
                            .foregroundColor(Theme.text3)
                            .padding(.top, 2)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 6)
                .padding(.bottom, 28)
            }
            .background(Theme.bg.ignoresSafeArea())
            .navigationTitle("概览")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button {
                        showAddressSheet = true
                    } label: {
                        Image(systemName: "wallet.pass")
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        showAnnouncements = true
                    } label: {
                        Image(systemName: "bell")
                    }
                }
            }
            .sheet(isPresented: $showAnnouncements) {
                AnnouncementsSheet()
            }
            .sheet(isPresented: $showAddressSheet) {
                WalletsSheet()
            }
            .refreshable {
                await model.reload(address: settings.wallet)
            }
            .task {
                if model.pool == nil {
                    await model.reload(address: settings.wallet)
                }
            }
        }
        .navigationViewStyle(.stack)
    }

    // MARK: 顶部地址条

    private var addressBar: some View {
        HStack(spacing: 8) {
            AddressLabel(address: settings.wallet)
            Spacer(minLength: 8)
            Text(coin.symbol)
                .font(.system(size: 11, weight: .semibold))
                .foregroundColor(Theme.accent)
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(Capsule().fill(Theme.accent.opacity(0.14)))
        }
        .padding(.horizontal, 4)
    }

    // MARK: 我的算力

    private var myCard: some View {
        CardBox {
            VStack(alignment: .leading, spacing: 12) {
                CardTitle("我的算力", systemImage: "bolt.fill", trailing: workerSummary)

                HStack(alignment: .firstTextBaseline, spacing: 5) {
                    Text(Fmt.hash(model.miner?.hash ?? 0))
                        .font(.system(size: 30, weight: .bold, design: .rounded))
                        .foregroundColor(Theme.text)
                        .monospacedDigit()
                    Spacer()
                    if let algo = model.miner?.lastShareAlgo, !algo.isEmpty {
                        Text("算法 " + algo.uppercased())
                            .font(.system(size: 10.5))
                            .foregroundColor(Theme.text3)
                    }
                }

                if minerSeries.count > 1 {
                    TrendChart(values: minerSeries, color: Theme.accent)
                        .frame(height: 44)
                }

                DividerLine()

                HStack(spacing: 10) {
                    StatTile(
                        title: "待支付",
                        value: Fmt.coin(model.miner?.amtDue ?? 0, divisor: coin.divisor),
                        unit: "XMR"
                    )
                    StatTile(
                        title: "已支付",
                        value: Fmt.coin(model.miner?.amtPaid ?? 0, divisor: coin.divisor),
                        unit: "XMR"
                    )
                    StatTile(
                        title: "有效份额",
                        value: Fmt.compact(model.miner?.validShares ?? 0),
                        sub: "无效 " + Fmt.compact(model.miner?.invalidShares ?? 0)
                    )
                }
            }
        }
    }

    private var minerSeries: [Double] {
        model.minerChart.map { $0.hs }
    }

    private var workerSummary: String {
        guard let m = model.miner else { return "" }
        return m.txnCount > 0 ? "\(m.txnCount) 次打款" : ""
    }

    // MARK: 矿池

    private var poolCard: some View {
        CardBox {
            VStack(alignment: .leading, spacing: 12) {
                CardTitle("矿池总算力", systemImage: "globe.asia.australia.fill",
                          trailing: model.pool.map { Fmt.integer(Double($0.miners)) + " 台矿机" })

                HStack(alignment: .firstTextBaseline, spacing: 5) {
                    Text(Fmt.hash(model.pool?.hashRate ?? 0))
                        .font(.system(size: 24, weight: .semibold, design: .rounded))
                        .foregroundColor(Theme.text)
                        .monospacedDigit()
                    Spacer()
                    if let t = model.pool?.lastBlockFoundTime {
                        Text("出块 " + Fmt.ago(t))
                            .font(.system(size: 11))
                            .foregroundColor(Theme.text3)
                    }
                }

                if poolSeries.count > 1 {
                    TrendChart(values: poolSeries, color: Theme.indigo)
                        .frame(height: 52)
                    AxisLabels(leading: "12 小时前", trailing: "现在")
                }

                DividerLine()

                HStack(spacing: 10) {
                    StatTile(title: "累计出块", value: model.pool.map { Fmt.integer(Double($0.totalBlocksFound ?? 0)) } ?? "—")
                    StatTile(title: "最新块高", value: model.pool?.lastBlockFound.map { Fmt.integer(Double($0)) } ?? "—")
                    StatTile(title: "轮次算力", value: Fmt.compact(model.pool?.roundHashes ?? 0))
                }
            }
        }
    }

    private var poolSeries: [Double] {
        let raw = model.poolChart.map { $0.hs }
        return raw.count > 120 ? Array(raw.suffix(120)) : raw
    }

    // MARK: 价格

    private var priceCard: some View {
        CardBox {
            VStack(alignment: .leading, spacing: 10) {
                CardTitle("XMR 市场价", systemImage: "chart.line.uptrend.xyaxis", trailing: "C3Pool")

                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(model.price?.latest.map { Fmt.usd($0) } ?? "—")
                        .font(.system(size: 24, weight: .semibold, design: .rounded))
                        .foregroundColor(Theme.text)
                        .monospacedDigit()
                    if let c = model.price?.change24h {
                        Pill(text: Fmt.signedPct(c), color: c >= 0 ? Theme.accent : Theme.danger)
                    }
                    Spacer()
                }

                if let values = model.price?.values, values.count > 1 {
                    TrendChart(values: values, color: (model.price?.change24h ?? 0) >= 0 ? Theme.accent : Theme.danger)
                        .frame(height: 50)
                }
            }
        }
    }

    // MARK: 最近区块

    private var blocksCard: some View {
        let shown = Array(model.blocks.prefix(3))
        return NavigationLink {
            BlocksView()
        } label: {
            CardBox {
                VStack(alignment: .leading, spacing: 10) {
                    CardTitle("最近出块", systemImage: "cube.fill", trailing: "查看全部")

                    if shown.isEmpty {
                        EmptyBlock(icon: "cube", title: "暂无区块数据")
                    } else {
                        ForEach(Array(shown.indices), id: \.self) { i in
                            blockRow(shown[i])
                            if i < shown.count - 1 {
                                DividerLine()
                            }
                        }
                    }
                }
            }
        }
        .buttonStyle(.plain)
    }

    private func blockRow(_ b: BlockItem) -> some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 3) {
                Text("#" + Fmt.integer(Double(b.height)))
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundColor(Theme.text)
                    .monospacedDigit()
                Text(Fmt.ago(b.ts))
                    .font(.system(size: 11))
                    .foregroundColor(Theme.text3)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 3) {
                Text(Fmt.coin(b.value, divisor: coin.divisor) + " " + coin.symbol)
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .foregroundColor(Theme.text)
                Pill(text: b.unlocked ? "已解锁" : "锁定中", color: b.unlocked ? Theme.accent : Theme.warn)
            }
        }
        .padding(.vertical, 2)
    }
}

// MARK: - 切换地址（弹窗）

struct WalletsSheet: View {
    @EnvironmentObject private var settings: AppSettings
    @Environment(\.dismiss) private var dismiss
    @State private var draft: String = ""

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    CardBox {
                        VStack(alignment: .leading, spacing: 10) {
                            CardTitle("当前地址", systemImage: "wallet.pass")
                            Text(settings.wallet)
                                .font(.system(size: 11.5, design: .monospaced))
                                .foregroundColor(Theme.text2)
                                .textSelection(.enabled)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }

                    CardBox {
                        VStack(alignment: .leading, spacing: 10) {
                            CardTitle("换成别的地址", systemImage: "arrow.left.arrow.right")
                            TextField("粘贴其它 XMR 地址", text: $draft)
                                .textInputAutocapitalization(.never)
                                .autocorrectionDisabled(true)
                                .font(.system(size: 13, design: .monospaced))
                                .lineLimit(3)
                                .padding(11)
                                .background(RoundedRectangle(cornerRadius: 11, style: .continuous).fill(Theme.cardAlt))
                                .overlay(RoundedRectangle(cornerRadius: 11, style: .continuous).strokeBorder(Theme.stroke))
                            Button {
                                let t = draft.trimmingCharacters(in: .whitespacesAndNewlines)
                                if t.count >= 20 {
                                    settings.setAddress(t)
                                    dismiss()
                                }
                            } label: {
                                Text("保存并切换")
                                    .font(.system(size: 14, weight: .semibold))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 11)
                                    .background(RoundedRectangle(cornerRadius: 11, style: .continuous)
                                        .fill(draft.count >= 20 ? Theme.accent : Theme.accent.opacity(0.35)))
                                    .foregroundColor(.white)
                            }
                            .buttonStyle(.plain)
                            .disabled(draft.count < 20)
                        }
                    }

                    CardBox {
                        Button {
                            settings.signOut()
                            dismiss()
                        } label: {
                            HStack {
                                Image(systemName: "rectangle.portrait.and.arrow.right")
                                Text("退出（清除本机地址）")
                                Spacer()
                            }
                            .font(.system(size: 14, weight: .medium))
                            .foregroundColor(Theme.danger)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(16)
            }
            .background(Theme.bg.ignoresSafeArea())
            .navigationTitle("钱包地址")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("关闭") { dismiss() }
                }
            }
        }
        .navigationViewStyle(.stack)
    }
}
