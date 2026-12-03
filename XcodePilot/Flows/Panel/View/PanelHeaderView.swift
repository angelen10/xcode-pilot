// Copyright (c) 2026 Evgeniy Ivon. All rights reserved.

import SwiftUI

/// Project picker and the panel level buttons
struct PanelHeaderView: View {

    // MARK: - Properties
    @ObservedObject var viewModel: PanelViewModel
    let isActive: Bool
    let activate: () -> Void
    let emoji: String?
    let setEmoji: (String?) -> Void
    let moveUp: (() -> Void)?
    let moveDown: (() -> Void)?
    let showDetails: () -> Void

    // MARK: - Layout
    var body: some View {
        HStack(spacing: Margin.x2) {
            SymbolButton(
                symbolName: isActive ? "largecircle.fill.circle" : "circle",
                help: Localizations.Menu.activeProject,
                action: activate
            )
            emojiMenu
            projectMenu

            if let directory = viewModel.repositoryRoot ?? viewModel.project?.directory {
                Label(directory.lastPathComponent, systemImage: "folder")
                    .help(directory.path)
                if let branch = viewModel.branch {
                    Label(branch, systemImage: "arrow.triangle.branch")
                        .help(branch)
                }
            }

            Spacer(minLength: Margin.x4)

            if viewModel.isLoadingProject {
                ProgressView()
                    .controlSize(.small)
            }
            SymbolButton(symbolName: "sidebar.right", help: Localizations.Panel.details, action: showDetails)
            SymbolButton(symbolName: "arrow.clockwise", help: Localizations.Header.reload, isEnabled: viewModel.project != nil) {
                viewModel.reloadProject()
            }
            SymbolButton(symbolName: "hammer", help: Localizations.Menu.openInXcode, isEnabled: viewModel.project != nil) {
                viewModel.openInXcode()
            }
        }
        .lineLimit(1)
        .font(.caption)
        .task(id: viewModel.project) {
            await viewModel.refreshRepository(for: viewModel.project)
        }
        .padding(.horizontal, Margin.x6)
        .padding(.vertical, Margin.x4)
    }

    private var emojiMenu: some View {
        Menu {
            ForEach(Constants.emojis, id: \.self) { choice in
                Button {
                    setEmoji(choice)
                } label: {
                    if emoji == choice {
                        Label(choice, systemImage: "checkmark")
                    } else {
                        Text(choice)
                    }
                }
            }
            Divider()
            Button(Localizations.Project.defaultEmoji) { setEmoji(nil) }
                .disabled(emoji == nil)
        } label: {
            Group {
                if let emoji {
                    Text(emoji)
                } else {
                    Image(systemName: viewModel.project?.symbolName ?? "folder.badge.plus")
                        .foregroundStyle(Colors.accentColor.color)
                }
            }
            .font(.system(size: Constants.iconSize, weight: .semibold))
            .frame(width: Constants.iconSize)
        }
        .menuStyle(.borderlessButton)
        .menuIndicator(.hidden)
        .fixedSize()
        .nativeToolTip(Localizations.Project.menuBarEmoji)
        .accessibilityLabel(Localizations.Project.menuBarEmoji)
        .disabled(viewModel.project == nil)
    }

    private var projectMenu: some View {
        Menu {
            if viewModel.recentProjects.isEmpty == false {
                Section(Localizations.Project.recent) {
                    ForEach(viewModel.recentProjects) { project in
                        projectButton(project)
                    }
                }
            }
            if viewModel.xcodeRecentProjects.isEmpty == false {
                Section(Localizations.Project.recentInXcode) {
                    ForEach(viewModel.xcodeRecentProjects) { project in
                        projectButton(project)
                    }
                }
            }
            Divider()
            Button(Localizations.Project.open, action: viewModel.openProject)
                .keyboardShortcut(isActive ? KeyboardShortcut("o") : nil)
            if moveUp != nil || moveDown != nil {
                Button { moveUp?() } label: {
                    Label(Localizations.Project.moveUp, systemImage: "arrow.up")
                }
                .disabled(moveUp == nil)
                Button { moveDown?() } label: {
                    Label(Localizations.Project.moveDown, systemImage: "arrow.down")
                }
                .disabled(moveDown == nil)
            }
            if let project = viewModel.project {
                Button(Localizations.Project.reveal, action: viewModel.revealProject)
                Button(Localizations.Project.removeFromRecents) {
                    viewModel.remove(project)
                }
            }
        } label: {
            HStack(spacing: Margin.x3) {
                VStack(alignment: .leading, spacing: .zero) {
                    Text(viewModel.project?.name ?? Localizations.Project.choose)
                        .font(.system(size: Constants.titleSize, weight: .semibold))
                        .foregroundStyle(Colors.textPrimary.color)
                    if let project = viewModel.project {
                        Text(project.displayPath)
                            .font(.system(size: Constants.pathSize))
                            .foregroundStyle(Colors.textTertiary.color)
                            .truncationMode(.middle)
                    }
                }
                .lineLimit(1)
            }
        }
        .menuStyle(.borderlessButton)
        .menuIndicator(.visible)
        .fixedSize(horizontal: false, vertical: true)
    }

    // MARK: - Private methods
    private func projectButton(_ project: ProjectRef) -> some View {
        Button {
            viewModel.select(project)
        } label: {
            if project == viewModel.project {
                Label(project.name, systemImage: "checkmark")
            } else {
                Text(project.name)
            }
        }
        .help(project.displayPath)
    }

}

private enum Constants {
    static let emojis = ["🍊", "🌊", "🌙", "☀️", "🚀", "⚡️", "🔥", "🌱", "🐱", "🛠️", "📱", "💻"]
    static let iconSize: CGFloat = 18
    static let titleSize: CGFloat = 14
    static let pathSize: CGFloat = 10
}
