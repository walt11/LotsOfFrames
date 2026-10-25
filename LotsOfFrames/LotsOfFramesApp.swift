import SwiftUI

@main
struct LotsOfFramesApp: App {
    var body: some Scene {
        WindowGroup {
            Group {
                if ProcessInfo.processInfo.arguments.contains("--uitesting") { EditorView() }
                else { ProjectsView() }
            }.tint(Color(red: 0.76, green: 0.30, blue: 0.17)) }
    }
}
