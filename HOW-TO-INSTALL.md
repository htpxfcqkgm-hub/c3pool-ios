# C3Pool iOS 客户端 —— 怎么把代码变成手机上能用的 App

## 先说结论：这台电脑编译不了

我查了本机环境：

| 项 | 实际情况 | 结论 |
|---|---|---|
| 机型 | MacBook Air（Intel i5 1.4GHz 双核 / 4GB 内存） | 2014 年款 |
| 系统 | macOS 11.7.11 Big Sur | **已到该机型天花板**，升不到 Ventura |
| 磁盘 | 只剩 **17 GB** | 装不下 Xcode |
| Xcode 现状 | 只装了 Command Line Tools，无 iOS SDK | — |

对应要求：

- Xcode 15（能编 iOS 16 工程）需要 **macOS 13.5+**，你这台不行。
- 能装在 Big Sur 上的最后版本是 **Xcode 13.2.1**，解压后约 26 GB，安装峰值需要 **35 GB 以上**，17 GB 不够；而且它只带 iOS 15 SDK，工程里的 `NavigationStack` 编不过。
- 就算硬装上了，4 GB 内存跑 Swift 编译器大概率卡死或直接 OOM。

**所以：本机出 IPA 这条路是死的，不是「再试试」能解决的。**

---

## 方案 A（推荐）：GitHub Actions 免费云构建

GitHub 提供免费的 macOS 机器，你上传代码、它替你编译、下载 iOS 安装包（.ipa）。
全程免费（公开仓库无限时长；私有仓库每月约 40 次构建额度）。
**你不需要装 Xcode，不需要开发者账号。**

### 第 1 步：装 GitHub Desktop 并注册账号

1. 打开 <https://github.com> 注册一个账号（免费）。
2. 打开 <https://desktop.github.com> 下载 GitHub Desktop（支持 Big Sur）。
3. 安装后登录你的账号。

### 第 2 步：建仓库并导入代码

1. GitHub Desktop 菜单 `File → New repository…`
   - Name 填 `c3pool-ios`
   - Local path 随便选（比如 `~/Documents`）
   - 点 `Create repository`
2. 把压缩包 `C3Pool-云构建包.zip` 解压，把里面的**全部内容**（包括 `.github` 文件夹、`C3Pool` 文件夹、`C3Pool.xcodeproj`）拷进刚才那个仓库文件夹，覆盖掉空的。
   > `.github` 是隐藏文件夹，访达里按 `⌘⇧.` 可以看到它。
3. 回到 GitHub Desktop，左下角填一句提交说明（比如 `init`），点 `Commit to main`。
4. 点顶部的 `Publish repository`。
   - **把 `Keep this code private` 的勾去掉**（公开仓库才无限免费）。

### 第 3 步：等它自动编译

1. 浏览器打开 `https://github.com/你的用户名/c3pool-ios/actions`
2. 会看到一条 `Build unsigned IPA` 正在跑（黄色圆点），大约 **3–6 分钟**。
3. 变绿勾后点进去，页面最下方 `Artifacts` 里有 **C3Pool-unsigned-ipa**，下载得到 `C3Pool-unsigned-ipa.zip`，解压出 `C3Pool-unsigned.ipa`。
4. **如果变红**：点进去展开报错的 step，把红色文字整段复制发我，我改代码。

### 第 4 步：装到 iPhone 上

GitHub 出的包是**未签名**的，需要在你电脑上签一次名才能装。

1. 下载 Sideloadly（Mac 版，支持 Big Sur）：<https://sideloadly.io>
2. iPhone 用数据线连电脑，解锁并点「信任此电脑」。
3. 打开 Sideloadly：
   - `iPA File` 选刚才的 `C3Pool-unsigned.ipa`
   - `Apple ID` 填你自己的 Apple ID（会跳转到 Apple 官方登录页，密码只给 Apple）
   - 点 `Start`，等 1–2 分钟
4. 手机上装好后，**第一次打开会提示「不受信任的开发者」**：
   设置 → 通用 → VPN与设备管理 → 点你的 Apple ID → 信任。
5. 打开 App，填你的 XMR 钱包地址，进主界面。

### 免费签名的两个限制（必须知道）

- **7 天过期**：到期 App 打不开，重新用 Sideloadly 跑一遍第 4 步即可（会保留数据）。
- 同一 Apple ID 最多同时装 3 个自签名 App。

想彻底解决，需要 Apple 开发者账号（$99/年），可以出一年有效、可分享的正式包。
届时我可以把签名步骤也写进 CI，你点一下按钮就出正式 IPA。

---

## 方案 B：借一台 Mac 编译一次

任何装了 Xcode 15+ 的 Mac（朋友的、公司的、网吧的）都行：

1. 双击 `C3Pool.xcodeproj`
2. `Signing & Capabilities` → Team 选一个 Apple ID；Bundle Identifier 冲突就改成 `com.你的名字.c3pool`
3. 连上 iPhone，`⌘R` 直接装到手机（比方案 A 第 4 步还简单，不用 Sideloadly）
4. 或者只要 IPA：终端进工程目录跑 `./build_ipa.sh`

---

## 方案 C：不推荐

把工程降到 iOS 15 + 装 Xcode 13.2.1 在本机编译。
看似省事，实际 17 GB 空间和 4 GB 内存都不够，装到一半会卡住，还要清理出至少 40 GB。
除非你能外接一块 128 GB 硬盘并把 Xcode 装在上面（可行但折腾），否则别走这条。

---

## 本轮我改了什么

| 文件 | 作用 |
|---|---|
| `C3Pool.xcodeproj/xcshareddata/xcschemes/C3Pool.xcscheme` | **新增共享 scheme**。原来这份放错了位置（在 `project.xcworkspace/` 下），命令行 `xcodebuild -scheme C3Pool` 会找不到 target —— 这是云构建必失败的一个坑，已修正 |
| `.github/workflows/build-ipa.yml` | GitHub Actions 自动编译 + 打 ipa + 上传产物 |
| `build_ipa.sh` | 任何有 Xcode 的 Mac 上一键出未签名 ipa |
| `.gitignore` | 避免把 build/ 产物提交进仓库 |

---

## 需要你确认两件事

1. **你的 iPhone 是什么型号、系统版本多少？** 工程现在是 iOS 16+。如果你手机是 iPhone 7 及更老（停在 iOS 15），我把 `NavigationStack` 换成 `NavigationView`、部署版本降到 15，改动约 10 处。
2. **愿不愿意注册 GitHub 账号？** 不愿意的话只能走方案 B 借电脑。
