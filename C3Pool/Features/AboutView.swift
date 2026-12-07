import SwiftUI

// MARK: - 关于 / 官方渠道

struct AboutView: View {
    @StateObject private var channelsLoader = Loader<[ChannelItem]>()
    @StateObject private var releaseLoader = Loader<AppRelease>()

    private var appVersion: String {
        let v = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        return v
    }

    private var grouped: [(String, [ChannelItem])] {
        let items = channelsLoader.value ?? []
        let order = ["官网", "社交", "开发", "支持", "其他"]
        var map: [String: [ChannelItem]] = [:]
        for item in items { map[item.sectionName, default: []].append(item) }
        var out: [(String, [ChannelItem])] = []
        for key in order {
            if let list = map[key], !list.isEmpty { out.append((key, list)) }
        }
        return out
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                headerCard
                releaseCard

                if !grouped.isEmpty {
                    ForEach(Array(grouped.indices), id: \.self) { gi in
                        let group = grouped[gi]
                        CardBox(padding: 0) {
                            VStack(spacing: 0) {
                                HStack {
                                    CardTitle(group.0, systemImage: "link")
                                    Spacer()
                                }
                                .padding(.horizontal, 16)
                                .padding(.top, 14)
                                .padding(.bottom, 6)

                                ForEach(Array(group.1.indices), id: \.self) { i in
                                    channelRow(group.1[i])
                                    if i < group.1.count - 1 {
                                        DividerLine().padding(.leading, 54)
                                    }
                                }
                            }
                        }
                    }
                }

                legalCard

                Text("本客户端为个人使用的只读客户端，非官方发布；商标与内容版权归 C3Pool 所有。")
                    .font(.system(size: 11))
                    .foregroundColor(Theme.text3)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 8)
            }
            .padding(16)
        }
        .background(Theme.bg.ignoresSafeArea())
        .navigationTitle("关于")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            if channelsLoader.value == nil {
                await channelsLoader.load { await APIClient.channels() }
            }
            if releaseLoader.value == nil {
                await releaseLoader.load {
                    guard let r = await APIClient.release() else {
                        throw APIError.http(204, "没有版本信息")
                    }
                    return r
                }
            }
        }
    }

    private var headerCard: some View {
        CardBox {
            HStack(spacing: 14) {
                Image("Logo")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 52, height: 52)
                    .padding(8)
                    .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Theme.bg))

                VStack(alignment: .leading, spacing: 3) {
                    Text("C3Pool")
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                        .foregroundColor(Theme.text)
                    Text("门罗币矿池原生客户端 v" + appVersion)
                        .font(.system(size: 11.5))
                        .foregroundColor(Theme.text3)
                }
                Spacer()
            }
        }
    }

    private var releaseCard: some View {
        CardBox {
            VStack(alignment: .leading, spacing: 8) {
                CardTitle("官方最新版本", systemImage: "arrow.down.circle.fill")
                if let r = releaseLoader.value {
                    HStack(spacing: 8) {
                        Text(r.version)
                            .font(.system(size: 15, weight: .semibold, design: .rounded))
                            .foregroundColor(Theme.text)
                        Pill(text: r.platform.uppercased())
                        Spacer()
                        if let url = r.downloadUrl, let u = URL(string: url) {
                            Link("下载", destination: u)
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundColor(Theme.accent)
                        }
                    }
                    if !r.notes.isEmpty {
                        Text(r.notes)
                            .font(.system(size: 11.5))
                            .foregroundColor(Theme.text2)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                } else {
                    Text("暂时拿不到版本信息")
                        .font(.system(size: 12))
                        .foregroundColor(Theme.text3)
                }
            }
        }
    }

    private var legalCard: some View {
        CardBox(padding: 0) {
            VStack(spacing: 0) {
                NavigationLink {
                    LegalDocView(docId: "privacy", title: "隐私政策")
                } label: {
                    simpleRow(title: "隐私政策", subtitle: "官方文档", icon: "hand.raised.fill", tint: Theme.text2)
                }
                .buttonStyle(.plain)

                DividerLine().padding(.leading, 54)

                NavigationLink {
                    LegalDocView(docId: "terms", title: "服务条款")
                } label: {
                    simpleRow(title: "服务条款", subtitle: "官方文档", icon: "doc.text.fill", tint: Theme.text2)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func channelRow(_ c: ChannelItem) -> some View {
        Link(destination: URL(string: c.url) ?? URL(string: "https://c3pool.com")!) {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 9, style: .continuous).fill(Theme.accent.opacity(0.14))
                    Image(systemName: c.iconName)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(Theme.accent)
                }
                .frame(width: 30, height: 30)

                VStack(alignment: .leading, spacing: 2) {
                    Text(c.label)
                        .font(.system(size: 13.5, weight: .medium))
                        .foregroundColor(Theme.text)
                        .lineLimit(1)
                    Text(c.value)
                        .font(.system(size: 11))
                        .foregroundColor(Theme.text3)
                        .lineLimit(1)
                }
                Spacer(minLength: 8)
                Image(systemName: "arrow.up.right")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(Theme.text3)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 11)
            .contentShape(Rectangle())
        }
    }

    private func simpleRow(title: String, subtitle: String, icon: String, tint: Color) -> some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 9, style: .continuous).fill(tint.opacity(0.15))
                Image(systemName: icon)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(tint)
            }
            .frame(width: 30, height: 30)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(Theme.text)
                Text(subtitle)
                    .font(.system(size: 11))
                    .foregroundColor(Theme.text3)
            }
            Spacer(minLength: 8)
            Image(systemName: "chevron.right")
                .font(.system(size: 11, weight: .semibold))
                .foregroundColor(Theme.text3)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .contentShape(Rectangle())
    }
}

// MARK: - 法务文档

struct LegalDocView: View {
    let docId: String
    let title: String

    @StateObject private var loader = Loader<String>()

    var body: some View {
        Group {
            if let html = loader.value {
                HTMLView(html: html)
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
                VStack { LoadingBlock(text: "正在读取文档…") }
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
        await loader.load {
            let data = try await APIClient.shared.rawData("/public/legal/\(docId)", host: APIClient.contentHost)
            guard let any = try? JSONSerialization.jsonObject(with: data),
                  let obj = any as? [String: Any] else {
                throw APIError.decoding("文档格式异常")
            }
            for key in ["content_zhCN", "content_zhHK", "content_en"] {
                if let s = obj[key] as? String, !s.isEmpty { return s }
            }
            throw APIError.decoding("文档为空")
        }
    }
}
