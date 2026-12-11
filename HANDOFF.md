# Solem 交接说明（2026-12-11）

## 当前状态
- PR #4（draft）：`devin/1797017112-native-pomodoro` 分支，CI build+analyze 已绿。
- 主页：四主题 Metal shader、进度环、15/25/45/60 focus 时长 preset chips（仅 idle 显示）、reset 确认 alert、skip menu、完成 toast、本地通知、防息屏。
- Settings：**处于实验中间态**——当前是 bento 磁贴布局（控制中心式），未经用户认可。

## 用户已拍板的方向（重要）
用户选择了 **Opal 路线（A）**：设置页保持列表骨架，但做主题沉浸式视觉 + 圆形图标行 + 强分组节奏（参考 validation/mobbin-round2.jpg 图16-18 Opal、图8 TIDE、图14 Interval Timer）。bento 磁贴方案需回退或重构。
`SettingsView.swift` 的概念备份在 git 历史中；概念A（社论式）代码见提交前 `/tmp` 备份已丢失，但用户否掉了它，无需恢复。

## 用户明确要求（原话要点）
- 视觉风格不必遵守系统范式，控件行为用官方、视觉可以大胆。
- 重做必须参照 Mobbin 优秀截图，不能凭空发明。
- 主页心智：用户来是承诺一段 focus，不要三模式切换；时长预设可放主页（Forest/TIDE/Life Reset 都这么做）。
- 不要抄 Opal 的大数字显示模块。
- 字体用苹果系统字体；玻璃用官方 `.glassEffect`/`.buttonStyle(.glass)`。

## 验证环境
- iPhone 17 模拟器 iOS 26.5，UDID `EDD9B083-63F1-44E6-9A7B-0A6964CC2561`
- 构建：`xcodegen generate && xcodebuild -project Solem.xcodeproj -scheme Solem -destination 'platform=iOS Simulator,id=<udid>' build CODE_SIGNING_ALLOWED=NO`
- 注入状态：`xcrun simctl spawn <udid> defaults write com.alexj11324.solem <key> -data <hex-json>`；Date 需减 978307200
- 截图证据在 `validation/`（mobbin 参考、概念稿、主题矩阵、a11y）

## 已知待办
- Settings 按 Opal 路线重做（列表+沉浸主题+图标行+分组节奏）
- 时长 sheet 目前只有 focus 入口（slider 按钮），bento 回退后需恢复各行入口
- 死代码清理：durationRow/preferenceRow/rowDivider/部分 DurationField cases
- PR 截图需更新为最终版；issue #1/#2/#3 由 PR close
