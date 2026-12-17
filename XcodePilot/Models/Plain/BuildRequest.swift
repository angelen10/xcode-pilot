// Copyright (c) 2026 Evgeniy Ivon. All rights reserved.

import Foundation

/// Everything xcodebuild needs to know about what to build
struct BuildRequest: Hashable {

    // MARK: - Properties
    let project: ProjectRef
    let scheme: String
    /// `nil` uses the configuration the scheme sets for the action
    let configuration: String?
    let destination: Destination
    var allowProvisioningUpdates = true
    var skipMacroValidation = false

    let entryID: UUID

    // MARK: - Computed properties
    var derivedDataDirectory: URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Developer/Xcode/DerivedData/XcodePilot-" + entryID.uuidString)
    }

    func canReuseProduct(from source: BuildRequest) -> Bool {
        entryID != source.entryID && project == source.project && scheme == source.scheme &&
            configuration == source.configuration && destination.id != source.destination.id &&
            destination.isSimulator && destination.isRunnable && source.destination.isRunnable &&
            destination.platform == source.destination.platform && destination.arch == source.destination.arch
    }

    /// Key the duration of previous runs is remembered under, to estimate the progress of the next one
    func durationKey(for action: BuildAction) -> String {
        [project.path, scheme, action.rawValue, destination.platform, configuration ?? String.empty]
            .joined(separator: "|")
    }

}
