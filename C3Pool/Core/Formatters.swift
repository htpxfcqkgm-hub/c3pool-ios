import Foundation

// MARK: - 数字 / 时间格式化

enum Fmt {

    // MARK: 算力

    static func hash(_ h: Double) -> String {
        guard h.isFinite else { return "—" }
        if h <= 0 { return "0 H/s" }
        let units = ["H/s", "kH/s", "MH/s", "GH/s", "TH/s", "PH/s", "EH/s"]
        var v = h
        var i = 0
        while v >= 1000 && i < units.count - 1 {
            v /= 1000
            i += 1
        }
        let digits: Int = v >= 100 ? 0 : (v >= 10 ? 1 : 2)
        return String(format: "%.\(digits)f", v) + " " + units[i]
    }

    /// 算力（只要数字部分）
    static func hashNumber(_ h: Double) -> (String, String) {
        guard h.isFinite, h > 0 else { return ("0", "H/s") }
        let units = ["H/s", "kH/s", "MH/s", "GH/s", "TH/s", "PH/s", "EH/s"]
        var v = h
        var i = 0
        while v >= 1000 && i < units.count - 1 {
            v /= 1000
            i += 1
        }
        let digits: Int = v >= 100 ? 1 : (v >= 10 ? 2 : 3)
        return (String(format: "%.\(digits)f", v), units[i])
    }

    // MARK: 数量

    /// 原始整数单位 → 币数量字符串（188.099714）
    static func coin(_ raw: Double, divisor: Double) -> String {
        guard raw.isFinite else { return "0" }
        let v = raw / max(divisor, 1)
        if v == 0 { return "0" }
        if abs(v) >= 1000 { return String(format: "%.2f", v) }
        if abs(v) >= 1 { return trim(String(format: "%.4f", v)) }
        if abs(v) >= 0.0001 { return trim(String(format: "%.6f", v)) }
        return trim(String(format: "%.8f", v))
    }

    static func coin(_ raw: Double, symbol: String) -> String {
        let info = CoinCatalog.bySymbol(symbol)
        return coin(raw, divisor: info?.divisor ?? 1e12)
    }

    static func trim(_ s: String) -> String {
        var out = s
        while out.contains(".") && (out.hasSuffix("0") || out.hasSuffix(".")) {
            if out.hasSuffix(".") {
                out.removeLast()
                break
            }
            out.removeLast()
        }
        return out.isEmpty ? "0" : out
    }

    /// 大数字缩写：1.2K / 3.4M
    static func compact(_ v: Double) -> String {
        guard v.isFinite else { return "—" }
        let a = abs(v)
        if a >= 1e9 { return trim(String(format: "%.2f", v / 1e9)) + "B" }
        if a >= 1e6 { return trim(String(format: "%.2f", v / 1e6)) + "M" }
        if a >= 1e3 { return trim(String(format: "%.2f", v / 1e3)) + "K" }
        if a >= 1 { return trim(String(format: "%.2f", v)) }
        return String(format: "%.4f", v)
    }

    static func integer(_ v: Double) -> String {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        f.groupingSeparator = ","
        f.maximumFractionDigits = 0
        return f.string(from: NSNumber(value: v.rounded())) ?? "0"
    }

    static func usd(_ v: Double) -> String {
        if abs(v) >= 1000 { return "$" + integer(v) }
        return "$" + String(format: "%.2f", v)
    }

    static func pct(_ v: Double, digits: Int = 2) -> String {
        String(format: "%.\(digits)f%%", v)
    }

    static func signedPct(_ v: Double) -> String {
        let s = String(format: "%.2f", v)
        return (v >= 0 ? "+" : "") + s + "%"
    }

    // MARK: 时间

    static func date(_ t: Double?) -> Date? {
        guard let t = t, t > 0 else { return nil }
        // 兼容秒 / 毫秒 / 微秒
        if t > 1e15 { return Date(timeIntervalSince1970: t / 1e6) }
        if t > 1e12 { return Date(timeIntervalSince1970: t / 1e3) }
        return Date(timeIntervalSince1970: t)
    }

    static func time(_ t: Double?) -> String {
        guard let d = date(t) else { return "—" }
        let f = DateFormatter()
        f.locale = Locale(identifier: "zh_CN")
        f.dateFormat = "MM-dd HH:mm"
        return f.string(from: d)
    }

    static func timeHMS(_ t: Double?) -> String {
        guard let d = date(t) else { return "—" }
        let f = DateFormatter()
        f.locale = Locale(identifier: "zh_CN")
        f.dateFormat = "HH:mm:ss"
        return f.string(from: d)
    }

    static func day(_ s: String) -> String {
        // "2026-11-08" → "11-08"
        if s.count >= 10 {
            let idx = s.index(s.startIndex, offsetBy: 5)
            return String(s[idx...])
        }
        return s
    }

    static func ago(_ t: Double?) -> String {
        guard let d = date(t) else { return "—" }
        let sec = -d.timeIntervalSinceNow
        if sec < 0 { return "刚刚" }
        if sec < 60 { return "\(Int(sec)) 秒前" }
        if sec < 3600 { return "\(Int(sec / 60)) 分钟前" }
        if sec < 86400 { return "\(Int(sec / 3600)) 小时前" }
        if sec < 86400 * 30 { return "\(Int(sec / 86400)) 天前" }
        return time(t)
    }

    /// 秒数 → "1天 2小时" / "3小时 12分"
    static func duration(_ sec: Double) -> String {
        guard sec.isFinite, sec > 0 else { return "—" }
        let s = Int(sec)
        let d = s / 86400
        let h = (s % 86400) / 3600
        let m = (s % 3600) / 60
        if d > 0 { return "\(d)天 \(h)小时" }
        if h > 0 { return "\(h)小时 \(m)分" }
        if m > 0 { return "\(m)分 \(s % 60)秒" }
        return "\(s)秒"
    }
}
