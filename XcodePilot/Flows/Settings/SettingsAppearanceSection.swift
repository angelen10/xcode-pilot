// Copyright (c) 2026 Evgeniy Ivon. All rights reserved.

import AppKit
import SwiftUI

struct SettingsAppearanceSection: View {
    @Binding var selection: ApplicationIcon
    @State private var showsPicker = false

    var body: some View {
        Section(Localizations.Settings.Appearance.title) {
            HStack(alignment: .center, spacing: Margin.x4) {
                Text(Localizations.Settings.Appearance.icon)
                Spacer(minLength: Margin.x4)
                Button {
                    showsPicker.toggle()
                } label: {
                    HStack(alignment: .center, spacing: Margin.x3) {
                        CompactApplicationIconView(icon: selection, size: Margin.x10)
                        Text(selection.title)
                    }
                    .frame(minHeight: Margin.x(12), alignment: .center)
                }
                .accessibilityLabel(Localizations.Settings.Appearance.icon)
                .accessibilityValue(selection.title)
                .popover(isPresented: $showsPicker, arrowEdge: .bottom) {
                    picker
                }
            }
        }
    }

    private var picker: some View {
        VStack(alignment: .leading, spacing: Margin.x4) {
            Text(Localizations.Settings.Appearance.choose)
                .font(.headline)
            HStack(alignment: .top, spacing: Margin.x3) {
                ForEach(ApplicationIcon.allCases.filter { $0 != .original }) { icon in
                    Button {
                        select(icon)
                    } label: {
                        VStack(spacing: Margin.x2) {
                            preview(icon, size: Margin.x(28))
                            Text(icon.title)
                                .font(.caption)
                                .multilineTextAlignment(.center)
                                .lineLimit(2, reservesSpace: true)
                        }
                        .frame(width: Margin.x(31))
                        .padding(Margin.x2)
                        .background {
                            if selection == icon {
                                RoundedRectangle(cornerRadius: Margin.x4)
                                    .strokeBorder(Colors.accentColor.color, lineWidth: 1)
                            }
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(selection == icon ? .isSelected : [])
                }
            }
            Button(Localizations.Settings.Appearance.restore) {
                select(.original)
            }
            .disabled(selection == .original)
        }
        .padding(Margin.x6)
    }

    private func preview(_ icon: ApplicationIcon, size: CGFloat) -> some View {
        Image(nsImage: icon.previewImage)
            .resizable()
            .interpolation(.high)
            .scaledToFit()
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }

    private func select(_ icon: ApplicationIcon) {
        selection = icon
        showsPicker = false
    }
}
