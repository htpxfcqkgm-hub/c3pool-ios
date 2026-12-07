import SwiftUI

// MARK: - 帮助中心

struct HelpView: View {
    @StateObject private var loader = Loader<[HelpItem]>()
    @State private var expanded: Set<String> = []

    private var groups: [(String, [HelpItem])] {
        let items = loader.value ?? []
        let order = ["快速开始", "收益与打款", "账号与提醒", "安全", "故障排查", "其他"]
        var map: [String: [HelpItem]] = [:]
        for item in items {
            map[item.categoryName, default: []].append(item)
        }
        var out: [(String, [HelpItem])] = []
        for key in order {
            if let list = map[key], !list.isEmpty {
                out.append((key, list.sorted { $0.sortOrder < $1.sortOrder }))
            }
        }
        return out
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                if loader.isLoading && loader.value == nil {
                    CardBox { LoadingBlock(text: "正在读取帮助…") }
                } else if let err = loader.error, loader.value == nil {
                    CardBox { ErrorBlock(message: err) { Task { await reload() } } }
                } else if groups.isEmpty {
                    CardBox { EmptyBlock(icon: "book", title: "暂无帮助内容") }
                } else {
                    ForEach(Array(groups.indices), id: \.self) { gi in
                        let group = groups[gi]
                        CardBox {
                            VStack(alignment: .leading, spacing: 6) {
                                CardTitle(group.0, systemImage: "book.closed.fill",
                                          trailing: "\(group.1.count) 篇")
                                ForEach(Array(group.1.indices), id: \.self) { i in
                                    let item = group.1[i]
                                    NavigationLink {
                                        HelpDetailView(slug: item.slug, title: item.title.zh)
                                    } label: {
                                        helpRow(item)
                                    }
                                    .buttonStyle(.plain)
                                    if i < group.1.count - 1 { DividerLine() }
                                }
                            }
                        }
                    }
                }
            }
            .padding(16)
        }
        .background(Theme.bg.ignoresSafeArea())
        .navigationTitle("帮助")
        .navigationBarTitleDisplayMode(.inline)
        .refreshable { await reload() }
        .task {
            if loader.value == nil { await reload() }
        }
    }

    private func helpRow(_ item: HelpItem) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "doc.text")
                .font(.system(size: 12))
                .foregroundColor(Theme.text3)
                .padding(.top, 3)
            VStack(alignment: .leading, spacing: 3) {
                Text(item.title.zh)
                    .font(.system(size: 13.5, weight: .medium))
                    .foregroundColor(Theme.text)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                if let s = item.summary?.zh, !s.isEmpty {
                    Text(s)
                        .font(.system(size: 11))
                        .foregroundColor(Theme.text3)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                }
            }
            Spacer(minLength: 6)
            Image(systemName: "chevron.right")
                .font(.system(size: 10, weight: .semibold))
                .foregroundColor(Theme.text3)
                .padding(.top, 4)
        }
        .padding(.vertical, 6)
        .contentShape(Rectangle())
    }

    private func reload() async {
        await loader.load { await APIClient.helpItems() }
    }
}

// MARK: - 帮助文章

struct HelpDetailView: View {
    let slug: String
    let title: String

    @StateObject private var loader = Loader<HelpDetail>()

    var body: some View {
        Group {
            if let detail = loader.value {
                HTMLView(html: detail.body.zh)
                    .background(Theme.bg.ignoresSafeArea())
            } else if let err = loader.error {
                VStack {
                    ErrorBlock(message: err) { Task { await reload() } }
                        .card()
                }
                .padding(16)
                .frame(maxHeight: .infinity, alignment: .top)
                .background(Theme.bg.ignoresSafeArea())
            } else {
                VStack {
                    LoadingBlock(text: "正在读取文章…")
                }
                .padding(16)
                .frame(maxHeight: .infinity, alignment: .top)
                .background(Theme.bg.ignoresSafeArea())
            }
        }
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .task {
            if loader.value == nil { await reload() }
        }
    }

    private func reload() async {
        await loader.load { try await APIClient.helpDetail(slug) }
    }
}
