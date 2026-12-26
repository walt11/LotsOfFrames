#if targetEnvironment(macCatalyst)
import SwiftUI
import UniformTypeIdentifiers

@MainActor
final class DesktopDelegate: UIResponder, UIApplicationDelegate {
    private static var updater: NSObject?
    static var updatesAvailable: Bool { updater != nil }
    static func checkForUpdates() {
        _ = updater?.perform(NSSelectorFromString("check"))
    }

    func application(_ application: UIApplication, didFinishLaunchingWithOptions options: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        guard let path = Bundle.main.builtInPlugInsURL?.appendingPathComponent("Updates.bundle"),
              let type = Bundle(url: path)?.principalClass as? NSObject.Type else { return true }
        Self.updater = type.init()
        UIMenuSystem.main.setNeedsRebuild()
        return true
    }

    override func buildMenu(with builder: UIMenuBuilder) {
        super.buildMenu(with: builder)
        guard builder.system == .main, let updater = Self.updater else { return }
        let defaults = UserDefaults.standard
        func toggle(_ title: String, key: String, selector: String, initial: Bool) -> UIAction {
            let value = defaults.object(forKey: key) as? Bool ?? initial
            return UIAction(title: title, state: value ? .on : .off) { _ in
                _ = updater.perform(NSSelectorFromString(selector), with: NSNumber(value: !value))
                UIMenuSystem.main.setNeedsRebuild()
            }
        }
        let check = UIAction(title: "Check for Updates…") { _ in
            Self.checkForUpdates()
        }
        let settings = UIMenu(title: "Software Updates", children: [
            toggle("Check Daily", key: "SUEnableAutomaticChecks", selector: "setChecks:", initial: true),
            toggle("Download Automatically", key: "SUAutomaticallyUpdate", selector: "setDownloads:", initial: false)
        ])
        builder.insertSibling(UIMenu(options: .displayInline, children: [check, settings]), afterMenu: .about)
    }
}

struct DesktopImage: FileDocument, Transferable {
    var data: Data
    static var readableContentTypes: [UTType] { [.image] }
    init(data: Data) { self.data = data }
    init(configuration: ReadConfiguration) throws {
        guard let data = configuration.file.regularFileContents else { throw CocoaError(.fileReadCorruptFile) }
        self.data = data
    }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(importedContentType: .image) { DesktopImage(data: $0) }
    }
}
#endif
