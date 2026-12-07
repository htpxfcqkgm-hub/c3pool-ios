import SwiftUI

// MARK: - 公告列表

struct AnnouncementsView: View {
    @StateObject private var loader = Loader<[Announcement]>()

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                if loader.isLoading && loader.value == nil {
                    CardBox { LoadingBlock(text: "正在读取公告…") }
                } else if let err = loader.error, loader.value == nil {
                    CardBox { ErrorBlock(message: err) { Task { await reload() } } }
                } else if let items = loader.value {
                    if items.isEmpty {
                        CardBox { EmptyBlock(icon: "megaphone", title: "暂时没有公告") }
                    } else {
                        ForEach(items) { item in
                            NavigationLink {
                                AnnouncementDetailView(item: item)
                            } label: {
                                row(item)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
            .padding(16)
        }
        .background(Theme.bg.ignoresSafeArea())
        .navigationTitle("公告")
        .navigationBarTitleDisplayMode(.inline)
        .refreshable { await reload() }
        .task {
            if loader.value == nil { await reload() }
        }
    }

    private func row(_ item: Announcement) -> some View {
        CardBox {
            VStack(alignment: .leading, spacing: 7) {
                Text(item.title)
                    .font(.system(size: 14.5, weight: .semibold))
                    .foregroundColor(Theme.text)
                    .fixedSize(horizontal: false, vertical: true)
                    .multilineTextAlignment(.leading)

                HStack(spacing: 8) {
                    if let c = item.category, !c.isEmpty {
                        Pill(text: categoryName(c))
                    }
                    if let t = item.createdAt {
                        Text(t)
                            .font(.system(size: 10.5))
                            .foregroundColor(Theme.text3)
                    }
                    Spacer()
                    Text("阅读")
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundColor(Theme.accent)
                    Image(systemName: "chevron.right")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundColor(Theme.accent)
                }
            }
        }
    }

    private func categoryName(_ c: String) -> String {
        switch c {
        case "features": return "新功能"
        case "maintenance": return "维护"
        case "security": return "安全"
        case "notice": return "通知"
        default: return c
        }
    }

    private func reload() async {
        await loader.load { await APIClient.announcements() }
    }
}

// MARK: - 公告详情

struct AnnouncementDetailView: View {
    let item: Announcement

    var body: some View {
        HTMLView(html: item.html)
            .background(Theme.bg.ignoresSafeArea())
            .navigationTitle(item.title)
            .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - 弹窗包装

struct AnnouncementsSheet: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationView {
            AnnouncementsView()
                .toolbar {
                    ToolbarItem(placement: .navigationBarTrailing) {
                        Button("关闭") { dismiss() }
                    }
                }
        }
        .navigationViewStyle(.stack)
    }
}
