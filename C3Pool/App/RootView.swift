import SwiftUI

struct RootView: View {
    @EnvironmentObject private var settings: AppSettings
    @State private var safeMode = CrashLogger.crashStreak >= 2

    var body: some View {
        Group {
            if safeMode {
                SafeModeView {
                    CrashLogger.clearSafeMode()
                    withAnimation(.easeInOut(duration: 0.25)) { safeMode = false }
                }
            } else if settings.isConfigured {
                MainTabView()
            } else {
                OnboardingView()
            }
        }
        .background(Theme.bg.ignoresSafeArea())
        .animation(.easeInOut(duration: 0.25), value: settings.isConfigured)
        .task {
            // 能稳定跑过 3 秒就算这次启动正常（用于区分“启动即闪退”）
            try? await Task.sleep(nanoseconds: 3_000_000_000)
            if !safeMode { CrashLogger.markAlive() }
        }
    }
}

struct MainTabView: View {
    var body: some View {
        TabView {
            DashboardView()
                .tabItem { Label("概览", systemImage: "speedometer") }

            WorkersView()
                .tabItem { Label("矿机", systemImage: "cpu") }

            EarningsView()
                .tabItem { Label("收益", systemImage: "chart.bar.fill") }

            MoreView()
                .tabItem { Label("更多", systemImage: "square.grid.2x2.fill") }
        }
    }
}

/// 连续两次启动都没跑过 3 秒时进入这里：只显示诊断日志，不再渲染主界面，
/// 保证即使主界面某处必崩，也能正常打开 App 把日志读出来。
struct SafeModeView: View {
    let onRecover: () -> Void
    @State private var copied = false

    var body: some View {
        NavigationView {
            VStack(alignment: .leading, spacing: 12) {
                Text("安全模式")
                    .font(.title2).bold()
                Text("检测到连续 2 次启动后异常退出，已跳过主界面以便你查看日志。把下面这段发给我即可定位。")
                    .font(.footnote)
                    .foregroundColor(.secondary)

                ScrollView {
                    Text(CrashLogger.text())
                        .font(.system(size: 11, design: .monospaced))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .textSelection(.enabled)
                        .padding(8)
                }
                .background(Color.secondary.opacity(0.12))
                .cornerRadius(8)

                HStack(spacing: 10) {
                    Button(action: {
                        UIPasteboard.general.string = CrashLogger.text()
                        copied = true
                    }) {
                        Text(copied ? "已复制" : "复制日志")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)

                    Button(action: onRecover) {
                        Text("恢复正常界面")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                }
            }
            .padding()
            .navigationTitle("C3Pool")
            .navigationBarTitleDisplayMode(.inline)
        }
        .navigationViewStyle(.stack)
    }
}
