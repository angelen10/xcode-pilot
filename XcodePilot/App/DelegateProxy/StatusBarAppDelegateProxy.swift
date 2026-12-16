// Copyright (c) 2026 Evgeniy Ivon. All rights reserved.

import AppKit
import Combine

/// Puts the app into the menu bar
final class StatusBarAppDelegateProxy: NSObject {

    // MARK: - Property wrappers
    @RepositoryDependency private var appStateRepository: AppStateRepository
    @Dependency private var timerScheduler: TimerSchedulerProtocol
    @Dependency private var buildProvider: BuildProviderProtocol
    @Dependency private var runProvider: RunProviderProtocol
    @Dependency private var preferencesProvider: PreferencesProviderProtocol

    // MARK: - Properties
    private var controller: StatusBarController?
    private var commands: PanelCommands?
    private var iconSubscription: AnyCancellable?

    private func applyIcon(_ icon: ApplicationIcon, updatesFinder: Bool) {
        let image = icon.asset?.nsImage
        NSApp.applicationIconImage = image
        let bundlePath = Bundle.main.bundleURL.resolvingSymlinksInPath().path
        guard updatesFinder, bundlePath == "/Applications/XcodePilot.app" else {
            return
        }
        if NSWorkspace.shared.setIcon(image, forFile: bundlePath, options: []) == false {
            NSLog("Could not update the Finder icon for %@", bundlePath)
        }
    }

}

// MARK: - NSApplicationDelegate
extension StatusBarAppDelegateProxy: NSApplicationDelegate {

    func applicationDidFinishLaunching(_ notification: Notification) {
        // The unit tests are hosted by the app, they get no menu bar item, shortcuts or providers
        guard AppInfo.isRunningTests == false else {
            return
        }
        let coordinator = RootCoordinator()
        commands = PanelCommands(coordinator: coordinator)
        let initialIcon = preferencesProvider.preferences.applicationIcon
        applyIcon(initialIcon, updatesFinder: initialIcon != .original)
        iconSubscription = preferencesProvider.publisher
            .map(\.applicationIcon)
            .removeDuplicates()
            .dropFirst()
            .receive(on: DispatchQueue.main)
            .sink { [weak self] icon in
                self?.applyIcon(icon, updatesFinder: true)
            }
        controller = StatusBarController(
            viewModel: StatusBarViewModelFactory.build(coordinator: coordinator),
            coordinator: coordinator,
            appStateRepository: appStateRepository,
            timerScheduler: timerScheduler
        )
    }

    func applicationWillTerminate(_ notification: Notification) {
        guard AppInfo.isRunningTests == false else {
            return
        }
        // Child processes outlive the app otherwise: xcodebuild keeps building, simctl stays attached
        buildProvider.cancel()
        Task { [runProvider] in
            await runProvider.stop()
        }
    }

}
