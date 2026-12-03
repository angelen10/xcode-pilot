// Copyright (c) 2026 Evgeniy Ivon. All rights reserved.

import AppKit
import Combine
import Foundation

/// State and actions of the menu bar item: the icon, the text next to it and the right-click menu
@MainActor
final class StatusBarViewModel: ObservableObject {

    // MARK: - Properties
    struct Indicator: Equatable {
        let icon: StatusIconState
        var title = String.empty
        var isTitleAlert = false
        var emoji: String?
    }

    @Published private(set) var indicators: [Indicator] = []
    private(set) var tooltip = CommonConstants.appName
    private let coordinator: RootCoordinator
    private var buildProvider: BuildProviderProtocol? { coordinator.activePanel?.buildProvider }
    private var runProvider: RunProviderProtocol? { coordinator.activePanel?.runProvider }
    private var projectProvider: ProjectProviderProtocol? { coordinator.activePanel?.projectProvider }

    var entries: [(id: String, panel: PanelViewModel)] { coordinator.entries }
    var activeEntryID: String? { coordinator.activeEntryID }

    func selectEntry(_ id: String) {
        coordinator.selectEntry(id)
    }
    private let preferencesProvider: PreferencesProviderProtocol
    private let xcodeProvider: XcodeProviderProtocol
    private let hotKeyService: HotKeyServiceProtocol
    private let timerScheduler: TimerSchedulerProtocol
    private let appStateRepository: AppStateRepository
    private var clockTimer: Timer?
    private var cancellables = Set<AnyCancellable>()

    // MARK: - Computed properties
    var recentProjects: [ProjectRef] {
        projectProvider?.recentProjects ?? []
    }

    var project: ProjectRef? {
        projectProvider?.project
    }

    var schemes: [String] {
        projectProvider?.info?.schemes ?? []
    }

    var scheme: String? {
        projectProvider?.scheme
    }

    var destinationGroups: [DestinationGroup] {
        guard let projectProvider else {
            return []
        }
        return DestinationGroup.make(from: projectProvider.destinations, recent: projectProvider.recentDestinations)
    }

    var destination: Destination? {
        projectProvider?.destination
    }

    var isBusy: Bool {
        buildProvider?.isBusy == true
    }

    var isAppRunning: Bool {
        runProvider?.run?.isActive == true
    }

    var canStart: Bool {
        projectProvider?.request != nil && isBusy == false
    }

    var canRun: Bool {
        canStart && projectProvider?.destination?.isRunnable == true
    }

    var lastArchive: ArchiveInfo? {
        buildProvider?.lastArchive
    }

    // MARK: - Init/Deinit
    init(
        coordinator: RootCoordinator,
        preferencesProvider: PreferencesProviderProtocol,
        xcodeProvider: XcodeProviderProtocol,
        hotKeyService: HotKeyServiceProtocol,
        timerScheduler: TimerSchedulerProtocol,
        appStateRepository: AppStateRepository
    ) {
        self.coordinator = coordinator
        self.preferencesProvider = preferencesProvider
        self.xcodeProvider = xcodeProvider
        self.hotKeyService = hotKeyService
        self.timerScheduler = timerScheduler
        self.appStateRepository = appStateRepository

        bindPublishers()
        refresh()
    }

    // MARK: - Internal methods
    func start(_ action: BuildAction) {
        guard action == .run ? canRun : canStart else {
            return
        }
        coordinator.activePanel?.start(action)
    }

    func stop() {
        coordinator.activePanel?.stop()
    }

    func select(_ project: ProjectRef) {
        projectProvider?.select(project)
    }

    func selectScheme(_ scheme: String) {
        projectProvider?.selectScheme(scheme)
    }

    func selectDestination(_ destination: Destination) {
        projectProvider?.selectDestination(destination)
    }

    func showPanel() {
        appStateRepository.panelRequests.send(.show)
    }

    func openInXcode() {
        guard let project else {
            return
        }
        xcodeProvider.open(project)
    }

    func show(_ window: XcodeWindow) {
        Task { [xcodeProvider] in
            do {
                try await xcodeProvider.show(window)
            } catch {
                await MainActor.run {
                    let alert = NSAlert()
                    alert.messageText = error.localizedDescription
                    alert.runModal()
                }
            }
        }
    }

    func showLastArchiveInOrganizer() {
        guard let lastArchive else {
            return
        }
        xcodeProvider.showInOrganizer(lastArchive)
    }

    func quit() {
        NSApplication.shared.terminate(nil)
    }

    // MARK: - Private methods
    private func bindPublishers() {
        let entryChanges = Publishers.Merge3(
            coordinator.$additionalPanels.map { _ in () },
            coordinator.$primaryRemoved.map { _ in () },
            coordinator.$activeEntryID.map { _ in () }
        )
        .receive(on: DispatchQueue.main)
        .map { [weak coordinator] _ -> AnyPublisher<Void, Never> in
            let changes = coordinator?.entries.flatMap { entry in
                [entry.panel.buildProvider.publisher, entry.panel.runProvider.publisher, entry.panel.projectProvider.publisher]
            } ?? []
            return Publishers.MergeMany(changes).prepend(()).eraseToAnyPublisher()
        }
        .switchToLatest()

        Publishers.Merge4(
            entryChanges,
            preferencesProvider.publisher.map { _ in () },
            coordinator.$projectEmojis.map { _ in () },
            coordinator.$entryOrder.map { _ in () }
        )
        .receive(on: DispatchQueue.main)
        .throttle(for: Constants.refreshThrottle, scheduler: DispatchQueue.main, latest: true)
        .sink(receiveValue: { [weak self] in
            self?.refresh()
        })
        .store(in: &cancellables)

        preferencesProvider.publisher
            .map(\.usesGlobalHotKeys)
            .removeDuplicates()
            .receive(on: DispatchQueue.main)
            .sink(receiveValue: { [weak self] isEnabled in
                self?.registerHotKeys(isEnabled)
            })
            .store(in: &cancellables)
    }

    private func registerHotKeys(_ isEnabled: Bool) {
        hotKeyService.unregisterAll()
        guard isEnabled else {
            return
        }
        hotKeyService.register(.build) { [weak self] in
            self?.start(.build)
        }
        hotKeyService.register(.run) { [weak self] in
            self?.start(.run)
        }
        hotKeyService.register(.stop) { [weak self] in
            self?.stop()
        }
        hotKeyService.register(.togglePanel) { [weak self] in
            self?.appStateRepository.panelRequests.send(.toggle)
        }
    }

    private func refresh() {
        let preferences = preferencesProvider.preferences
        var lines = [CommonConstants.appName]
        var needsClock = false
        let states = entries.map { entry in
            let panel = entry.panel
            let activity = panel.buildProvider.activity
            let run = panel.runProvider.run
            let showsBadge = activity.map {
                $0.status == .succeeded && (preferences.successBadgeDuration <= .zero
                    || Date().timeIntervalSince($0.finishedAt ?? Date()) < preferences.successBadgeDuration)
            } ?? false
            let icon = makeIcon(activity: activity, run: run, showsBadge: showsBadge)
            var indicator = Indicator(icon: icon, title: statusTitle(for: icon))
            indicator.emoji = coordinator.projectEmojis[entry.id]
            if let activity, activity.isRunning {
                needsClock = true
                if preferences.showsElapsedTime {
                    indicator.title = activity.duration.readableDuration
                }
            } else if let activity, case .failed = icon, preferences.showsIssueCount, activity.errorCount > .zero {
                indicator.title = "\(activity.errorCount)"
                indicator.isTitleAlert = true
            }
            needsClock = needsClock || (showsBadge && preferences.successBadgeDuration > .zero)
            lines.append(contentsOf: makeTooltip(projectProvider: panel.projectProvider, activity: activity, run: run))
            return indicator
        }
        tooltip = lines.joined(separator: String.lineBreak)
        indicators = states.isEmpty ? [Indicator(icon: .idle)] : states
        updateClock(isTicking: needsClock)
    }

    private func statusTitle(for icon: StatusIconState) -> String {
        switch icon {
        case .idle:
            return Localizations.Activity.ready
        case .working(let work, _):
            return work == .install ? Localizations.Menu.Indicator.launching : Localizations.Menu.Indicator.working
        case .running:
            return Localizations.Menu.Indicator.running
        case .succeeded:
            return Localizations.Menu.Indicator.done
        case .failed:
            return Localizations.Menu.Indicator.failed
        }
    }

    private func makeIcon(activity: BuildActivity?, run: AppRun?, showsBadge: Bool) -> StatusIconState {
        if let activity, activity.isRunning {
            return .working(work(for: activity.action), progress: activity.estimatedProgress)
        }
        if let run, run.isActive {
            return run.isPreparing ? .working(.install, progress: nil) : .running
        }
        if case .failed = run?.state {
            return .failed
        }
        guard let activity else {
            return .idle
        }
        switch activity.status {
        case .failed:
            return .failed
        case .succeeded:
            return showsBadge ? .succeeded : .idle
        case .running, .cancelled:
            return .idle
        }
    }

    private func work(for action: BuildAction) -> StatusIconState.Work {
        switch action {
        case .build, .run:
            return .build
        case .test:
            return .test
        case .clean:
            return .clean
        case .archive:
            return .archive
        case .export:
            return .export
        }
    }

    private func makeTooltip(projectProvider: ProjectProviderProtocol, activity: BuildActivity?, run: AppRun?) -> [String] {
        var lines: [String] = []
        if let project = projectProvider.project {
            let selection = [project.name, projectProvider.scheme, projectProvider.destination?.displayName]
            lines.append(selection.compactMap { $0 }.joined(separator: " · "))
        }
        if let activity {
            var line = activity.title
            if let step = activity.step, activity.isRunning {
                line += ": \(step)"
            }
            lines.append(line)
        }
        if let run, run.isActive {
            lines.append(run.stateDescription)
        }
        return lines
    }

    /// Ticks once a second while something runs, for the elapsed time and the estimated progress
    private func updateClock(isTicking: Bool) {
        guard isTicking else {
            clockTimer?.invalidate()
            clockTimer = nil
            return
        }
        guard clockTimer == nil else {
            return
        }
        clockTimer = timerScheduler.makeTimer(timeInterval: Constants.clockInterval, repeats: true) { [weak self] in
            self?.refresh()
        }
    }

}

private enum Constants {
    static let refreshThrottle: DispatchQueue.SchedulerTimeType.Stride = .milliseconds(150)
    static let clockInterval: TimeInterval = 1
}
