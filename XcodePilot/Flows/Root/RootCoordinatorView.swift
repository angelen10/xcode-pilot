// Copyright (c) 2026 Evgeniy Ivon. All rights reserved.

import SwiftUI

struct RootCoordinatorView: View {

    // MARK: - Properties
    @ObservedObject var coordinator: RootCoordinator

    var resize: (CGFloat) -> Void
    @State private var isExpanded = true
    @State private var compactHeight: CGFloat = .zero

    private var panelHeight: CGFloat {
        if coordinator.additionalPanels.isEmpty == false || (isExpanded && coordinator.primaryRemoved == false)
            || coordinator.settingsViewModel != nil {
            return CommonConstants.panelHeight
        }
        return compactHeight == .zero ? CommonConstants.panelHeight : compactHeight
    }

    private var primaryPanel: some View {
        Group {
            if coordinator.primaryRemoved == false {
                PanelView(viewModel: coordinator.panelViewModel, devicesViewModel: coordinator.devicesViewModel, isExpanded: $isExpanded) {
                    coordinator.removeEntry(coordinator.panelViewModel)
                }
                .frame(height: coordinator.additionalPanels.isEmpty == false && isExpanded ? CommonConstants.panelHeight : nil)
            }
        }
    }

    // MARK: - Layout
    var body: some View {
        NavigationStack {
            VStack(spacing: .zero) {
                if coordinator.additionalPanels.isEmpty {
                    primaryPanel
                } else {
                    ScrollView {
                        VStack(spacing: .zero) {
                            primaryPanel
                            ForEach(coordinator.additionalPanels) { panel in
                                AdditionalPanel(viewModel: panel, devicesViewModel: coordinator.devicesViewModel) {
                                    coordinator.removeEntry(panel)
                                }
                            }
                        }
                    }
                }
                PanelFooterView(viewModel: coordinator.panelViewModel, addEntry: coordinator.addEntry)
            }
            .fixedSize(horizontal: false, vertical: coordinator.additionalPanels.isEmpty && (isExpanded == false || coordinator.primaryRemoved))
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { height in
                if coordinator.additionalPanels.isEmpty && (isExpanded == false || coordinator.primaryRemoved) {
                    compactHeight = height
                }
            }
                .navigation(model: $coordinator.settingsViewModel, mode: .push()) {
                    SettingsView(viewModel: $0)
                }
        }
        .navigation(model: $coordinator.exportViewModel, mode: .modalPresent()) {
            ExportView(viewModel: $0)
        }
        .frame(
            minWidth: CommonConstants.panelWidth,
            maxWidth: .infinity,
            minHeight: panelHeight,
            maxHeight: panelHeight == CommonConstants.panelHeight ? .infinity : panelHeight
        )
        .onChange(of: panelHeight) { _, height in
            resize(height)
        }
    }

}

private struct AdditionalPanel: View {
    let viewModel: PanelViewModel
    let devicesViewModel: DevicesViewModel
    let removeEntry: () -> Void
    @State private var isExpanded = false

    var body: some View {
        PanelView(viewModel: viewModel, devicesViewModel: devicesViewModel, isExpanded: $isExpanded, removeEntry: removeEntry)
            .frame(height: isExpanded ? CommonConstants.panelHeight : nil)
    }
}
