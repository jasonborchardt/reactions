import ReactionCore
import SwiftUI

@main
struct ReactionsApp: App {
    @StateObject private var installation = CameraInstallation()

    var body: some Scene {
        MenuBarExtra("Reactions", systemImage: "sparkles") {
            ReactionsMenu(installation: installation)
        }

        Window("Camera Preview", id: "camera") {
            CameraPreview()
        }
        .defaultPosition(.center)

        Window("Reaction Catalog", id: "catalog") {
            List(Reaction.allCases) { reaction in
                Text(reaction.title)
            }
            .frame(minWidth: 240, minHeight: 150)
        }
        .defaultPosition(.center)
    }
}

private struct ReactionsMenu: View {
    @ObservedObject var installation: CameraInstallation
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        Button("Camera Preview") {
            openWindow(id: "camera")
            NSApplication.shared.activate()
        }

        Button("Reaction Catalog") {
            openWindow(id: "catalog")
            NSApplication.shared.activate()
        }

        Button("Enable Reactions Camera") {
            installation.activate()
        }
        .disabled(installation.busy)

        if let status = installation.status {
            Text(status)
        }

        Divider()

        Button("Quit Reactions") {
            NSApplication.shared.terminate(nil)
        }
        .keyboardShortcut("q")
    }
}
