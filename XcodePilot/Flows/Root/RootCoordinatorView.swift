// Copyright (c) 2026 Evgeniy Ivon. All rights reserved.

import SwiftUI

struct RootCoordinatorView: View {

    // MARK: - Properties
    @ObservedObject var coordinator: RootCoordinator

    var resize: (CGFloat) -> Void
    @State private var isExpanded = true
    @State private var compactHeight: CGFloat = .zero

    private var panelHeight: CGFloat {
        if coordinator.additionalPanels.isEmpty == false || isExpanded || coordinator.settingsViewModel != nil {
            return CommonConstants.panelHeight
        }
        return compactHeight == .zero ? CommonConstants.panelHeight : compactHeight
    }

    private var primaryPanel: some View {
        PanelView(viewModel: coordinator.panelViewModel, devicesViewModel: coordinator.devicesViewModel, isExpanded: $isExpanded)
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
                            primaryPanel.frame(height: isExpanded ? CommonConstants.panelHeight : nil)
                            ForEach(coordinator.additionalPanels) { panel in
                                AdditionalPanel(viewModel: panel, devicesViewModel: coordinator.devicesViewModel)
                            }
                        }
                    }
                }
                PanelFooterView(viewModel: coordinator.panelViewModel, addEntry: coordinator.addEntry)
            }
            .fixedSize(horizontal: false, vertical: coordinator.additionalPanels.isEmpty && isExpanded == false)
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { height in
                if coordinator.additionalPanels.isEmpty && isExpanded == false {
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
    @State private var isExpanded = false

    var body: some View {
        PanelView(viewModel: viewModel, devicesViewModel: devicesViewModel, isExpanded: $isExpanded)
            .frame(height: isExpanded ? CommonConstants.panelHeight : nil)
    }
}
