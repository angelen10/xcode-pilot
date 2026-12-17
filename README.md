# Xcode Pilot

**English** · [Русский](README.ru.md) · [简体中文](README.zh-CN.md)

A macOS menu bar app for building and running Xcode projects without keeping Xcode open.
Everything goes through `xcodebuild`, `simctl` and `devicectl`, so Xcode.app can stay closed.

This [fork](https://github.com/angelen10/xcode-pilot) adds multiple project profiles,
per-profile build caches and a CLI for terminals and coding agents. Start a run from a
script and follow it in the menu bar, even with the panel closed.

[Install locally](#install-locally) · [CLI guide](#command-line) · [Upstream project](https://github.com/ivoneug/xcode-pilot) · [Upstream tour](https://pilot.ivon.dev)

## Install locally

You'll need macOS 14 or later, Xcode 26 and permission to write to `/Applications`.
The local installer targets Apple silicon. Quit any running copy before updating.

```bash
brew install xcodegen swiftgen swiftlint
git clone https://github.com/angelen10/xcode-pilot.git
cd xcode-pilot
./Scripts/install-local.sh
open /Applications/XcodePilot.app
```

The [installer](Scripts/install-local.sh) replaces `/Applications/XcodePilot.app` with an
ad-hoc signed Debug build and installs the CLI at `~/.local/bin/xcodepilot`.
To update an existing checkout, run the installer again after pulling changes.

## Project profiles

Open the menu bar panel, choose a project or workspace, then select a scheme, configuration
and destination. Each entry is a **profile**. Add the same workspace twice to keep two
simulators ready, or mix projects in one panel.

- Reorder entries, assign emoji and check each profile's status in the menu bar.
- Check the repository directory and Git branch before running. Collapse the details
  or detach the panel and pin the window above other apps. The window adapts to its content.
- Choose an application icon in Settings.

Each profile keeps its own incremental builds in
`~/Library/Developer/Xcode/DerivedData/XcodePilot-<UUID>`. The UUID survives restarts.
Two entries for the same workspace have separate caches, so the first build on each can take longer.

## Command line

The CLI starts Xcode Pilot if needed and sends commands to the same profiles you use in
the panel. Only profiles with a project, scheme and destination appear in `list`.
If a script or coding agent calls `xcodebuild` directly, its progress won't appear in Xcode Pilot.

```bash
export PATH="$HOME/.local/bin:$PATH"
xcodepilot list --json
```

Copy a profile's `id` from the output. Use the UUID when several entries share a name.

```bash
PROFILE="replace-with-profile-uuid"
xcodepilot run --profile "$PROFILE" --background
xcodepilot status --profile "$PROFILE"
xcodepilot logs --profile "$PROFILE" --follow
```

`--background` returns as soon as the app accepts the request. Without it, `build` waits
for compilation to finish and `run` waits for launch. Use Ctrl-C to leave a log stream.

| Task | Command |
| --- | --- |
| Build without launching | `xcodepilot build --profile "$PROFILE"` |
| Follow the app console after launch | `xcodepilot logs --profile "$PROFILE" --console --follow` |
| Cancel a build or stop the app | `xcodepilot stop --profile "$PROFILE"` |
| Select by scheme and device | `xcodepilot run --project "MyApp" --device "iPhone Duo"` |

For coding agents, match the workspace path, scheme and device in `list --json` before
starting a task. Save the `task` ID returned by a background run and compare it with
`status` when polling. Check both `build` and `run` because installation follows compilation.

### Run one build on two simulators

Choose two profiles for the same project, scheme and configuration. Their simulators
must have different device IDs and matching platforms and architectures.

```bash
SOURCE="replace-with-source-uuid"
TARGET="replace-with-target-uuid"
xcodepilot run --profile "$SOURCE" &&
  xcodepilot run --profile "$TARGET" --reuse-from "$SOURCE"
```

The second command installs and launches the source app without rebuilding it.
The source profile must still have a successful run with unchanged settings and an
available app bundle. A build alone is insufficient. After editing code, run the source
again to pick up the changes.

## Features

- **Project picker**: `.xcodeproj`, `.xcworkspace` or a Swift package (a folder with `Package.swift`).
  Recent projects are remembered, and projects Xcode has opened recently are picked up from DerivedData.
- **Scheme, run destination and configuration**, just like in Xcode's toolbar. Devices come from
  `xcodebuild -showdestinations`, so the list only shows what the scheme can actually run on.
- **Build / Run / Stop / Test / Clean / Archive**. Run builds, installs and launches the app on a
  simulator (booting it if needed), a connected device or the Mac, and stays attached to it:
  `print` output goes to the Console tab.
- **Console filter** works like Xcode's: Return turns the typed text into a token, lines with any
  (or all) of the tokens are shown and highlighted, a token that starts with a minus hides lines.
- **Errors and warnings right in the panel**: file and line, the code snippet from the compiler,
  an errors/warnings filter. Copy any issue (as `file:line:col: error: …`) or all of them at once,
  or open it at the right line in Xcode, VS Code, Cursor or Zed. After the build the list is
  reconciled with the `.xcresult`, so nothing gets lost or duplicated.
- **Build log**, short (tasks, diagnostics, result) or full, with search (⌘F).
- **Archives** go where Xcode puts them and show up in the Organizer right away. From the panel an
  archive can be opened in the Organizer, exported (App Store Connect, Ad Hoc, Development,
  Enterprise, Developer ID) or uploaded to App Store Connect.
- **Organizer and Devices and Simulators** open from buttons in the panel and in the icon menu.
  For everyday use there is also a Devices tab: simulators (boot, shut down, show) and connected
  devices, any of which can be picked as the run destination.
- **The menu bar icon shows what's going on**: a progress ring while building (estimated from the
  duration of the previous identical build), build time next to the icon, a green badge on success,
  a red badge with the error count on failure, and separate states for installing and for a running
  app. Right-click opens a menu with the main actions and project, scheme and device pickers.
- **Global shortcuts**: ⌃⌥⌘R to run, ⌃⌥⌘B to build, ⌃⌥⌘. to stop, ⌃⌥⌘X to show or hide the panel.
  Inside the panel the usual ⌘R, ⌘B, ⌘., ⌘U and ⇧⌘K work.
- A notification when a build finishes while the panel is closed; sounds; launch at login; Xcode
  version selection when several are installed; the panel can be detached into a separate window.

## Building for development

You need Xcode 26, [XcodeGen](https://github.com/yonaskolb/XcodeGen), [SwiftGen](https://github.com/SwiftGen/SwiftGen)
and [SwiftLint](https://github.com/realm/SwiftLint) (`brew install xcodegen swiftgen swiftlint`).

```bash
(cd Scripts && ./generateProject.sh)
```

Then open `XcodePilot.xcodeproj` and run the `XcodePilot` scheme. The development team is set in
`Scripts/project.env` (`DEVELOPMENT_TEAM_ID`).

### Release build

`Scripts/release.sh` archives the app in Release, signs it with the team's Developer ID, notarizes and
staples it and packs it into `build/release/XcodePilot.dmg`. It needs the team's "Developer ID Application"
certificate in the keychain and a notarytool keychain profile, created once:

```bash
xcrun notarytool store-credentials xcode-pilot-notary --apple-id <Apple ID> --team-id <team ID>
```

## Permissions

- **Accessibility**: only for the Organizer and Devices and Simulators buttons. Xcode has no URL
  scheme or AppleScript command for these windows, so the app presses their items in Xcode's
  Window menu.
- **Notifications**: requested with the first build-finished notification.

## Limitations

- A busy profile rejects another CLI build or run. Use a separate profile for parallel work.
- Packages with macros and plugins that were never trusted in Xcode won't build with xcodebuild;
  for those, settings have a "Skip macro and plugin validation" option.
- Running on Mac as "Designed for iPad" isn't supported; such destinations are hidden.
- Build progress is an estimate based on the last successful build of the same scheme: xcodebuild
  doesn't report the total number of tasks.

## Architecture

View → ViewModel → Provider → Core Service layers, DI through locators, a generated project and
SwiftGen resources. Details are in [CLAUDE.md](CLAUDE.md) (in Russian).

## License

Xcode Pilot is released under the [MIT License](LICENSE).
