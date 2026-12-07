import SwiftUI

// MARK: - 全池支付记录

struct PaymentsView: View {
    @StateObject private var loader = Loader<[PaymentItem]>()

    private var items: [PaymentItem] { loader.value ?? [] }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                usdtCard

                if loader.isLoading && loader.value == nil {
                    CardBox { LoadingBlock(text: "正在读取支付记录…") }
                } else if let err = loader.error, loader.value == nil {
                    CardBox { ErrorBlock(message: err) { Task { await reload() } } }
                } else if items.isEmpty {
                    CardBox { EmptyBlock(icon: "tray", title: "暂无支付记录") }
                } else {
                    CardBox {
                        VStack(alignment: .leading, spacing: 8) {
                            CardTitle("最近支付", systemImage: "arrow.up.right.circle.fill",
                                      trailing: "\(items.count) 条")
                            ForEach(Array(items.indices), id: \.self) { i in
                                row(items[i])
                                if i < items.count - 1 { DividerLine() }
                            }
                        }
                    }
                }
            }
            .padding(16)
        }
        .background(Theme.bg.ignoresSafeArea())
        .navigationTitle("支付记录")
        .navigationBarTitleDisplayMode(.inline)
        .refreshable { await reload() }
        .task {
            if loader.value == nil { await reload() }
        }
    }

    private var usdtCard: some View {
        CardBox {
            VStack(alignment: .leading, spacing: 8) {
                CardTitle("USDT 打款", systemImage: "dollarsign.circle.fill")
                Text("矿池支持把收益折算成 USDT 打到链上，需要先在官网后台绑定地址与选择链。")
                    .font(.system(size: 12))
                    .foregroundColor(Theme.text2)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func row(_ p: PaymentItem) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(alignment: .firstTextBaseline) {
                Text(p.usdtAmount != nil ? "USDT" : (p.network ?? "XMR"))
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(Theme.text)
                if let chain = p.chain, !chain.isEmpty {
                    Pill(text: chain.uppercased())
                }
                Spacer()
                Text(p.usdtAmount != nil
                     ? Fmt.trim(String(format: "%.2f", p.usdtAmount ?? 0)) + " USDT"
                     : Fmt.coin(p.value, divisor: CoinCatalog.primary.divisor) + " XMR")
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .foregroundColor(Theme.text)
            }
            HStack(spacing: 6) {
                Text(Fmt.time(p.ts))
                Text("·")
                Text("\(p.payees) 个收款地址")
                Spacer()
                Text("#" + String(p.id))
            }
            .font(.system(size: 10.5))
            .foregroundColor(Theme.text3)

            Text(p.hash)
                .font(.system(size: 10, design: .monospaced))
                .foregroundColor(Theme.text3.opacity(0.9))
                .lineLimit(1)
                .truncationMode(.middle)
        }
        .padding(.vertical, 5)
    }

    private func reload() async {
        await loader.load {
            let v: [PaymentItem] = try await APIClient.shared.get(APIEndpoints.payments)
            return v
        }
    }
}
