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
    @Published private(set) var activeEntryID: String?
    @Published private(set) var projectEmojis: [String: String] = [:]
    @Published private(set) var entryOrder: [String] = []
    private var entryIDs: [UUID] = []

    var entries: [(id: String, panel: PanelViewModel)] {
        let primary = primaryRemoved ? [] : [(id: "primary", panel: panelViewModel)]
        let panels = primary + zip(entryIDs, additionalPanels).map { (id: $0.0.uuidString, panel: $0.1) }
        var remaining = Dictionary(uniqueKeysWithValues: panels.map { ($0.id, $0.panel) })
        let ordered = entryOrder.compactMap { id in
            remaining.removeValue(forKey: id).map { (id: id, panel: $0) }
        }
        return ordered + panels.filter { remaining[$0.id] != nil }
    }

    var activePanel: PanelViewModel? {
        entries.first { $0.id == activeEntryID }?.panel
    }
    private let defaults = ServiceLocator.resolve(UserDefaultsServiceProtocol.self)

    // MARK: - Properties
    /// Whether the panel lives in its own window rather than in the menu bar popover
    @Published private(set) var isDetached = false
    @Published private(set) var keepsWindowOnTop = false
    private let navigation = CurrentValueSubject<NavigationEvent?, Never>(nil)
    private var cancellables = Set<AnyCancellable>()

    // MARK: - Init/Deinit
    init() {
        panelViewModel = PanelViewModelFactory.build(with: navigation)
        devicesViewModel = DevicesViewModelFactory.build(with: navigation)

        primaryRemoved = defaults.getModel(with: Bool.self, by: .primaryRemoved) ?? false
        keepsWindowOnTop = defaults.getModel(with: Bool.self, by: .keepsPanelWindowOnTop) ?? false
        entryIDs = defaults.getModel(with: [UUID].self, by: .panelEntries) ?? []
        entryOrder = defaults.getModel(with: [String].self, by: .panelEntryOrder) ?? []
        projectEmojis = defaults.getModel(with: [String: String].self, by: .projectEmojis) ?? [:]
        additionalPanels = entryIDs.map { PanelViewModelFactory.buildEntry(id: $0, navigation: navigation) }
        selectEntry(defaults.getModel(with: String.self, by: .activePanelEntry))
        bindPublishers()
    }

    // MARK: - Internal methods
    func toggleWindowOnTop() {
        keepsWindowOnTop.toggle()
        defaults.saveModel(keepsWindowOnTop, by: .keepsPanelWindowOnTop)
    }

    func selectEntry(_ id: String?) {
        activeEntryID = entries.first { $0.id == id }?.id ?? entries.first?.id
        defaults.saveModel(activeEntryID, by: .activePanelEntry)
    }

    func setEmoji(_ emoji: String?, for id: String) {
        guard entries.contains(where: { $0.id == id }) else {
            return
        }
        projectEmojis[id] = emoji
        defaults.saveModel(projectEmojis, by: .projectEmojis)
    }

    func moveEntry(_ id: String, by offset: Int) {
        var order = entries.map(\.id)
        guard let index = order.firstIndex(of: id), order.indices.contains(index + offset) else {
            return
        }
        order.swapAt(index, index + offset)
        saveEntryOrder(order)
    }

    func addEntry() {
        guard let url = ProjectOpenPanel.run() else {
            return
        }
        guard let project = ProjectRef.resolve(url) else {
            panelViewModel.alertMessage = Localizations.Project.OpenPanel.title
            return
        }
        if let existing = entries.first(where: { $0.panel.projectProvider.project == project }) {
            selectEntry(existing.id)
            return
        }
        if additionalPanels.isEmpty && (primaryRemoved || panelViewModel.projectProvider.project == nil) {
            panelViewModel.select(project)
            primaryRemoved = false
            defaults.saveModel(false, by: .primaryRemoved)
            selectEntry("primary")
            return
        }
        let id = UUID()
        let panel = PanelViewModelFactory.buildEntry(id: id, navigation: navigation)
        panel.select(project)
        additionalPanels.append(panel)
        entryIDs.append(id)
        defaults.saveModel(entryIDs, by: .panelEntries)
        selectEntry(id.uuidString)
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
        projectEmojis = projectEmojis.filter { emoji in entries.contains { $0.id == emoji.key } }
        defaults.saveModel(projectEmojis, by: .projectEmojis)
        saveEntryOrder(entries.map(\.id))
        selectEntry(activeEntryID)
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
    private func saveEntryOrder(_ order: [String]) {
        entryOrder = order
        defaults.saveModel(order, by: .panelEntryOrder)
    }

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
