import SwiftUI

// MARK: - 区块列表

struct BlocksView: View {
    @StateObject private var loader = Loader<[BlockItem]>()
    @State private var port: Int = CoinCatalog.primaryPort

    private var coin: CoinInfo? { CoinCatalog.byPort(port) }
    private var divisor: Double { coin?.divisor ?? 1e12 }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                pickerCard

                if loader.isLoading && loader.value == nil {
                    CardBox { LoadingBlock(text: "正在读取区块…") }
                } else if let err = loader.error, loader.value == nil {
                    CardBox {
                        ErrorBlock(message: err) { Task { await reload() } }
                    }
                } else if let blocks = loader.value {
                    if blocks.isEmpty {
                        CardBox {
                            EmptyBlock(icon: "cube", title: "该币种暂无区块记录")
                        }
                    } else {
                        CardBox {
                            VStack(alignment: .leading, spacing: 8) {
                                CardTitle("最新区块", systemImage: "cube.fill",
                                          trailing: "\(blocks.count) 条")
                                ForEach(Array(blocks.indices), id: \.self) { i in
                                    row(blocks[i])
                                    if i < blocks.count - 1 { DividerLine() }
                                }
                            }
                        }
                    }
                }
            }
            .padding(16)
        }
        .background(Theme.bg.ignoresSafeArea())
        .navigationTitle("区块")
        .navigationBarTitleDisplayMode(.inline)
        .refreshable { await reload() }
        .task(id: port) { await reload() }
    }

    private var pickerCard: some View {
        Menu {
            ForEach(CoinCatalog.all) { c in
                Button {
                    port = c.port
                } label: {
                    Label("\(c.symbol) · \(c.name)", systemImage: c.port == port ? "checkmark" : "circle")
                }
            }
        } label: {
            HStack(spacing: 10) {
                CoinBadge(symbol: coin?.symbol ?? "XMR", size: 34)
                VStack(alignment: .leading, spacing: 2) {
                    Text(coin?.symbol ?? "XMR")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(Theme.text)
                    Text(coin?.name ?? "Monero")
                        .font(.system(size: 11.5))
                        .foregroundColor(Theme.text3)
                }
                Spacer()
                Text("切换币种")
                    .font(.system(size: 12))
                    .foregroundColor(Theme.text3)
                Image(systemName: "chevron.up.chevron.down")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(Theme.text3)
            }
            .padding(14)
            .background(
                RoundedRectangle(cornerRadius: Theme.corner, style: .continuous).fill(Theme.card)
            )
            .overlay(
                RoundedRectangle(cornerRadius: Theme.corner, style: .continuous)
                    .strokeBorder(Theme.stroke, lineWidth: 1)
            )
        }
    }

    private func row(_ b: BlockItem) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline) {
                Text("#" + Fmt.integer(Double(b.height)))
                    .font(.system(size: 14.5, weight: .semibold, design: .rounded))
                    .foregroundColor(Theme.text)
                    .monospacedDigit()
                Spacer()
                Text(Fmt.coin(b.value, divisor: divisor) + " " + (coin?.symbol ?? ""))
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .foregroundColor(Theme.text)
            }

            HStack(spacing: 8) {
                Pill(text: b.unlocked ? "已解锁" : "锁定中", color: b.unlocked ? Theme.accent : Theme.warn)
                if let stage = b.payStage, !stage.isEmpty {
                    Text(stage)
                        .font(.system(size: 10.5))
                        .foregroundColor(Theme.text3)
                        .lineLimit(1)
                }
                Spacer()
                Text(Fmt.ago(b.ts))
                    .font(.system(size: 11))
                    .foregroundColor(Theme.text3)
            }

            Text(b.hash)
                .font(.system(size: 10, design: .monospaced))
                .foregroundColor(Theme.text3)
                .lineLimit(1)
                .truncationMode(.middle)
        }
        .padding(.vertical, 5)
    }

    private func reload() async {
        let target = port
        await loader.load {
            if target == CoinCatalog.primaryPort {
                let v: [BlockItem] = try await APIClient.shared.get(APIEndpoints.blocks)
                return v
            }
            let v: [BlockItem] = try await APIClient.shared.get(APIEndpoints.coinAltBlocks(target))
            return v
        }
    }
}
