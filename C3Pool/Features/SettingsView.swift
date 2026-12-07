import SwiftUI
import UIKit

// MARK: - 设置

struct SettingsView: View {
    @EnvironmentObject private var settings: AppSettings
    @State private var showWallet = false
    @State private var showSignOutConfirm = false

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                CardBox {
                    VStack(alignment: .leading, spacing: 10) {
                        CardTitle("钱包地址", systemImage: "wallet.pass")
                        Text(settings.wallet)
                            .font(.system(size: 11.5, design: .monospaced))
                            .foregroundColor(Theme.text2)
                            .fixedSize(horizontal: false, vertical: true)
                            .textSelection(.enabled)
                        HStack(spacing: 10) {
                            Button {
                                UIPasteboard.general.string = settings.wallet
                                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                            } label: {
                                Label("复制", systemImage: "doc.on.doc")
                                    .font(.system(size: 13, weight: .medium))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 9)
                                    .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Theme.cardAlt))
                                    .foregroundColor(Theme.text)
                            }
                            .buttonStyle(.plain)

                            Button {
                                showWallet = true
                            } label: {
                                Label("切换", systemImage: "arrow.left.arrow.right")
                                    .font(.system(size: 13, weight: .medium))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 9)
                                    .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Theme.accent.opacity(0.15)))
                                    .foregroundColor(Theme.accent)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                CardBox(padding: 0) {
                    VStack(spacing: 0) {
                        linkRow(title: "官网", subtitle: "c3pool.com", icon: "globe",
                                url: "https://c3pool.com")
                        DividerLine().padding(.leading, 54)
                        linkRow(title: "个人后台", subtitle: "修改阈值、绑定 USDT、开启提醒", icon: "person.crop.circle",
                                url: "https://c3pool.com")
                        DividerLine().padding(.leading, 54)
                        NavigationLink {
                            AboutView()
                        } label: {
                            simpleRow(title: "关于与更新", subtitle: "版本与官方渠道", icon: "info.circle.fill", tint: Theme.text2)
                        }
                        .buttonStyle(.plain)
                    }
                }

                CardBox {
                    VStack(alignment: .leading, spacing: 8) {
                        CardTitle("本机数据", systemImage: "internaldrive")
                        Text("钱包地址只保存在本机（UserDefaults），不上传、不登录。清理 App 数据即删除。")
                            .font(.system(size: 12))
                            .foregroundColor(Theme.text2)
                            .fixedSize(horizontal: false, vertical: true)
                        Button {
                            showSignOutConfirm = true
                        } label: {
                            HStack {
                                Image(systemName: "rectangle.portrait.and.arrow.right")
                                Text("退出并清除地址")
                                Spacer()
                            }
                            .font(.system(size: 14, weight: .medium))
                            .foregroundColor(Theme.danger)
                            .padding(.top, 4)
                        }
                        .buttonStyle(.plain)
                    }
                }

                DiagnosticsCard()

                Text("C3Pool 原生客户端 " + appVersion)
                    .font(.system(size: 11))
                    .foregroundColor(Theme.text3)
            }
            .padding(16)
        }
        .background(Theme.bg.ignoresSafeArea())
        .navigationTitle("设置")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showWallet) { WalletsSheet() }
        .alert("退出并清除地址？", isPresented: $showSignOutConfirm) {
            Button("取消", role: .cancel) {}
            Button("清除", role: .destructive) {
                settings.signOut()
            }
        } message: {
            Text("清除后需要重新填写钱包地址。")
        }
    }

    private var appVersion: String {
        let v = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        let b = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "v\(v) (\(b))"
    }

    private func linkRow(title: String, subtitle: String, icon: String, url: String) -> some View {
        Link(destination: URL(string: url) ?? URL(string: "https://c3pool.com")!) {
            simpleRow(title: title, subtitle: subtitle, icon: icon, tint: Theme.info, arrow: true)
        }
    }

    private func simpleRow(title: String, subtitle: String, icon: String,
                           tint: Color, arrow: Bool = false) -> some View {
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

// MARK: - 诊断日志卡片

private struct DiagnosticsCard: View {
    @State private var text = ""
    @State private var copied = false

    private var shown: String {
        let raw = text.isEmpty ? "暂无日志" : text
        return String(raw.suffix(3000))
    }

    var body: some View {
        CardBox {
            VStack(alignment: .leading, spacing: 10) {
                CardTitle("诊断日志", systemImage: "stethoscope")

                Text("记录启动与崩溃现场。若 App 反复闪退，点下面的复制，把内容发给我。")
                    .font(.system(size: 11))
                    .foregroundColor(Theme.text3)
                    .fixedSize(horizontal: false, vertical: true)

                Text(shown)
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundColor(Theme.text2)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(8)
                    .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(Theme.cardAlt))

                HStack(spacing: 14) {
                    Button {
                        UIPasteboard.general.string = shown
                        copied = true
                    } label: {
                        Text(copied ? "已复制" : "复制日志")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(Theme.accent)
                    }
                    .buttonStyle(.plain)

                    Button {
                        CrashLogger.clear()
                        text = ""
                        copied = false
                    } label: {
                        Text("清空")
                            .font(.system(size: 12))
                            .foregroundColor(Theme.danger)
                    }
                    .buttonStyle(.plain)

                    Spacer()
                }
            }
        }
        .onAppear { text = CrashLogger.text() }
    }
}
