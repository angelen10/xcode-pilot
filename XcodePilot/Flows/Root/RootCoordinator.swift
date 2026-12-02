// Copyright (c) 2026 Evgeniy Ivon. All rights reserved.

import Combine
import SwiftUI

typealias IdentifiableObject = ObservableObject & Identifiable

@MainActor
final class RootCoordinator: IdentifiableObject {

    // MARK: - ViewModels
    @Published var panelViewModel: PanelViewModel
    @Published var devicesViewModel: DevicesViewModel
    @Published var settingsViewModel: SettingsViewModel?
    @Published var exportViewModel: ExportViewModel?

    @Published private(set) var additionalPanels: [PanelViewModel] = []
    @Published private(set) var primaryRemoved = false
    private var entryIDs: [UUID] = []
    private let defaults = ServiceLocator.resolve(UserDefaultsServiceProtocol.self)

    // MARK: - Properties
    /// Whether the panel lives in its own window rather than in the menu bar popover
    @Published private(set) var isDetached = false
    private let navigation = CurrentValueSubject<NavigationEvent?, Never>(nil)
    private var cancellables = Set<AnyCancellable>()

    // MARK: - Init/Deinit
    init() {
        panelViewModel = PanelViewModelFactory.build(with: navigation)
        devicesViewModel = DevicesViewModelFactory.build(with: navigation)

        primaryRemoved = defaults.getModel(with: Bool.self, by: .primaryRemoved) ?? false
        entryIDs = defaults.getModel(with: [UUID].self, by: .panelEntries) ?? []
        additionalPanels = entryIDs.map { PanelViewModelFactory.buildEntry(id: $0, navigation: navigation) }
        bindPublishers()
    }

    // MARK: - Internal methods
    func addEntry() {
        guard let url = ProjectOpenPanel.run() else {
            return
        }
        guard let project = ProjectRef.resolve(url) else {
            panelViewModel.alertMessage = Localizations.Project.OpenPanel.title
            return
        }
        if primaryRemoved && additionalPanels.isEmpty {
            panelViewModel.select(project)
            primaryRemoved = false
            defaults.saveModel(false, by: .primaryRemoved)
            return
        }
        let id = UUID()
        let panel = PanelViewModelFactory.buildEntry(id: id, navigation: navigation)
        panel.select(project)
        additionalPanels.append(panel)
        entryIDs.append(id)
        defaults.saveModel(entryIDs, by: .panelEntries)
    }

    func removeEntry(_ panel: PanelViewModel) {
        guard panel.isBusy == false, panel.isAppRunning == false else {
            return
        }
        if panel === panelViewModel {
            panel.projectProvider.clearSelection()
            primaryRemoved = true
            defaults.saveModel(true, by: .primaryRemoved)
        } else if let index = additionalPanels.firstIndex(where: { $0 === panel }) {
            additionalPanels.remove(at: index)
            entryIDs.remove(at: index)
            defaults.saveModel(entryIDs, by: .panelEntries)
        }
    }

    /// Called each time the panel comes on screen
    func panelWillAppear() {
        panelViewModel.appear()
        additionalPanels.forEach { $0.appear() }
        devicesViewModel.appear()
    }

    /// Called once the detached window was closed by the user
    func windowClosed() {
        isDetached = false
    }

    // MARK: - Private methods
    private func bindPublishers() {
        navigation
            .sink(receiveValue: { [weak self] event in
                guard let self, let event else {
                    return
                }
                switch event {
                case .main:
                    settingsViewModel = nil
                case .settings:
                    settingsViewModel = SettingsViewModelFactory.build(with: navigation)
                case .export(let archive, let provider):
                    exportViewModel = ExportViewModelFactory.build(archive: archive, buildProvider: provider, navigation: navigation)
                case .dismissExport:
                    exportViewModel = nil
                case .detach:
                    isDetached = true
                case .attach:
                    isDetached = false
                }
            })
            .store(in: &cancellables)
    }

}

extension RootCoordinator {

    enum NavigationEvent {
        case main
        case settings
        case export(archive: ArchiveInfo, provider: BuildProviderProtocol)
        case dismissExport
        case detach
        case attach
    }

}
