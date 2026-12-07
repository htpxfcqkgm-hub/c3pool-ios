import SwiftUI
import UIKit

// MARK: - 首次进入：填钱包地址

struct OnboardingView: View {
    @EnvironmentObject private var settings: AppSettings
    @State private var input: String = ""
    @State private var showError = false
    @FocusState private var focused: Bool

    private var trimmed: String {
        input.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var valid: Bool {
        trimmed.count >= 20 && !trimmed.contains(" ")
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                header

                CardBox(padding: 18) {
                    VStack(alignment: .leading, spacing: 14) {
                        CardTitle("你的钱包地址", systemImage: "wallet.pass")

                        Text("填 XMR 收款地址即可查看算力、矿机和收益，不需要注册，也不需要密码。")
                            .font(.system(size: 12.5))
                            .foregroundColor(Theme.text3)
                            .fixedSize(horizontal: false, vertical: true)

                        TextField("4…… / 8…… 开头的门罗币地址", text: $input)
                            .textFieldStyle(.plain)
                            .focused($focused)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled(true)
                            .font(.system(size: 13.5, design: .monospaced))
                            .lineLimit(3)
                            .padding(12)
                            .background(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .fill(Theme.cardAlt)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .strokeBorder(showError ? Theme.danger.opacity(0.6) : Theme.stroke, lineWidth: 1)
                            )

                        HStack(spacing: 10) {
                            Button {
                                if let s = UIPasteboard.general.string {
                                    input = s.trimmingCharacters(in: .whitespacesAndNewlines)
                                }
                            } label: {
                                Label("粘贴", systemImage: "doc.on.clipboard")
                                    .font(.system(size: 13, weight: .medium))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 10)
                                    .background(RoundedRectangle(cornerRadius: 11, style: .continuous).fill(Theme.cardAlt))
                                    .foregroundColor(Theme.text)
                            }
                            .buttonStyle(.plain)

                            Button {
                                guard valid else {
                                    showError = true
                                    UINotificationFeedbackGenerator().notificationOccurred(.error)
                                    return
                                }
                                focused = false
                                settings.setAddress(trimmed)
                            } label: {
                                Text("进入")
                                    .font(.system(size: 14, weight: .semibold))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 10)
                                    .background(
                                        RoundedRectangle(cornerRadius: 11, style: .continuous)
                                            .fill(valid ? Theme.accent : Theme.accent.opacity(0.35))
                                    )
                                    .foregroundColor(.white)
                            }
                            .buttonStyle(.plain)
                            .disabled(!valid)
                        }

                        if showError {
                            Text("地址看起来不完整，请检查是否复制全了。")
                                .font(.system(size: 11.5))
                                .foregroundColor(Theme.danger)
                        }
                    }
                }

                tipsCard

                Text("C3Pool 官方 · 本客户端仅读取公开接口")
                    .font(.system(size: 11))
                    .foregroundColor(Theme.text3)
                    .padding(.top, 4)
            }
            .padding(.horizontal, 20)
            .padding(.top, 18)
            .padding(.bottom, 40)
        }
        .background(Theme.bg.ignoresSafeArea())
        .onTapGesture { focused = false }
    }

    private var header: some View {
        VStack(spacing: 12) {
            Image("Logo")
                .resizable()
                .scaledToFit()
                .frame(height: 74)
                .padding(.top, 18)

            VStack(spacing: 5) {
                Text("C3Pool")
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .foregroundColor(Theme.text)
                Text("门罗币矿池 · 原生客户端")
                    .font(.system(size: 12.5))
                    .foregroundColor(Theme.text2)
            }
        }
    }

    private var tipsCard: some View {
        CardBox(padding: 16) {
            VStack(alignment: .leading, spacing: 10) {
                CardTitle("关于这个客户端", systemImage: "info.circle")
                tip(icon: "bolt.horizontal.circle", title: "实时算力", detail: "每 60 秒刷新矿池与你全部矿机的算力。")
                tip(icon: "shippingbox", title: "出块与收益", detail: "区块、支付记录、每日收益与打款阈值。")
                tip(icon: "lock.shield", title: "只读", detail: "不含登录、转账与提现，地址仅保存在本机。")
            }
        }
    }

    private func tip(icon: String, title: String, detail: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 14))
                .foregroundColor(Theme.accent)
                .frame(width: 20)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(Theme.text)
                Text(detail)
                    .font(.system(size: 11.5))
                    .foregroundColor(Theme.text3)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}
