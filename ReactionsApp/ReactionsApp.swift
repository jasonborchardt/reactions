import ReactionCore
import SwiftUI

@main
struct ReactionsApp: App {
    var body: some Scene {
        MenuBarExtra("Reactions", systemImage: "sparkles") {
            ReactionsMenu()
        }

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
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        Button("Reaction Catalog") {
            openWindow(id: "catalog")
            NSApplication.shared.activate()
        }

        Divider()

        Button("Quit Reactions") {
            NSApplication.shared.terminate(nil)
        }
        .keyboardShortcut("q")
    }
}
