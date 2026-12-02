// Copyright (c) 2026 Evgeniy Ivon. All rights reserved.

import Combine
import Foundation

enum PanelViewModelFactory {

    @MainActor
    static func buildEntry(id: UUID, navigation: CurrentValueSubject<RootCoordinator.NavigationEvent?, Never>) -> PanelViewModel {
        let suite = UserDefaults(suiteName: "xp.entry." + id.uuidString) ?? .standard
        let preferences = ProviderLocator.resolve(PreferencesProviderProtocol.self)
        let shared = ServiceResolver().register(PreferencesProviderProtocol.self, instance: preferences)
        let services = ProviderLocator.projectServices(shared: shared, defaults: UserDefaultsService(with: suite), entryID: id)
        return PanelViewModel(
            navigation: navigation,
            projectProvider: services.resolve(ProjectProviderProtocol.self),
            buildProvider: services.resolve(BuildProviderProtocol.self),
            runProvider: services.resolve(RunProviderProtocol.self),
            preferencesProvider: preferences,
            xcodeProvider: ProviderLocator.resolve(XcodeProviderProtocol.self)
        )
    }

    // MARK: - Public methods
    @MainActor
    static func build(with navigation: CurrentValueSubject<RootCoordinator.NavigationEvent?, Never>) -> PanelViewModel {
        @Dependency
        var projectProvider: ProjectProviderProtocol
        @Dependency
        var buildProvider: BuildProviderProtocol
        @Dependency
        var runProvider: RunProviderProtocol
        @Dependency
        var preferencesProvider: PreferencesProviderProtocol
        @Dependency
        var xcodeProvider: XcodeProviderProtocol

        return PanelViewModel(
            navigation: navigation,
            projectProvider: projectProvider,
            buildProvider: buildProvider,
            runProvider: runProvider,
            preferencesProvider: preferencesProvider,
            xcodeProvider: xcodeProvider
        )
    }

}
