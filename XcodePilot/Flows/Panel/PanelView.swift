// Copyright (c) 2026 Evgeniy Ivon. All rights reserved.

import SwiftUI

struct PanelView: View {

    // MARK: - Properties
    @ObservedObject var viewModel: PanelViewModel
    let isActive: Bool
    let activate: () -> Void
    let emoji: String?
    let setEmoji: (String?) -> Void
    let moveUp: (() -> Void)?
    let moveDown: (() -> Void)?
    let showDetails: () -> Void
    let removeEntry: () -> Void

    // MARK: - Computed properties
    private var isAlertPresented: Binding<Bool> {
        Binding(
            get: { viewModel.alertMessage != nil },
            set: { isPresented in
                if isPresented == false {
                    viewModel.alertMessage = nil
                }
            }
        )
    }

    // MARK: - Layout
    var body: some View {
        VStack(spacing: .zero) {
            PanelHeaderView(
                viewModel: viewModel,
                isActive: isActive,
                activate: activate,
                emoji: emoji,
                setEmoji: setEmoji,
                moveUp: moveUp,
                moveDown: moveDown,
                showDetails: showDetails
            )
            ToolbarView(viewModel: viewModel, isActive: isActive, removeEntry: removeEntry)
            ActivityCardView(viewModel: viewModel, isActive: isActive)
                .padding(.bottom, Margin.x4)
            Divider()
        }
        .toolbar(.hidden)
        .alert(viewModel.alertMessage ?? String.empty, isPresented: isAlertPresented) {
            Button(Localizations.Common.ok, role: .cancel) {}
            if viewModel.alertMessage == PilotError.accessibilityRequired.errorDescription {
                Button(Localizations.Common.openSettings, action: viewModel.openAccessibilitySettings)
            }
        }
    }

}

struct ProjectDetailsView: View {
    @ObservedObject var viewModel: PanelViewModel
    @ObservedObject var devicesViewModel: DevicesViewModel
    let isActive: Bool
    let goBack: () -> Void

    var body: some View {
        VStack(spacing: .zero) {
            HStack(spacing: Margin.x3) {
                Button(action: goBack) {
                    Label(Localizations.Common.back, systemImage: "chevron.left")
                }
                .buttonStyle(.borderless)
                Text(viewModel.project?.name ?? Localizations.Menu.project)
                    .fontWeight(.semibold)
                if let destination = viewModel.destination {
                    Text(destination.displayName)
                        .foregroundStyle(Colors.textSecondary.color)
                }
                Spacer(minLength: .zero)
            }
            .lineLimit(1)
            .padding(Margin.x4)

            Picker(String.empty, selection: $viewModel.selectedTab) {
                ForEach(PanelViewModel.Tab.allCases) { tab in
                    Text(tab.title)
                        .tag(tab)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .padding(.horizontal, Margin.x6)
            .padding(.bottom, Margin.x2)

            switch viewModel.selectedTab {
            case .issues:
                IssuesListView(viewModel: viewModel, isActive: isActive)
            case .log:
                LogPaneView(viewModel: viewModel)
            case .console:
                ConsolePaneView(viewModel: viewModel)
            case .devices:
                DevicesView(viewModel: devicesViewModel)
            }
        }
        .frame(maxHeight: .infinity)
        .toolbar(.hidden)
    }
}
