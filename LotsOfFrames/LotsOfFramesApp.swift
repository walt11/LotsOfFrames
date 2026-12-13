import SwiftUI

@main
struct LotsOfFramesApp: App {
    var body: some Scene {
        WindowGroup {
            Group {
                if ProcessInfo.processInfo.arguments.contains("--uitesting") { EditorView() }
                else { ProjectsView() }
            }.tint(StudioDesign.accent) }
    }
}
