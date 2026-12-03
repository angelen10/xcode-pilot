// Copyright (c) 2026 Evgeniy Ivon. All rights reserved.

import AppKit

enum ApplicationIcon: String, CaseIterable, Codable, Identifiable {
    case original
    case flightPaths
    case buildHammer
    case parallelProgress
    case terminalRunway
    case paperPlane

    var id: Self { self }

    var previewImage: NSImage {
        asset?.nsImage ?? Self.bundledIcon
    }

    var compactAsset: ImageAsset? {
        switch self {
        case .original:
            return nil
        case .flightPaths:
            return Images.flightPathsCompact
        case .buildHammer:
            return Images.buildHammerCompact
        case .parallelProgress:
            return Images.parallelProgressCompact
        case .terminalRunway:
            return Images.terminalRunwayCompact
        case .paperPlane:
            return Images.paperPlaneCompact
        }
    }

    var asset: ImageAsset? {
        switch self {
        case .original:
            return nil
        case .flightPaths:
            return Images.flightPaths
        case .buildHammer:
            return Images.buildHammer
        case .parallelProgress:
            return Images.parallelProgress
        case .terminalRunway:
            return Images.terminalRunway
        case .paperPlane:
            return Images.paperPlane
        }
    }

    var title: String {
        switch self {
        case .original:
            return Localizations.Settings.Appearance.original
        case .flightPaths:
            return Localizations.Settings.Appearance.flightPaths
        case .buildHammer:
            return Localizations.Settings.Appearance.buildHammer
        case .parallelProgress:
            return Localizations.Settings.Appearance.parallelProgress
        case .terminalRunway:
            return Localizations.Settings.Appearance.terminalRunway
        case .paperPlane:
            return Localizations.Settings.Appearance.paperPlane
        }
    }

    private static let bundledIcon = Bundle.main.url(forResource: "AppIcon", withExtension: "icns")
        .flatMap(NSImage.init(contentsOf:)) ?? NSImage()
}
