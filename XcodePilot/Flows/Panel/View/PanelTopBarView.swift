// Copyright (c) 2026 Evgeniy Ivon. All rights reserved.

import AppKit
import SwiftUI

/// Application controls and shortcuts to Xcode windows
struct PanelTopBarView: View {

    // MARK: - Properties
    @ObservedObject var viewModel: PanelViewModel
    @State private var applicationIcon: ApplicationIcon = .original

    let isDetached: Bool
    let keepsWindowOnTop: Bool
    let toggleWindowOnTop: () -> Void
    let addEntry: () -> Void

    // MARK: - Layout
    var body: some View {
        HStack(spacing: Margin.x6) {
            appTitle
            Spacer(minLength: Margin.x4)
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
        .padding(.horizontal, Margin.x6)
        .padding(.vertical, Margin.x4)
        .overlay(alignment: .bottom) {
            Divider()
        }
        .onReceive(viewModel.preferencesProvider.publisher.map(\.applicationIcon).removeDuplicates()) {
            applicationIcon = $0
        }
    }

    private var appTitle: some View {
        HStack(spacing: Margin.x2) {
            CompactApplicationIconView(icon: applicationIcon, size: Margin.x9)
            Text(CommonConstants.appName)
                .lineLimit(1)
                .truncationMode(.middle)
        }
        .font(.system(size: Constants.titleSize, weight: .semibold))
    }

}

private enum Constants {
    static let fontSize: CGFloat = 11
    static let titleSize: CGFloat = 13
}
