import SwiftUI
import UIKit

// MARK: - 卡片

struct CardBox<Content: View>: View {
    var padding: CGFloat
    private let content: Content

    init(padding: CGFloat = 16, @ViewBuilder content: () -> Content) {
        self.padding = padding
        self.content = content()
    }

    var body: some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: Theme.corner, style: .continuous)
                    .fill(Theme.card)
            )
            .overlay(
                RoundedRectangle(cornerRadius: Theme.corner, style: .continuous)
                    .strokeBorder(Theme.stroke, lineWidth: 1)
            )
    }
}

struct CardTitle: View {
    let text: String
    var systemImage: String?
    var trailing: String?

    init(_ text: String, systemImage: String? = nil, trailing: String? = nil) {
        self.text = text
        self.systemImage = systemImage
        self.trailing = trailing
    }

    var body: some View {
        HStack(spacing: 7) {
            if let s = systemImage {
                Image(systemName: s)
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(Theme.accent)
            }
            Text(text)
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(Theme.text2)
            Spacer(minLength: 6)
            if let t = trailing {
                Text(t)
                    .font(.system(size: 12))
                    .foregroundColor(Theme.text3)
            }
        }
    }
}

// MARK: - 指标

struct StatTile: View {
    let title: String
    let value: String
    var unit: String?
    var sub: String?
    var tint: Color = Theme.text

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(title)
                .font(.system(size: 11.5))
                .foregroundColor(Theme.text3)
                .lineLimit(1)
            HStack(alignment: .firstTextBaseline, spacing: 3) {
                Text(value)
                    .font(.system(size: 19, weight: .semibold, design: .rounded))
                    .foregroundColor(tint)
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                if let u = unit {
                    Text(u)
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundColor(Theme.text3)
                }
            }
            if let s = sub {
                Text(s)
                    .font(.system(size: 11))
                    .foregroundColor(Theme.text3)
                    .lineLimit(1)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - 徽标

struct Pill: View {
    let text: String
    var color: Color = Theme.accent

    var body: some View {
        Text(text)
            .font(.system(size: 10.5, weight: .semibold))
            .foregroundColor(color)
            .padding(.horizontal, 7)
            .padding(.vertical, 3)
            .background(
                Capsule().fill(color.opacity(0.14))
            )
    }
}

struct CoinBadge: View {
    let symbol: String
    var size: CGFloat = 34

    private var color: Color {
        let palette: [Color] = [Theme.accent, Theme.indigo, Color(light: 0xC2410C, dark: 0xFFA07A),
                                Color(light: 0x7E22CE, dark: 0xC084FC), Color(light: 0x0369A1, dark: 0x7DD3FC)]
        var hash = 0
        for u in symbol.unicodeScalars { hash = (hash &* 31 &+ Int(u.value)) & 0x7FFFFFFF }
        return palette[hash % palette.count]
    }

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.3, style: .continuous)
                .fill(color.opacity(0.15))
            Text(String(symbol.prefix(3)))
                .font(.system(size: size * 0.32, weight: .bold, design: .rounded))
                .foregroundColor(color)
                .minimumScaleFactor(0.5)
                .lineLimit(1)
                .padding(.horizontal, 2)
        }
        .frame(width: size, height: size)
    }
}

// MARK: - 地址

struct AddressLabel: View {
    let address: String
    var full: Bool = false

    private var shown: String {
        if full || address.count <= 14 { return address }
        return String(address.prefix(6)) + "…" + String(address.suffix(6))
    }

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: "wallet.pass")
                .font(.system(size: 11, weight: .semibold))
                .foregroundColor(Theme.text3)
            Text(shown)
                .font(.system(size: 12.5, design: .monospaced))
                .foregroundColor(Theme.text2)
                .lineLimit(1)
                .truncationMode(.middle)
        }
        .contentShape(Rectangle())
        .onTapGesture {
            UIPasteboard.general.string = address
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        }
    }
}

// MARK: - 状态占位

struct LoadingBlock: View {
    var text: String = "加载中…"
    var body: some View {
        HStack(spacing: 10) {
            ProgressView()
            Text(text)
                .font(.system(size: 13))
                .foregroundColor(Theme.text3)
            Spacer()
        }
        .padding(.vertical, 22)
    }
}

struct EmptyBlock: View {
    let icon: String
    let title: String
    var message: String?

    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 26, weight: .light))
                .foregroundColor(Theme.text3)
            Text(title)
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(Theme.text2)
            if let m = message {
                Text(m)
                    .font(.system(size: 12))
                    .foregroundColor(Theme.text3)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 24)
        .padding(.horizontal, 12)
    }
}

struct ErrorBlock: View {
    let message: String
    var retry: (() -> Void)?

    var body: some View {
        VStack(spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundColor(Theme.warn)
                Text("加载失败")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(Theme.text)
                Spacer()
            }
            Text(message)
                .font(.system(size: 12))
                .foregroundColor(Theme.text2)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
            if let retry = retry {
                Button(action: retry) {
                    Text("重试")
                        .font(.system(size: 13, weight: .semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 9)
                        .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Theme.accent.opacity(0.14)))
                        .foregroundColor(Theme.accent)
                }
                .buttonStyle(.plain)
            }
        }
    }
}

// MARK: - 行视图

struct KeyValueRow: View {
    let key: String
    let value: String
    var valueColor: Color = Theme.text
    var mono: Bool = false

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(key)
                .font(.system(size: 13))
                .foregroundColor(Theme.text2)
            Spacer(minLength: 12)
            Text(value)
                .font(.system(size: 13, weight: .medium, design: mono ? .monospaced : .default))
                .foregroundColor(valueColor)
                .multilineTextAlignment(.trailing)
                .lineLimit(2)
        }
        .padding(.vertical, 5)
    }
}

struct DividerLine: View {
    var body: some View {
        Rectangle()
            .fill(Theme.stroke)
            .frame(height: 1)
    }
}
