import SwiftUI

@main
struct C3PoolWatchApp: App {
    @StateObject private var model = WatchModel()
    @StateObject private var link = WatchLink()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(model)
                .environmentObject(link)
        }
    }
}

struct ContentView: View {
    @EnvironmentObject private var model: WatchModel
    @EnvironmentObject private var link: WatchLink
    @Environment(\.scenePhase) private var phase

    var body: some View {
            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    Text("C3Pool")
                        .font(.headline)
                    row(title: "我的算力", value: WatchFmt.hash(model.myHash), tint: .green)
                    row(title: "待支付", value: WatchFmt.xmr(model.due) + " XMR", tint: .orange)
                    row(title: "全池算力", value: WatchFmt.hash(model.poolHash), tint: .cyan)

                    if let err = model.error {
                        Text(err)
                            .font(.footnote)
                            .foregroundColor(.red)
                    }

                    if let t = model.updated {
                        Text("更新于 " + t.formatted(date: .omitted, time: .shortened))
                            .font(.caption2)
                            .foregroundColor(.gray)
                    }

                    Button {
                        Task { await model.load(address: link.address) }
                    } label: {
                        Label(model.loading ? "刷新中…" : "刷新", systemImage: "arrow.clockwise")
                            .font(.footnote)
                    }
                    .disabled(model.loading)
                }
                .padding(.horizontal, 2)
            }
        .task(id: link.address) {
            await model.load(address: link.address)
        }
        .onChange(of: phase) { newPhase in
            if newPhase == .active {
                Task { await model.load(address: link.address) }
            }
        }
    }

    private func row(title: String, value: String, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.caption2)
                .foregroundColor(.gray)
            Text(value)
                .font(.system(.body, design: .rounded).weight(.semibold))
                .foregroundColor(tint)
                .minimumScaleFactor(0.6)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
