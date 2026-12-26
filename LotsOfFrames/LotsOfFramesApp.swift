import SwiftUI

@main
struct LotsOfFramesApp: App {
    #if targetEnvironment(macCatalyst)
    @UIApplicationDelegateAdaptor(DesktopDelegate.self) private var delegate
    #endif
    var body: some Scene {
        WindowGroup {
            Group {
                if ProcessInfo.processInfo.arguments.contains("--uitesting") { EditorView() }
                else { ProjectsView() }
            }.tint(StudioDesign.accent) }
    }
}
