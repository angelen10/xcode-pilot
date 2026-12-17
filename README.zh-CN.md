# Xcode Pilot

[English](README.md) · [Русский](README.ru.md) · **简体中文**

Xcode Pilot 是一款 macOS 菜单栏应用，通过 `xcodebuild`、`simctl` 和 `devicectl` 构建、运行、测试和归档项目，无需一直打开 Xcode。

[这个分支](https://github.com/angelen10/xcode-pilot) 支持同时管理多个项目配置，每个配置都有独立的构建缓存。你可以从终端或通过编程助手发起任务，直接在菜单栏查看进度，需要排查问题时再打开面板查看日志。

[本地安装](#本地安装) · [命令行用法](#命令行用法) · [上游仓库](https://github.com/ivoneug/xcode-pilot) · [上游功能演示](https://pilot.ivon.dev)

## 本地安装

本地安装脚本面向 Apple 芯片 Mac，需要 macOS 14 或更高版本、Xcode 26 和 `/Applications` 的写入权限。以下命令使用 Homebrew 安装构建工具。

```bash
brew install xcodegen swiftgen swiftlint
git clone https://github.com/angelen10/xcode-pilot.git
cd xcode-pilot
./Scripts/install-local.sh
open /Applications/XcodePilot.app
```

[安装脚本](Scripts/install-local.sh) 会用临时签名的 Debug 版本替换 `/Applications/XcodePilot.app`，并将命令行工具安装到 `~/.local/bin/xcodepilot`。更新时先退出旧版，在本地仓库拉取最新代码后重新执行安装脚本。

## 项目配置

从菜单栏打开面板，选择项目或工作区，再选好 Scheme、构建配置和目标设备。面板中的每个条目对应一个独立配置（Profile）。例如，想同时检查两种屏幕尺寸，可以添加两次同一个工作区，分别选择不同的模拟器。

可以手动调整条目顺序，用表情符号区分各个配置，在菜单栏分别查看状态。运行前可核对仓库目录和 Git 分支。面板支持折叠详情，也可以拆成独立窗口并置顶，窗口高度随内容调整。应用图标可在设置中切换。

每个配置的增量构建缓存位于 `~/Library/Developer/Xcode/DerivedData/XcodePilot-<UUID>`。重启应用后 UUID 保持不变。同一工作区的不同配置也各有独立缓存，因此每个配置首次构建都可能较慢。

## 命令行用法

CLI 会在需要时启动 Xcode Pilot。先列出已选好项目、Scheme 和目标设备的配置。

```bash
export PATH="$HOME/.local/bin:$PATH"
xcodepilot list --json
```

将下面的占位符替换为输出中目标配置的 `id`。同名配置可通过 UUID 精确区分。

```bash
PROFILE="替换为配置的 UUID"
xcodepilot run --profile "$PROFILE" --background
xcodepilot status --profile "$PROFILE"
xcodepilot logs --profile "$PROFILE" --follow
```

带上 `--background` 后，应用接受任务时命令就会返回。省略该参数时，`build` 等待构建完成，`run` 等待应用启动。按 Ctrl-C 可退出日志跟踪，任务会继续执行。

| 操作 | 命令 |
| --- | --- |
| 只构建 | `xcodepilot build --profile "$PROFILE"` |
| 启动后跟踪应用控制台 | `xcodepilot logs --profile "$PROFILE" --console --follow` |
| 取消构建或停止应用 | `xcodepilot stop --profile "$PROFILE"` |
| 按 Scheme 和设备名运行 | `xcodepilot run --project "MyApp" --device "iPhone Duo"` |

### 在编程助手中使用

可以将下面这段话发给编程助手，或写入业务仓库的 `AGENTS.md`。

> 构建和运行时使用 `~/.local/bin/xcodepilot`。先执行 `list --json`，按工作区路径、Scheme 和设备名匹配配置，再用 `--profile` 指定对应 UUID。后台运行时记录返回的 `task`，轮询 `status` 时核对任务 ID。构建成功后还需检查 `run` 状态，确认应用已启动。失败时用 `logs` 查看原因。

直接调用 `xcodebuild` 启动的外部任务不会出现在 Xcode Pilot 面板中。

### 一次构建，在两台模拟器上运行

选择同一项目下 Scheme 和构建配置相同的两个条目。两台模拟器的设备 ID 必须不同，平台和架构必须一致。

```bash
SOURCE="替换为源配置的 UUID"
TARGET="替换为目标配置的 UUID"
xcodepilot run --profile "$SOURCE" &&
  xcodepilot run --profile "$TARGET" --reuse-from "$SOURCE"
```

第二条命令直接在目标模拟器上安装并启动源配置生成的应用，跳过重新构建。源配置必须保留成功运行的记录，配置未变且应用包仍然存在。仅执行 `build` 无法复用。修改代码后，请先重新运行源配置，以免复用旧版本。

## 面板功能

- **项目选择**支持 `.xcodeproj`、`.xcworkspace` 和包含 `Package.swift` 的 Swift 包目录。应用会记住最近使用的项目，也会从 DerivedData 查找 Xcode 最近打开的项目。
- **构建与运行**支持构建、运行、停止、测试、清理和归档。可选设备来自 `xcodebuild -showdestinations`。运行时可自动启动模拟器，也可在真机或 Mac 上启动应用。
- **控制台**显示应用的 `print` 输出。输入关键词后按回车，可按任一或全部关键词筛选并高亮匹配行。以减号开头的关键词用于排除匹配行。
- **日志与诊断**支持精简或完整日志，按 ⌘F 搜索。构建结束后会结合 `.xcresult` 汇总错误和警告。可复制诊断信息，或在 Xcode、VS Code、Cursor、Zed 中定位到对应代码行。
- **归档与导出**支持在 Organizer 中查看归档，导出 App Store Connect、Ad Hoc、Development、Enterprise 或 Developer ID 版本，也可上传至 App Store Connect。
- **设备管理**支持启动、关闭和显示模拟器，查看已连接的设备并选择运行目标。面板和菜单均可打开 Xcode 的 Organizer 和 Devices and Simulators。
- **菜单栏**显示预计进度、耗时、成功标记、错误数量以及安装和运行状态。右键菜单提供常用操作。设置中可选择 Xcode 版本、配置通知和提示音，以及开启登录时启动。

| 操作 | 全局快捷键 | 面板内快捷键 |
| --- | --- | --- |
| 运行 | ⌃⌥⌘R | ⌘R |
| 构建 | ⌃⌥⌘B | ⌘B |
| 停止 | ⌃⌥⌘. | ⌘. |
| 显示或隐藏面板 | ⌃⌥⌘X | — |
| 测试 | — | ⌘U |
| 清理 | — | ⇧⌘K |

## 开发与发布

安装前述构建工具后，在仓库根目录生成工程。

```bash
(cd Scripts && ./generateProject.sh)
```

打开生成的 `XcodePilot.xcodeproj`，运行 `XcodePilot` Scheme。开发团队由 `Scripts/project.env` 中的 `DEVELOPMENT_TEAM_ID` 指定。

发布版本需要钥匙串中的 Developer ID Application 证书。首次发布前，用自己的 Apple ID 和团队 ID 创建公证凭据。

```bash
xcrun notarytool store-credentials xcode-pilot-notary --apple-id "你的 Apple ID" --team-id "你的团队 ID"
./Scripts/release.sh
```

发布脚本会归档 Release 版本、签名、完成公证并附加公证票据，最终生成 `build/release/XcodePilot.dmg`。

## 权限与限制

打开 Organizer 和 Devices and Simulators 时，应用需要辅助功能权限来操作 Xcode 的窗口菜单。首次发送构建完成通知时会请求通知权限。

同一配置繁忙时会拒绝新的 CLI 构建或运行请求。并行工作请使用不同配置。由于 `xcodebuild` 不提供任务总数，进度根据历史构建耗时估算。

项目使用未经信任的宏或插件时，构建可能失败。确认来源可信后，可在设置中选择跳过宏和插件验证。当前不支持在 Mac 上以“专为 iPad 设计”模式运行应用。

## 架构与许可

项目采用 View → ViewModel → Provider → Core Service 分层，通过服务定位器注入依赖，使用 XcodeGen 生成工程、SwiftGen 生成资源访问代码。详见[俄文开发指南](CLAUDE.md)。

Xcode Pilot 采用 [MIT 许可证](LICENSE)。
