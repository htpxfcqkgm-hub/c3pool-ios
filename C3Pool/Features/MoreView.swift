import SwiftUI

// MARK: - 更多

struct MoreView: View {
    @EnvironmentObject private var settings: AppSettings
    @State private var showWallet = false
    @State private var showAnnouncements = false

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 14) {
                    walletCard

                    CardBox(padding: 0) {
                        VStack(spacing: 0) {
                            navRow(title: "币种概览", subtitle: "各币种算力与出块", icon: "circle.grid.3x3.fill", tint: Theme.indigo) {
                                CoinsView()
                            }
                            DividerLine().padding(.leading, 54)
                            navRow(title: "区块", subtitle: "按币种查看最新区块", icon: "cube.fill", tint: Theme.accent) {
                                BlocksView()
                            }
                            DividerLine().padding(.leading, 54)
                            navRow(title: "端口", subtitle: "主机、端口与难度", icon: "network", tint: Theme.info) {
                                PortsView()
                            }
                            DividerLine().padding(.leading, 54)
                            navRow(title: "全池支付", subtitle: "最近的打款记录", icon: "arrow.up.right.circle.fill", tint: Theme.warn) {
                                PaymentsView()
                            }
                        }
                    }

                    CardBox(padding: 0) {
                        VStack(spacing: 0) {
                            Button {
                                showAnnouncements = true
                            } label: {
                                rowLabel(title: "公告", subtitle: "官方发布与维护通知", icon: "megaphone.fill", tint: Theme.danger, arrow: true)
                            }
                            .buttonStyle(.plain)

                            DividerLine().padding(.leading, 54)

                            navRow(title: "帮助中心", subtitle: "上手、收益、排错", icon: "book.closed.fill", tint: Theme.accent) {
                                HelpView()
                            }

                            DividerLine().padding(.leading, 54)

                            navRow(title: "关于与官方渠道", subtitle: "版本、渠道、法务", icon: "info.circle.fill", tint: Theme.text2) {
                                AboutView()
                            }

                            DividerLine().padding(.leading, 54)

                            navRow(title: "设置", subtitle: "钱包地址与本机数据", icon: "gearshape.fill", tint: Theme.text2) {
                                SettingsView()
                            }
                        }
                    }

                    Text("数据来自 c3pool 公开接口 · 只读客户端")
                        .font(.system(size: 11))
                        .foregroundColor(Theme.text3)
                        .padding(.top, 2)
                }
                .padding(.horizontal, 16)
                .padding(.top, 6)
                .padding(.bottom, 28)
            }
            .background(Theme.bg.ignoresSafeArea())
            .navigationTitle("更多")
            .navigationBarTitleDisplayMode(.inline)
            .sheet(isPresented: $showWallet) { WalletsSheet() }
            .sheet(isPresented: $showAnnouncements) { AnnouncementsSheet() }
        }
        .navigationViewStyle(.stack)
    }

    private var walletCard: some View {
        Button {
            showWallet = true
        } label: {
            CardBox {
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        CardTitle("我的钱包", systemImage: "wallet.pass")
                        Spacer()
                        Text("切换")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(Theme.accent)
                    }
                    Text(settings.wallet)
                        .font(.system(size: 11.5, design: .monospaced))
                        .foregroundColor(Theme.text2)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                        .truncationMode(.middle)
                }
            }
        }
        .buttonStyle(.plain)
    }

    // MARK: 行

    private func navRow<Destination: View>(title: String, subtitle: String, icon: String,
                                           tint: Color,
                                           @ViewBuilder destination: @escaping () -> Destination) -> some View {
        NavigationLink {
            destination()
        } label: {
            rowLabel(title: title, subtitle: subtitle, icon: icon, tint: tint, arrow: true)
        }
        .buttonStyle(.plain)
    }

    private func rowLabel(title: String, subtitle: String, icon: String, tint: Color, arrow: Bool) -> some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .fill(tint.opacity(0.15))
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

            if arrow {
                Image(systemName: "chevron.right")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(Theme.text3)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .contentShape(Rectangle())
    }
}
