import SwiftUI

// MARK: - 矿机明细

struct WorkerDetailInfo: Identifiable {
    let id: String
    let name: String
    let info: JSONValue
    let active: Bool
}

// MARK: - 矿机页

struct WorkersView: View {
    @EnvironmentObject private var settings: AppSettings
    @StateObject private var loader = Loader<WorkersSnapshot>()
    @State private var detail: WorkerDetailInfo?

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 14) {
                    if loader.isLoading && loader.value == nil {
                        CardBox { LoadingBlock(text: "正在读取矿机列表…") }
                    } else if let err = loader.error, loader.value == nil {
                        CardBox {
                            ErrorBlock(message: err) {
                                Task { await reload() }
                            }
                        }
                    } else if let snapshot = loader.value {
                        summaryCard(snapshot)

                        if snapshot.isEmpty {
                            CardBox {
                                EmptyBlock(
                                    icon: "cpu",
                                    title: "还没看到矿机",
                                    message: "矿机名写在挖矿软件的 worker 参数里，比如 -u 你的地址.home。首次提交份额后这里就会出现。"
                                )
                            }
                        } else {
                            if !snapshot.active.isEmpty {
                                workerList(title: "在线矿机",
                                           subtitle: "\(snapshot.active.count) 台",
                                           items: sorted(snapshot.active),
                                           active: true)
                            }
                            if !snapshot.inactive.isEmpty {
                                workerList(title: "离线矿机",
                                           subtitle: "\(snapshot.inactive.count) 台",
                                           items: sorted(snapshot.inactive),
                                           active: false)
                            }
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 6)
                .padding(.bottom, 28)
            }
            .background(Theme.bg.ignoresSafeArea())
            .navigationTitle("矿机")
            .navigationBarTitleDisplayMode(.inline)
            .refreshable { await reload() }
            .task {
                if loader.value == nil { await reload() }
            }
            .sheet(item: $detail) { item in
                WorkerDetailSheet(detail: item)
            }
        }
        .navigationViewStyle(.stack)
    }

    private func summaryCard(_ snapshot: WorkersSnapshot) -> some View {
        let activeHash = snapshot.active.reduce(0.0) { sum, entry in
            sum + hashrate(entry.value)
        }
        return CardBox {
            VStack(alignment: .leading, spacing: 12) {
                CardTitle("矿机总览", systemImage: "cpu",
                          trailing: "在线 \(snapshot.active.count) / 共 \(snapshot.count)")

                Text(Fmt.hash(activeHash))
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .foregroundColor(Theme.text)
                    .monospacedDigit()

                DividerLine()

                HStack(spacing: 10) {
                    StatTile(title: "在线", value: "\(snapshot.active.count)", unit: "台",
                             tint: snapshot.active.isEmpty ? Theme.text3 : Theme.accent)
                    StatTile(title: "离线", value: "\(snapshot.inactive.count)", unit: "台",
                             tint: snapshot.inactive.isEmpty ? Theme.text3 : Theme.warn)
                    StatTile(title: "合计", value: "\(snapshot.count)", unit: "台")
                }
            }
        }
    }

    private func workerList(title: String, subtitle: String,
                            items: [(String, JSONValue)], active: Bool) -> some View {
        CardBox {
            VStack(alignment: .leading, spacing: 8) {
                CardTitle(title, systemImage: active ? "bolt.fill" : "moon.zzz.fill", trailing: subtitle)
                ForEach(Array(items.indices), id: \.self) { i in
                    workerRow(items[i].0, items[i].1, active: active)
                    if i < items.count - 1 {
                        DividerLine()
                    }
                }
            }
        }
    }

    private func workerRow(_ name: String, _ info: JSONValue, active: Bool) -> some View {
        Button {
            detail = WorkerDetailInfo(id: name, name: name, info: info, active: active)
        } label: {
            HStack(spacing: 10) {
                Circle()
                    .fill(active ? Theme.accent : Theme.text3)
                    .frame(width: 7, height: 7)

                VStack(alignment: .leading, spacing: 3) {
                    Text(shortName(name))
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(Theme.text)
                        .lineLimit(1)
                    Text("份额 " + Fmt.compact(shares(info)))
                        .font(.system(size: 11))
                        .foregroundColor(Theme.text3)
                }

                Spacer(minLength: 8)

                Text(Fmt.hash(hashrate(info)))
                    .font(.system(size: 14, weight: .medium, design: .rounded))
                    .foregroundColor(active ? Theme.text : Theme.text3)
                    .monospacedDigit()

                Image(systemName: "chevron.right")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(Theme.text3)
            }
            .padding(.vertical, 6)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    // MARK: 解析

    private func sorted(_ dict: [String: JSONValue]) -> [(String, JSONValue)] {
        dict.map { ($0.key, $0.value) }.sorted { a, b in
            hashrate(a.1) > hashrate(b.1)
        }
    }

    private func hashrate(_ v: JSONValue) -> Double {
        v.firstNumber(["hash", "hashrate", "currentHashrate", "hs", "lastHash"]) ?? 0
    }

    private func shares(_ v: JSONValue) -> Double {
        v.firstNumber(["validShares", "shares", "totalHashes", "valid_shares"]) ?? 0
    }

    private func shortName(_ raw: String) -> String {
        if let dot = raw.firstIndex(of: ".") {
            let tail = String(raw[raw.index(after: dot)...])
            if !tail.isEmpty { return tail }
        }
        return raw
    }

    private func reload() async {
        await loader.load { try await APIClient.workers(settings.wallet) }
    }
}

// MARK: - 矿机明细弹窗

struct WorkerDetailSheet: View {
    let detail: WorkerDetailInfo
    @Environment(\.dismiss) private var dismiss

    private var rows: [(String, String)] {
        guard case .object(let dict) = detail.info else { return [] }
        return dict.map { ($0.key, $0.value.displayText) }
            .sorted { $0.0 < $1.0 }
    }

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 14) {
                    CardBox {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack(spacing: 8) {
                                Text(detail.name)
                                    .font(.system(size: 16, weight: .semibold))
                                    .foregroundColor(Theme.text)
                                Pill(text: detail.active ? "在线" : "离线",
                                     color: detail.active ? Theme.accent : Theme.text3)
                                Spacer()
                            }
                            Text("原始字段（接口返回）")
                                .font(.system(size: 11))
                                .foregroundColor(Theme.text3)
                        }
                    }

                    CardBox {
                        VStack(alignment: .leading, spacing: 0) {
                            if rows.isEmpty {
                                EmptyBlock(icon: "doc.text", title: "没有更多字段")
                            } else {
                                ForEach(Array(rows.indices), id: \.self) { i in
                                    KeyValueRow(key: rows[i].0, value: rows[i].1, mono: true)
                                    if i < rows.count - 1 { DividerLine() }
                                }
                            }
                        }
                    }
                }
                .padding(16)
            }
            .background(Theme.bg.ignoresSafeArea())
            .navigationTitle("矿机明细")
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
