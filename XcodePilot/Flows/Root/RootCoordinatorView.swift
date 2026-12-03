// Copyright (c) 2026 Evgeniy Ivon. All rights reserved.

import SwiftUI

struct RootCoordinatorView: View {

    // MARK: - Properties
    @ObservedObject var coordinator: RootCoordinator

    var resize: (CGFloat) -> Void
    @State private var detailID: String?
    @State private var entriesHeight: CGFloat = .zero
    @State private var topBarHeight: CGFloat = .zero

    private var panelHeight: CGFloat? {
        if coordinator.settingsViewModel != nil || detailID != nil {
            return CommonConstants.panelHeight
        }
        return topBarHeight > .zero ? entriesHeight + topBarHeight : nil
    }

    // MARK: - Layout
    var body: some View {
        NavigationStack {
            VStack(spacing: .zero) {
                PanelTopBarView(
                    viewModel: coordinator.panelViewModel,
                    isDetached: coordinator.isDetached,
                    keepsWindowOnTop: coordinator.keepsWindowOnTop,
                    toggleWindowOnTop: coordinator.toggleWindowOnTop,
                    addEntry: coordinator.addEntry
                )
                    .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { topBarHeight = $0 }
                ScrollView {
                    VStack(spacing: .zero) {
                        let entries = coordinator.entries
                        ForEach(Array(entries.enumerated()), id: \.element.id) { index, entry in
                            PanelView(
                                viewModel: entry.panel,
                                isActive: entry.id == coordinator.activeEntryID,
                                activate: { coordinator.selectEntry(entry.id) },
                                emoji: coordinator.projectEmojis[entry.id],
                                setEmoji: { coordinator.setEmoji($0, for: entry.id) },
                                moveUp: index > 0 ? { coordinator.moveEntry(entry.id, by: -1) } : nil,
                                moveDown: index < entries.count - 1 ? { coordinator.moveEntry(entry.id, by: 1) } : nil,
                                showDetails: { detailID = entry.id },
                                removeEntry: { coordinator.removeEntry(entry.panel) }
                            )
                        }
                    }
                    .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { entriesHeight = $0 }
                }
            }
                .navigation(model: $coordinator.settingsViewModel, mode: .push()) {
                    SettingsView(viewModel: $0)
                }
            .navigationDestination(item: $detailID) { id in
                if let entry = coordinator.entries.first(where: { $0.id == id }) {
                    ProjectDetailsView(
                        viewModel: entry.panel,
                        devicesViewModel: coordinator.devicesViewModel,
                        isActive: id == coordinator.activeEntryID,
                        goBack: { detailID = nil }
                    )
                }
            }
        }
        .navigation(model: $coordinator.exportViewModel, mode: .modalPresent()) {
            ExportView(viewModel: $0)
        }
        .frame(minWidth: CommonConstants.panelWidth, maxWidth: .infinity, maxHeight: .infinity)
        .onChange(of: panelHeight, initial: true) { _, height in
            if let height {
                resize(height)
            }
        }
    }

}
