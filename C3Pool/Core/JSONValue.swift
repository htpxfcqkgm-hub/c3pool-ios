import Foundation

/// 任意 JSON 值（用于结构不稳定 / 未知的接口字段，例如矿机明细字典）
enum JSONValue: Decodable {
    case null
    case bool(Bool)
    case number(Double)
    case string(String)
    case array([JSONValue])
    case object([String: JSONValue])

    init(from decoder: Decoder) throws {
        let c = try decoder.singleValueContainer()
        if c.decodeNil() {
            self = .null
            return
        }
        if let b = try? c.decode(Bool.self) {
            self = .bool(b)
            return
        }
        if let d = try? c.decode(Double.self) {
            self = .number(d)
            return
        }
        if let s = try? c.decode(String.self) {
            self = .string(s)
            return
        }
        if let a = try? c.decode([JSONValue].self) {
            self = .array(a)
            return
        }
        if let o = try? c.decode([String: JSONValue].self) {
            self = .object(o)
            return
        }
        self = .null
    }

    var numberValue: Double? {
        switch self {
        case .number(let d): return d
        case .string(let s): return Double(s)
        case .bool(let b): return b ? 1 : 0
        default: return nil
        }
    }

    var intValue: Int? { numberValue.map { Int($0) } }

    var stringValue: String? {
        switch self {
        case .string(let s): return s
        case .number(let d): return Fmt.trim(String(format: "%.8f", d))
        case .bool(let b): return b ? "true" : "false"
        default: return nil
        }
    }

    var isMeaningful: Bool {
        switch self {
        case .null: return false
        case .string(let s): return !s.isEmpty
        case .number(let d): return d != 0
        case .bool(let b): return b
        case .array(let a): return !a.isEmpty
        case .object(let o): return !o.isEmpty
        }
    }

    subscript(key: String) -> JSONValue? {
        if case .object(let o) = self { return o[key] }
        return nil
    }

    /// 在若干候选键中取第一个有值的数字
    func firstNumber(_ keys: [String]) -> Double? {
        for k in keys {
            if let v = self[k]?.numberValue, v != 0 { return v }
        }
        for k in keys {
            if let v = self[k]?.numberValue { return v }
        }
        return nil
    }

    /// 在若干候选键中取第一个有值的字符串
    func firstString(_ keys: [String]) -> String? {
        for k in keys {
            if let v = self[k]?.stringValue, !v.isEmpty { return v }
        }
        return nil
    }

    /// 面向调试页的扁平展示
    var displayText: String {
        switch self {
        case .null: return "—"
        case .bool(let b): return b ? "是" : "否"
        case .number(let d):
            if d >= 1e15 || (d != 0 && abs(d) < 1e-6) { return String(format: "%.6g", d) }
            return Fmt.trim(String(format: "%.6f", d))
        case .string(let s): return s
        case .array(let a): return "[\(a.count) 项]"
        case .object(let o): return "{\(o.count) 字段}"
        }
    }
}
