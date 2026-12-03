// Copyright (c) 2026 Evgeniy Ivon. All rights reserved.

import Foundation

public enum ProviderLocator: ServiceLocatorProtocol {

    // MARK: - Properties
    private static let locator: Resolver = makeLocator()

    // MARK: - Public methods
    public static func resolve<Service>(_ type: Service.Type) -> Service {
        locator.resolve(type)
    }

}

extension ProviderLocator {

    static func makeLocator() -> Resolver {
        guard NSClassFromString("Dummy") == nil else {
            return ServiceResolver()
        }
        let shared = ServiceResolver()
            .register(PreferencesProviderProtocol.self) { _ in
                PreferencesProvider(
                    userDefaultsService: ServiceLocator.resolve(UserDefaultsServiceProtocol.self),
                    processService: ServiceLocator.resolve(ProcessServiceProtocol.self),
                    loginItemService: ServiceLocator.resolve(LoginItemServiceProtocol.self)
                )
            }
            .register(TimerSchedulerProtocol.self) { _ in
                ServiceLocator.resolve(TimerSchedulerProtocol.self)
            }
            .register(HotKeyServiceProtocol.self) { _ in
                ServiceLocator.resolve(HotKeyServiceProtocol.self)
            }
            .register(XcodeProviderProtocol.self) { resolver in
                XcodeProvider(
                    xcodeAppService: ServiceLocator.resolve(XcodeAppServiceProtocol.self),
                    preferencesProvider: resolver.resolve(PreferencesProviderProtocol.self)
                )
            }
            .register(DevicesProviderProtocol.self) { _ in
                DevicesProvider(
                    simulatorService: ServiceLocator.resolve(SimulatorServiceProtocol.self),
                    deviceService: ServiceLocator.resolve(DeviceServiceProtocol.self),
                    xcodeAppService: ServiceLocator.resolve(XcodeAppServiceProtocol.self)
                )
            }
        // Keep the existing defaults store for the original entry so its project and selections survive the upgrade.
        let defaults = ServiceLocator.resolve(UserDefaultsServiceProtocol.self)
        let entryID = defaults.getModel(with: UUID.self, by: .primaryEntryID) ?? UUID()
        defaults.saveModel(entryID, by: .primaryEntryID)
        return projectServices(shared: shared, defaults: defaults, entryID: entryID)
    }

    static func projectServices(shared: ServiceResolver, defaults: UserDefaultsServiceProtocol, entryID: UUID) -> Resolver {
        shared
            .register(ProjectProviderProtocol.self) { resolver in
                ProjectProvider(
                    entryID: entryID,
                    xcodeBuildService: ServiceLocator.resolve(XcodeBuildServiceProtocol.self),
                    xcodeAppService: ServiceLocator.resolve(XcodeAppServiceProtocol.self),
                    userDefaultsService: defaults,
                    preferencesProvider: resolver.resolve(PreferencesProviderProtocol.self)
                )
            }
            .register(RunProviderProtocol.self) { resolver in
                RunProvider(
                    processService: ServiceLocator.resolve(ProcessServiceProtocol.self),
                    simulatorService: ServiceLocator.resolve(SimulatorServiceProtocol.self),
                    deviceService: ServiceLocator.resolve(DeviceServiceProtocol.self),
                    xcodeAppService: ServiceLocator.resolve(XcodeAppServiceProtocol.self),
                    preferencesProvider: resolver.resolve(PreferencesProviderProtocol.self)
                )
            }
            .register(BuildProviderProtocol.self) { resolver in
                BuildProvider(
                    xcodeBuildService: ServiceLocator.resolve(XcodeBuildServiceProtocol.self),
                    userDefaultsService: defaults,
                    userNotificationsService: ServiceLocator.resolve(UserNotificationsServiceProtocol.self),
                    soundService: ServiceLocator.resolve(SoundServiceProtocol.self),
                    runProvider: resolver.resolve(RunProviderProtocol.self),
                    preferencesProvider: resolver.resolve(PreferencesProviderProtocol.self),
                    appStateRepository: RepositoryLocator.resolve(AppStateRepository.self)
                )
            }
    }

}
