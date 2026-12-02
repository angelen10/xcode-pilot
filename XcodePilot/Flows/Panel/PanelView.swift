// Copyright (c) 2026 Evgeniy Ivon. All rights reserved.

import SwiftUI

struct PanelView: View {

    // MARK: - Properties
    @ObservedObject var viewModel: PanelViewModel
    @ObservedObject var devicesViewModel: DevicesViewModel

    @Binding var isExpanded: Bool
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
            PanelHeaderView(viewModel: viewModel)
            ToolbarView(viewModel: viewModel)
            ActivityCardView(viewModel: viewModel)

            HStack(spacing: Margin.x2) {
                Picker(String.empty, selection: $viewModel.selectedTab) {
                    ForEach(PanelViewModel.Tab.allCases) { tab in
                        Text(tab.title)
                            .tag(tab)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                SymbolButton(
                    symbolName: isExpanded ? "chevron.up" : "chevron.down",
                    help: isExpanded ? Localizations.Panel.collapse : Localizations.Panel.expand
                ) {
                    isExpanded.toggle()
                }
            }
            .padding(.horizontal, Margin.x6)
            .padding(.top, Margin.x5)
            .padding(.bottom, Margin.x2)

            if isExpanded {
                switch viewModel.selectedTab {
                case .issues:
                    IssuesListView(viewModel: viewModel)
                case .log:
                    LogPaneView(viewModel: viewModel)
                case .console:
                    ConsolePaneView(viewModel: viewModel)
                case .devices:
                    DevicesView(viewModel: devicesViewModel)
                }
            }

            SymbolButton(
                symbolName: "minus.circle",
                help: Localizations.Project.removeEntry,
                isEnabled: viewModel.isBusy == false && viewModel.isAppRunning == false,
                action: removeEntry
            )
            .frame(maxWidth: .infinity, alignment: .trailing)
            .padding(.horizontal, Margin.x6)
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
