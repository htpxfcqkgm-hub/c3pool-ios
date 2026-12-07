import SwiftUI
import UIKit

// MARK: - 端口（连接参数）

struct PortsView: View {
    @StateObject private var loader = Loader<PortsSnapshot>()
    @State private var copyHint: String?

    private var entries: [PortEntry] {
        (loader.value?.all ?? []).filter { $0.port > 0 }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                infoCard

                if loader.isLoading && loader.value == nil {
                    CardBox { LoadingBlock(text: "正在读取端口…") }
                } else if let err = loader.error, loader.value == nil {
                    CardBox { ErrorBlock(message: err) { Task { await reload() } } }
                } else if entries.isEmpty {
                    CardBox { EmptyBlock(icon: "network", title: "暂无端口数据") }
                } else {
                    CardBox {
                        VStack(alignment: .leading, spacing: 8) {
                            CardTitle("可用端口", systemImage: "network", trailing: "\(entries.count) 个")
                            ForEach(Array(entries.indices), id: \.self) { i in
                                row(entries[i])
                                if i < entries.count - 1 { DividerLine() }
                            }
                        }
                    }
                }
            }
            .padding(16)
        }
        .background(Theme.bg.ignoresSafeArea())
        .navigationTitle("端口")
        .navigationBarTitleDisplayMode(.inline)
        .refreshable { await reload() }
        .task {
            if loader.value == nil { await reload() }
        }
        .overlay(alignment: .bottom) {
            if let hint = copyHint {
                Text(hint)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(Capsule().fill(Color.black.opacity(0.75)))
                    .padding(.bottom, 24)
                    .transition(.opacity)
            }
        }
    }

    private var infoCard: some View {
        CardBox {
            VStack(alignment: .leading, spacing: 6) {
                CardTitle("怎么用", systemImage: "questionmark.circle")
                Text("在挖矿软件里把矿池地址填成 主机:端口，用户名填你的钱包地址（可加 .矿机名）。点任意一行可以复制。")
                    .font(.system(size: 12))
                    .foregroundColor(Theme.text2)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func row(_ e: PortEntry) -> some View {
        Button {
            let text = "\(e.hostname):\(e.port)"
            UIPasteboard.general.string = text
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            copyHint = "已复制 \(text)"
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.4) {
                copyHint = nil
            }
        } label: {
            HStack(alignment: .top, spacing: 10) {
                CoinBadge(symbol: e.coin?.symbol ?? "?", size: 32)

                VStack(alignment: .leading, spacing: 3) {
                    Text("\(e.hostname):\(e.port)")
                        .font(.system(size: 13, weight: .semibold, design: .monospaced))
                        .foregroundColor(Theme.text)
                        .lineLimit(1)
                    HStack(spacing: 5) {
                        Text(e.coin.map { "\($0.symbol) · \($0.name)" } ?? "未知币种")
                            .font(.system(size: 10.5))
                            .foregroundColor(Theme.text3)
                        if let d = e.description, !d.isEmpty {
                            Text("· " + d)
                                .font(.system(size: 10.5))
                                .foregroundColor(Theme.text3)
                                .lineLimit(1)
                        }
                    }
                }

                Spacer(minLength: 6)

                VStack(alignment: .trailing, spacing: 3) {
                    Text("\(e.miners) 台")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(Theme.text2)
                    Text("难度 " + Fmt.compact(e.difficulty))
                        .font(.system(size: 10))
                        .foregroundColor(Theme.text3)
                }
            }
            .padding(.vertical, 5)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func reload() async {
        await loader.load {
            guard let snapshot = await APIClient.ports() else {
                throw APIError.http(500, "端口数据为空")
            }
            return snapshot
        }
    }
}
