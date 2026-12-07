import SwiftUI

// MARK: - 币种概览

struct CoinsView: View {
    @StateObject private var loader = Loader<[CoinStatEntry]>()

    private var sorted: [CoinStatEntry] {
        (loader.value ?? []).sorted { $0.minerCount > $1.minerCount }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                if loader.isLoading && loader.value == nil {
                    CardBox { LoadingBlock(text: "正在读取币种…") }
                } else if let err = loader.error, loader.value == nil {
                    CardBox { ErrorBlock(message: err) { Task { await reload() } } }
                } else if sorted.isEmpty {
                    CardBox { EmptyBlock(icon: "circle.grid.3x3", title: "暂无币种数据") }
                } else {
                    CardBox {
                        VStack(alignment: .leading, spacing: 8) {
                            CardTitle("在挖的币", systemImage: "circle.grid.3x3.fill",
                                      trailing: "\(sorted.count) 个")
                            ForEach(Array(sorted.indices), id: \.self) { i in
                                row(sorted[i])
                                if i < sorted.count - 1 { DividerLine() }
                            }
                        }
                    }

                    Text("矿池会按实时收益自动切换币种；这里的算力与网络算力来自矿池统计接口。")
                        .font(.system(size: 11))
                        .foregroundColor(Theme.text3)
                        .padding(.horizontal, 4)
                }
            }
            .padding(16)
        }
        .background(Theme.bg.ignoresSafeArea())
        .navigationTitle("币种")
        .navigationBarTitleDisplayMode(.inline)
        .refreshable { await reload() }
        .task {
            if loader.value == nil { await reload() }
        }
    }

    private func row(_ c: CoinStatEntry) -> some View {
        HStack(spacing: 11) {
            CoinBadge(symbol: c.name, size: 36)

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(c.name)
                        .font(.system(size: 14.5, weight: .semibold))
                        .foregroundColor(Theme.text)
                    if let known = c.knownCoin {
                        Text(known.name)
                            .font(.system(size: 11))
                            .foregroundColor(Theme.text3)
                            .lineLimit(1)
                    }
                }
                Text("网络 " + c.netHash)
                    .font(.system(size: 11))
                    .foregroundColor(Theme.text3)
            }

            Spacer(minLength: 8)

            VStack(alignment: .trailing, spacing: 3) {
                Text(Fmt.hash(c.poolHash))
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .foregroundColor(Theme.text)
                    .monospacedDigit()
                Text("\(c.minerCount) 台 · \(c.blockFound) 块")
                    .font(.system(size: 10.5))
                    .foregroundColor(Theme.text3)
            }
        }
        .padding(.vertical, 5)
    }

    private func reload() async {
        let value = await APIClient.coinStats()
        if value.isEmpty {
            await loader.load { throw APIError.http(204, "币种列表为空") }
        } else {
            await loader.load { value }
        }
    }
}
