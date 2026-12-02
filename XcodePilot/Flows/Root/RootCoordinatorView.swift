// Copyright (c) 2026 Evgeniy Ivon. All rights reserved.

import SwiftUI

struct RootCoordinatorView: View {

    // MARK: - Properties
    @ObservedObject var coordinator: RootCoordinator

    var resize: (CGFloat) -> Void
    @State private var isExpanded = true
    @State private var compactHeight: CGFloat = .zero

    private var panelHeight: CGFloat {
        isExpanded || coordinator.settingsViewModel != nil || compactHeight == .zero ? CommonConstants.panelHeight : compactHeight
    }

    // MARK: - Layout
    var body: some View {
        NavigationStack {
            PanelView(viewModel: coordinator.panelViewModel, devicesViewModel: coordinator.devicesViewModel, isExpanded: $isExpanded)
                .fixedSize(horizontal: false, vertical: isExpanded == false)
                .onGeometryChange(for: CGFloat.self) { proxy in
                    proxy.size.height
                } action: { height in
                    if isExpanded == false {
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
