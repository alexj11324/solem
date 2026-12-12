# Solem 交接说明（2026-12-12）

## 当前状态

- PR #4（draft）：`devin/1797017112-native-pomodoro` → `main`。
- 当前 GitHub CI 的 build + analyze、GitGuardian 和 Devin Review 均通过。
- App 是原生 SwiftUI + Metal Pomodoro / focus timer，支持 iPhone 和 iPad 横竖屏。
- 主要功能：5–180 分钟或 ∞ 正计时、40 格倒计时进度、Give Up 二次确认、短/长休息、自动开始设置、本地通知、防息屏、WidgetKit 小组件、Live Activity / Dynamic Island、统计柱状图、成就徽章、分享卡、RevenueCat Solem Pro。
- 主题：Amber Sun、Dusk 和 30 个 Paper Shaders 主题，主题球同步到中号组件和灵动岛；系统开启 Reduce Motion 时使用静帧。

## 已上传的营销素材

- `marketing/app-store/iPhone-6.9/`：6 张 iPhone 6.9 英寸 App Store 截图。
- `marketing/app-store/iPad-13/`：6 张 13 英寸 iPad App Store 截图。
- `marketing/app-store/iPhone-6.9-overview.jpg`：iPhone 截图总览拼图。
- `marketing/video/Solem-App-Store.mp4`：最终宣传片，41.5 秒、1920 × 1080、30 fps、H.264 + AAC，片尾含 Solem 与 Apple 官方 Download on the App Store 徽章。
- 宣传片源工程没有进入旧 session 的仓库提交；当前仓库保存最终成片和商店截图。若需重剪，优先使用最终成片、PR 中的验证素材和重新录制的产品画面。

## 验证环境

- 构建：`xcodegen generate && xcodebuild -project Solem.xcodeproj -scheme Solem -destination 'platform=iOS Simulator,name=iPhone 17' build`。
- 也可用仓库 blueprint 的命令：`xcodebuild -project Solem.xcodeproj -scheme Solem -destination 'generic/platform=iOS Simulator' -configuration Debug build`。
- 主 App bundle ID：`com.alexjiang.Solem`；真机和小组件需要同一个 App Group：`group.com.alexj11324.solem`。
- RevenueCat：把 `REVENUECAT_APPLE_KEY` 放进未跟踪的 `Purchases.local.xcconfig`。Debug 和 Release 默认使用 Apple 商品目录；缺少本地 SDK 配置时隐藏购买入口。

## 已验证

- iPhone 17 模拟器：主题选择、调时、倒计时、休息、重启恢复、统计周期、选择与清除、空时段、深色模式和辅助字号。
- 13 英寸 iPad Pro 模拟器：横屏计时、调时和设置。
- Swift 日期分组校验：跨午夜、整点、跨年、闰日和夏令时。
- 签名 Debug 构建可读取 Apple 商品：年付 $17.99、月付 $2.99、终身 $19.99。
- GitHub CI：build + analyze 通过。

## 待验证 / 待办

- 真机验证：购买、取消、恢复有效权益、功耗、屏外 GPU 占用、通知和 Live Activity 行为。
- AlarmKit 与正式 App Store 元数据仍需最终确认。
- 部分 iPad 细节和 iPhone Duo 适配未验证。
- PR #4 仍是 draft；不要假设它已经合并。
