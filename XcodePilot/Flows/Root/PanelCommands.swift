// Copyright (c) 2026 Evgeniy Ivon. All rights reserved.

import Foundation

@MainActor
final class PanelCommands {

    private let coordinator: RootCoordinator
    private var port: CFMessagePort?

    init(coordinator: RootCoordinator) {
        self.coordinator = coordinator
        var context = CFMessagePortContext(
            version: 0, info: Unmanaged.passUnretained(self).toOpaque(), retain: nil, release: nil, copyDescription: nil
        )
        port = CFMessagePortCreateLocal(nil, Constants.name as CFString, { _, _, data, pointer in
            guard let pointer, let data, CFDataGetLength(data) < Constants.limit,
                  let command = try? JSONDecoder().decode(PanelCommand.self, from: data as Data) else {
                return nil
            }
            let server = Unmanaged<PanelCommands>.fromOpaque(pointer).takeUnretainedValue()
            let response = MainActor.assumeIsolated {
                try? JSONSerialization.data(withJSONObject: server.execute(command))
            }
            guard let bytes = response else {
                return nil
            }
            return Unmanaged.passRetained(bytes as CFData)
        }, &context, nil)
        if let port {
            CFMessagePortSetDispatchQueue(port, .main)
        }
    }

    deinit {
        if let port {
            CFMessagePortInvalidate(port)
        }
    }

    private func execute(_ command: PanelCommand) -> [String: Any] {
        let panels = coordinator.entries.map(\.panel)
        if command.action == "list" {
            return ["profiles": panels.compactMap { panel -> [String: String]? in
                guard let request = panel.projectProvider.request else {
                    return nil
                }
                return ["id": request.entryID.uuidString, "path": request.project.path,
                        "scheme": request.scheme, "device": request.destination.name]
            }]
        }
        guard let id = command.id, let panel = panels.first(where: {
            $0.projectProvider.request?.entryID.uuidString == id
        }), let request = panel.projectProvider.request else {
            return ["error": "Profile unavailable"]
        }
        switch command.action {
        case "run", "build", "reuseRun":
            guard command.path == request.project.path, command.scheme == request.scheme,
                  command.device == request.destination.name else {
                return ["error": "Profile changed"]
            }
            guard !panel.isBusy, panel.runProvider.run?.isPreparing != true else {
                return ["error": "Profile busy"]
            }
            if command.action == "reuseRun" {
                guard let sourceID = command.reuseFrom,
                      let source = panels.first(where: { $0.projectProvider.request?.entryID == sourceID }),
                      let activity = source.buildProvider.activity, activity.status == .succeeded,
                      activity.request == source.projectProvider.request, let product = activity.builtProduct else {
                    return ["error": "Run the source profile successfully first"]
                }
                guard request.canReuseProduct(from: activity.request), product.isApplication,
                      product.bundleIdentifier != nil, FileManager.default.fileExists(atPath: product.productPath) else {
                    return ["error": "Incompatible simulator profiles or missing app"]
                }
                panel.buildProvider.reuse(product, from: sourceID, request: request)
            } else {
                panel.start(command.action == "run" ? .run : .build)
            }

        case "stop":
            panel.stop()
        case "status", "logs":
            break
        default:
            return ["error": "Unknown command"]
        }
        return snapshot(panel, command: command)
    }

    private func snapshot(_ panel: PanelViewModel, command: PanelCommand) -> [String: Any] {
        let activity = panel.buildProvider.activity
        let run = panel.runProvider.run
        var result: [String: Any] = ["build": activity.map { String(describing: $0.status) } ?? "idle",
                                     "task": activity?.id.uuidString ?? "",
                                     "run": run.map { String(describing: $0.state) } ?? "idle",
                                     "instance": run?.id.uuidString ?? "",
                                     "errors": activity?.errorCount ?? 0]
        result["reusedFrom"] = activity?.reusedFrom?.uuidString
        result["step"] = activity?.step
        result["progress"] = activity?.estimatedProgress
        if command.action == "logs" {
            let log = command.console == true ? panel.runProvider.console : panel.buildProvider.log
            let offset = max(0, command.offset ?? 0)
            let first = log.appendedCount - log.fullLines.count
            let start = min(log.fullLines.count, max(0, offset - first))
            let lines = log.fullLines.dropFirst(start).prefix(Constants.batch)
            result["lines"] = Array(lines)
            result["next"] = first + start + lines.count
        }
        return result
    }
}

private struct PanelCommand: Decodable {
    let action: String
    let id: String?
    let path: String?
    let scheme: String?
    let device: String?
    let reuseFrom: UUID?
    let offset: Int?
    let console: Bool?
}

private enum Constants {
    static let name = "dev.ivon.XcodePilot.panels.v1"
    static let limit = 16384
    static let batch = 250
}
