import SwiftUI
import WebKit

/// 富文本（公告 / 帮助正文）渲染，自动适配深浅色
struct HTMLView: UIViewRepresentable {
    let html: String
    var baseURL: URL? = URL(string: "https://c3pool.com")

    @Environment(\.colorScheme) private var scheme

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        let web = WKWebView(frame: .zero, configuration: config)
        web.isOpaque = false
        web.backgroundColor = .clear
        web.scrollView.backgroundColor = .clear
        web.scrollView.contentInsetAdjustmentBehavior = .never
        web.scrollView.contentInset = UIEdgeInsets(top: 8, left: 0, bottom: 40, right: 0)
        web.allowsBackForwardNavigationGestures = false
        return web
    }

    func updateUIView(_ web: WKWebView, context: Context) {
        let dark = scheme == .dark
        let key = "\(dark ? "dark" : "light")#\(html.count)#\(html.hashValue)"
        guard context.coordinator.lastKey != key else { return }
        context.coordinator.lastKey = key
        web.loadHTMLString(HtmlStyle.wrap(html, dark: dark), baseURL: baseURL)
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    final class Coordinator {
        var lastKey: String = ""
    }
}

enum HtmlStyle {
    static func wrap(_ raw: String, dark: Bool) -> String {
        let fg = dark ? "#E7EDF6" : "#121A24"
        let fg2 = dark ? "#93A2B5" : "#5B6B80"
        let link = dark ? "#35D0A5" : "#00897B"
        let soft = dark ? "rgba(255,255,255,0.07)" : "rgba(15,23,32,0.06)"
        let css = """
        :root{color-scheme:\(dark ? "dark" : "light")}
        html,body{margin:0;padding:0;background:transparent}
        body{padding:16px 18px 48px;color:\(fg);font-family:-apple-system,"PingFang SC","Helvetica Neue",sans-serif;font-size:15px;line-height:1.72;-webkit-text-size-adjust:100%;word-break:break-word}
        h1{font-size:21px;margin:0 0 12px;font-weight:700}
        h2{font-size:18px;margin:22px 0 10px;font-weight:700}
        h3{font-size:16px;margin:20px 0 8px;font-weight:600}
        h4{font-size:15px;margin:16px 0 6px;font-weight:600}
        p{margin:0 0 12px}
        a{color:\(link);text-decoration:none}
        img{max-width:100%;height:auto;border-radius:10px;margin:6px 0}
        ul,ol{margin:0 0 12px;padding-left:22px}
        li{margin:4px 0}
        code{background:\(soft);border-radius:5px;padding:1px 5px;font-size:13px;font-family:ui-monospace,Menlo,monospace}
        pre{background:\(soft);border-radius:10px;padding:12px;overflow-x:auto;font-size:12.5px;line-height:1.6}
        pre code{background:none;padding:0}
        blockquote{margin:12px 0;padding:8px 12px;border-left:3px solid \(link);background:\(soft);border-radius:0 8px 8px 0;color:\(fg2)}
        table{width:100%;border-collapse:collapse;margin:12px 0;font-size:13.5px}
        th,td{border-bottom:1px solid \(soft);padding:8px 6px;text-align:left;vertical-align:top}
        th{color:\(fg2);font-weight:600}
        hr{border:none;border-top:1px solid \(soft);margin:18px 0}
        iframe{max-width:100%;border-radius:10px}
        """
        let style = "<style>\(css)</style>"

        if let head = raw.range(of: "<head>", options: .caseInsensitive) {
            var out = raw
            out.insert(contentsOf: style, at: head.upperBound)
            return out
        }
        if raw.range(of: "<html", options: .caseInsensitive) != nil {
            return raw.replacingOccurrences(of: "<body", with: style + "<body", options: .caseInsensitive)
        }
        return """
        <!doctype html><html><head><meta name="viewport" content="width=device-width, initial-scale=1">\(style)</head><body>\(raw)</body></html>
        """
    }
}
