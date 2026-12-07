import Foundation
import UIKit

// MARK: - 崩溃 / 异常退出记录
//
// iOS 上无法捕获 Swift 的 fatalError（会直接 SIGTRAP），所以这里做两件事：
// 1) 挂未捕获异常与常见 signal 的处理器，尽量把现场写进日志；
// 2) 用「启动标记 / 存活标记」判断上次是不是闪退，写一条明确记录。
// 日志落盘在 App 的 Documents 目录，设置页可查看与复制。

private func c3SignalHandler(_ sig: Int32) {
    CrashLogger.appendSignal(sig)
    signal(sig, SIG_DFL)
    raise(sig)
}

private func c3ExceptionHandler(_ ex: NSException) {
    let body = "【未捕获异常】\(ex.name.rawValue)\n\(ex.reason ?? "-")\n\(ex.callStackSymbols.joined(separator: "\n"))"
    CrashLogger.append(body)
}

enum CrashLogger {
    private static let launchKey = "c3pool.diag.launch"
    private static let aliveKey = "c3pool.diag.alive"

    static var fileURL: URL {
        let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSTemporaryDirectory())
        return dir.appendingPathComponent("c3pool-diagnostics.log")
    }

    /// 上一次启动是否异常退出（启动后没跑过存活标记）
    private(set) static var previousLaunchCrashed = false

    /// 连续异常退出次数，>= 2 时进安全模式
    static var crashStreak: Int { UserDefaults.standard.integer(forKey: "c3pool.diag.streak") }

    /// 用户点「恢复正常界面」后调用
    static func clearSafeMode() {
        let d = UserDefaults.standard
        d.set(0, forKey: "c3pool.diag.streak")
        d.set(true, forKey: aliveKey)
    }

    static func install() {
        NSSetUncaughtExceptionHandler(c3ExceptionHandler)
        for sig in [SIGABRT, SIGSEGV, SIGILL, SIGFPE, SIGBUS, SIGTRAP] {
            signal(sig, c3SignalHandler)
        }
    }

    /// 每次进程启动时调用：上一次的标记若还挂着，说明上次是闪退。
    static func markLaunch() {
        let d = UserDefaults.standard
        let crashed = d.bool(forKey: launchKey) && !d.bool(forKey: aliveKey)
        previousLaunchCrashed = crashed
        if crashed {
            d.set(d.integer(forKey: "c3pool.diag.streak") + 1, forKey: "c3pool.diag.streak")
        } else {
            d.set(0, forKey: "c3pool.diag.streak")
        }
        if crashed {
            let fmt = DateFormatter()
            fmt.dateFormat = "MM-dd HH:mm:ss"
            append("【检测到异常退出】上次启动后未正常存活就消失了（\(fmt.string(from: Date()))）。若反复出现，多半是启动阶段崩溃或安装签名异常。")
        }
        d.set(true, forKey: launchKey)
        d.set(false, forKey: aliveKey)
        let n = d.integer(forKey: "c3pool.diag.sessions") + 1
        d.set(n, forKey: "c3pool.diag.sessions")
        append("— 启动 #\(n) · iOS \(UIDevice.current.systemVersion) · \(UIDevice.current.model) · v\(appVersion) —")
    }

    /// 进入主界面后调用，证明这一次跑起来了。
    static func markAlive() {
        UserDefaults.standard.set(true, forKey: aliveKey)
    }

    static func appendSignal(_ sig: Int32) {
        append("【收到信号 \(sig)】可能是崩溃、被系统终止或调试中断。")
    }

    static func append(_ line: String) {
        let stamp = ISO8601DateFormatter().string(from: Date())
        let text = "[\(stamp)] \(line)\n"
        guard let data = text.data(using: .utf8) else { return }
        let url = fileURL
        if let handle = try? FileHandle(forWritingTo: url) {
            handle.seekToEndOfFile()
            handle.write(data)
            try? handle.close()
        } else {
            try? data.write(to: url, options: .atomic)
        }
    }

    static func text() -> String {
        (try? String(contentsOf: fileURL, encoding: .utf8)) ?? "暂无日志"
    }

    static func clear() {
        try? FileManager.default.removeItem(at: fileURL)
    }

    private static var appVersion: String {
        let v = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "?"
        let b = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "?"
        return "\(v)(\(b))"
    }
}
