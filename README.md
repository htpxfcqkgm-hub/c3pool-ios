# C3Pool 原生客户端（SwiftUI）

用 SwiftUI 重写的 C3Pool 门罗币矿池客户端，iOS 16+，纯原生、零第三方依赖。
不是网页壳：所有页面都是 SwiftUI 视图，数据直接走 c3pool 的 JSON 接口。

---

## 一、跑起来（3 步）

1. 双击 `C3Pool.xcodeproj` 用 Xcode 打开
2. Xcode 顶部选中 `C3Pool` scheme → 选择你的 iPhone（或模拟器）
3. 如果要在真机上跑：`Signing & Capabilities` → Team 选你的 Apple ID，Bundle Identifier 若冲突就改成
   `com.你的名字.c3pool`
4. 按 `⌘R`

**首次进入**：填你的 XMR 钱包地址（`4…` / `8…` 开头），点「进入」。
地址只存本机 UserDefaults，不发往任何服务器，也不需要密码。

> 环境要求：Xcode 15 或更新（iOS 16 及以上 SDK）。工程已带共享 scheme，
> 命令行也行：`xcodebuild -project C3Pool.xcodeproj -scheme C3Pool -destination 'generic/platform=iOS' build`

---

## 二、功能清单

| 页面 | 内容 | 数据接口 |
|---|---|---|
| 概览 | 我的算力 / 待支付 / 已支付 / 有效份额、矿池总算力曲线、XMR 价格与 24h 涨跌、最近出块 | `/pool/stats`、`/pool/chart/hashrate`、`/miner/{addr}/stats`、`/miner/{addr}/chart/hashrate`、`/public/xmr-price`、`/pool/blocks` |
| 矿机 | 在线 / 离线矿机、每台算力与份额、点开看原始字段 | `/miner/{addr}/stats/allWorkers` |
| 收益 | 待支付进度条（对比起付阈值）、近 14 天收益柱状图、支付记录、出块贡献、打款与通知状态 | `/miner/{addr}/daily_earnings`、`/payments`、`/payments_count`、`/block_payments`、`/user/{addr}` |
| 更多 · 币种 | 30 个币种的池算力、网络算力、矿机数、出块数 | `/pool/stats2` |
| 更多 · 区块 | 按币种切换查看最新区块（含 alt blocks） | `/pool/blocks`、`/pool/coin_altblocks/{port}` |
| 更多 · 端口 | 主机:端口、难度、在线矿机数、说明，点一下复制 | `/pool/ports` |
| 更多 · 全池支付 | 全池最近打款记录（含 USDT 链） | `/pool/payments` |
| 更多 · 公告 | 官方公告列表 + 富文本详情 | `/public/announcements` |
| 更多 · 帮助 | 32 篇帮助分 6 类，正文富文本 | `/public/help`、`/public/help/{slug}` |
| 更多 · 关于 | 版本、官方渠道、隐私政策、服务条款 | `/public/app-release`、`/public/official-channels`、`/public/legal/*` |

交互细节：下拉刷新、错误卡片带重试、数字等宽防跳动、地址点按复制、深浅色自动适配。

---

## 三、接口说明（逆向得到的实况）

APK 里 `libapp.so` 抽取的基地址是 `https://api.blockschina.net`，但有两点容易踩：

1. **内容类接口挂在 `/leaf` 前缀下**：`/public/announcements`、`/public/help`、`/public/xmr-price`、
   `/public/official-channels`、`/public/app-release`、`/public/legal/*` 都要走
   `https://api.blockschina.net/leaf/...`，直接打根路径是 404。
2. **个人数据不需要登录**：只要钱包地址就能拉，路径形如 `/miner/{地址}/stats`、`/user/{地址}`，
   没有 token、没有验证码。App 里的 `Authorization: Bearer` 分支实际用不到（写操作才需要，本客户端不做写操作）。

字段容错：接口在没数据时会返回 `false` 而不是 `0`（例如 `"hash": false`），
时间戳有时是秒、有时是毫秒，`pool_type`/`poolType` 混用。
所以 `Core/Models.swift` 里所有数字字段都走统一的宽松解码（数字 / 字符串 / false 三种都吃得下）。

---

## 四、代码结构

```
C3Pool/
├── App/
│   ├── C3PoolApp.swift        @main，注入 AppSettings
│   ├── RootView.swift         引导页 / 四页 TabView
│   └── OnboardingView.swift   首次填地址
├── Core/
│   ├── APIClient.swift        接口路径 + 请求 + 业务方法
│   ├── Models.swift           数据模型（全部容错解码）
│   ├── JSONValue.swift        结构不稳定的字段（矿机明细）用动态 JSON
│   ├── CoinCatalog.swift      30 个币种：端口 / 单位 / 出块时间
│   ├── Formatters.swift       算力单位、币数量、时间、涨跌幅
│   ├── Theme.swift            自适应配色 + 卡片样式
│   ├── Loader.swift           通用加载器（加载中 / 错误 / 数据）
│   └── AppSettings.swift      钱包地址本地存储
├── Components/
│   ├── Cards.swift            卡片、指标块、徽标、空态、错误态
│   ├── Charts.swift           自绘折线 / 柱状图（不依赖 Swift Charts）
│   └── HTMLView.swift         WKWebView 渲染公告与帮助正文，注入深浅色 CSS
└── Features/                  11 个页面
```

设计上的几个取舍：

- **不用 Swift Charts**：自绘 `Path` 曲线与柱状图，兼容更宽的 iOS 版本，也能做渐变填充。
- **不用第三方库**：没有 Alamofire / Kingfisher / SPM 依赖，`git clone` 就能编译。
- **只读**：修改阈值、绑定 USDT、开提醒都跳官网后台，客户端不碰密钥类操作。

---

## 五、已知限制

- 只支持 iOS 16+（用了 `NavigationStack`、`TextField(axis:)`）。
- 没有推送与桌面小组件（安卓版有；要做得接 APNs，需要开发者账号和服务器配置）。
- 矿机明细的确切字段随矿工数据变化（`activeWorkers` 里每台矿机的键不完全固定），
  所以列表显示「算力 + 份额」，完整字段在点开的详情里原样列出。
- 免费 Apple ID 签名：App 7 天过期、最多 3 个、需要每周重签一次。长期用建议开发者账号。
- 币种图标用的是缩写色块（官方图标托管在阿里云 OSS，为省一次请求没拉图）。

---

## 六、排错

| 现象 | 处理 |
|---|---|
| 打开就报 "Signing for C3Pool requires a development team" | 选 Team，或把 Bundle ID 改成唯一值 |
| 一直「网络连接失败」 | 确认手机能访问 `api.blockschina.net`（部分网络环境会拦） |
| 「数据解析失败：缺少字段 xxx」 | 服务端改字段了，改 `Core/Models.swift` 对应 `CodingKeys` |
| 矿机页一直空 | 挖矿软件 `-u` 参数要写「地址.矿机名」，且至少提交过一次份额 |
| 收益页全 0 | 该地址还没到起付阈值，或还没开始挖 |
