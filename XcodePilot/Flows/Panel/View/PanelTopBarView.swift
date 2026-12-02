// Copyright (c) 2026 Evgeniy Ivon. All rights reserved.

import SwiftUI

/// Application controls and shortcuts to Xcode windows
struct PanelTopBarView: View {

    // MARK: - Properties
    @ObservedObject var viewModel: PanelViewModel

    let isDetached: Bool
    let keepsWindowOnTop: Bool
    let toggleWindowOnTop: () -> Void
    let addEntry: () -> Void

    // MARK: - Layout
    var body: some View {
        HStack(spacing: Margin.x6) {
            SymbolButton(symbolName: "plus", help: Localizations.Project.addEntry, action: addEntry)
            SymbolButton(symbolName: "square.grid.2x2", help: Localizations.Xcode.organizer) {
                viewModel.show(.organizer)
            }
            SymbolButton(symbolName: "iphone", help: Localizations.Xcode.devicesAndSimulators) {
                viewModel.show(.devicesAndSimulators)
            }
            if isDetached {
                SymbolButton(
                    symbolName: keepsWindowOnTop ? "pin.fill" : "pin",
                    help: keepsWindowOnTop ? Localizations.Header.unpinWindow : Localizations.Header.pinWindow,
                    action: toggleWindowOnTop
                )
            } else {
                SymbolButton(symbolName: "macwindow.on.rectangle", help: Localizations.Header.detach, action: viewModel.detach)
            }
            SymbolButton(symbolName: "gearshape", help: Localizations.Header.settings, action: viewModel.openSettings)
            SymbolButton(symbolName: "power", help: Localizations.Menu.quit, action: viewModel.quit)
        }
        .buttonStyle(.borderless)
        .labelStyle(.titleAndIcon)
        .font(.system(size: Constants.fontSize))
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, Margin.x6)
        .padding(.vertical, Margin.x4)
        .overlay(alignment: .bottom) {
            Divider()
        }
    }

}

private enum Constants {
    static let fontSize: CGFloat = 11
}
