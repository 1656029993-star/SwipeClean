# 轻扫相册（SwipeClean）— iPhone 上滑照片清理工具

专为 iPhone 打造的轻量原生照片清理 App（SwiftUI + PhotoKit）。所有照片均在手机本地处理，不联网、不上传。

## 核心功能

- **四方向手势清理**
  - **上滑（↑）**：加入待删清单（浏览时不逐张弹窗，丝滑连滑）
  - **左滑（←）**：保留并看下一张（贴合 iPhone 系统相册习惯）
  - **右滑（→）**：回看上一张
  - **下滑（↓）**：收藏 ♥ 并保留看下一张
- **首次启动手势引导**：刚安装打开会自动弹出四方向手势说明，之后可随时点击右上角 `?` 重看。
- **一次性批量删除**：点击右上角「待删清单」可逐张检查/恢复误删项，最后点击「一次性删除」，iOS **仅弹出一次系统确认框**，统一移入系统相册的「最近删除」（30 天内可找回）。
- **撤销误操作**：随时点击底部「撤销」撤回上一步删除、跳过或收藏。
- **多维度筛选**：支持按月份、用户相册，以及「屏幕截图 / 大体积视频 / 连拍照片 / 已收藏」分类清理。
- **实时释放统计**：实时显示每张照片/视频体积、待删总大小及已清理释放空间。

---

## 没有 Mac 如何打包并安装到 iPhone？（Windows 适用）

本工程同时内置了 **Codemagic**（`codemagic.yaml`，**推荐、免费不排队**）和 **GitHub Actions**（`.github/workflows/build-ipa.yml`）两套云端 macOS 自动打包脚本，全程免费且不需要购买 Apple 开发者账号。

### 第一步：用 Codemagic 免费云端生成 `.ipa`（推荐，约 2 分钟）

1. 打开 [Codemagic](https://codemagic.io/)，直接选择 **Sign up / Log in with GitHub** 登录（免费账号每月送 500 分钟 macOS M2 构建，无需绑卡）。
2. 点击 **Add application** → 选择 **GitHub** → 选中 `SwipeClean` 仓库 → 项目类型选 **iOS App** → 点击 **Finish: Add application**。
3. 进入应用页面后点击 **Start new build**（分支选 `main`，工作流选 **Build Unsigned iOS IPA**），等待约 2 分钟编译完成。
4. 构建变绿后，直接点击右侧 **Artifacts** 里的 **`SwipeClean-unsigned.ipa`** 下载到电脑。

> **备选方式（GitHub Actions）**：也可以在仓库的 **Actions → Build Unsigned iOS IPA → Run workflow** 触发打包，跑完后在底部 **Artifacts** 下载 `SwipeClean-iOS-IPA.zip` 并解压得到 `SwipeClean-unsigned.ipa`。

### 第二步：用 Windows 侧载安装到 iPhone（推荐 Sideloadly）

1. 在 Windows 电脑安装：
   - 官网版 **iTunes** 和 **iCloud**（注意：需从 Apple 官网下载传统安装包，不要用 Microsoft Store 版）
   - **[Sideloadly](https://sideloadly.io/)**（免费、支持 Windows，用普通 Apple ID 自签名安装）
2. 用数据线将 iPhone 连接电脑，并在手机上点「信任此电脑」。
3. 打开 Sideloadly：
   - 将下载的 `SwipeClean-unsigned.ipa` 拖进左侧 IPA 图标；
   - 在 `Apple Account` 栏输入你的普通 Apple ID；
   - 点击 **Start**，按提示输入密码和双重认证验证码，等待进度条显示 `Done`。
4. 在 iPhone 上信任应用并开启开发者模式（首次侧载仅需操作一次）：
   - **信任描述文件**：打开 iPhone「设置」→「通用」→「VPN 与设备管理」→ 点你的 Apple ID → 点「信任」。
   - **开启开发者模式**（iOS 16+）：打开「设置」→「隐私与安全性」→ 滑到底部开启「开发者模式」并按提示重启手机。
5. 回到桌面打开 **轻扫相册**，授权访问相册即可开始上滑清理！

> **关于 7 天自动续签**：使用免费个人 Apple ID 自签名的 App 有效期为 7 天。Sideloadly 开启 Wi-Fi 自动刷新（Auto Refresh）后，只要手机和电脑在同一 Wi-Fi 下会自动续签；如果更想彻底脱离电脑，也可以改用 **[SideStore](https://sidestore.io/)** 在手机端定期刷新。

---

## 如果以后有 Mac + Xcode

在项目根目录执行：

```bash
brew install xcodegen
xcodegen generate
open SwipeClean.xcodeproj
```

在 Xcode 的 **Signing & Capabilities** 中选择你的 Apple ID 团队，连接 iPhone 后按 `Cmd + R` 即可直接运行安装。
