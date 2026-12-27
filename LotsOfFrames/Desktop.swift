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

#if targetEnvironment(macCatalyst)
enum Desk {
    static let ink = Color(red: 0.13, green: 0.16, blue: 0.20)
    static let muted = Color(red: 0.36, green: 0.40, blue: 0.46)
    static let paper = Color(red: 0.969, green: 0.973, blue: 0.98)
    static let line = Color.black.opacity(0.105)
    static let selected = StudioDesign.accent.opacity(0.11)
    static let label = Font.system(size: 15, weight: .medium)
    static let small = Font.system(size: 14)
    static func heading(_ text: String) -> some View {
        Text(text.uppercased()).font(.system(size: 12, weight: .bold)).tracking(1.2).foregroundStyle(muted)
    }
    static func pixels(_ size: CGSize) -> String { "\(Int(size.width)) × \(Int(size.height)) px" }
}

struct DeskButton: ButtonStyle {
    var strong = false
    var selected = false
    var bordered = false
    @Environment(\.isEnabled) private var enabled
    func makeBody(configuration: Configuration) -> some View {
        Chrome(label: configuration.label, pressed: configuration.isPressed, strong: strong,
               selected: selected, bordered: bordered).opacity(enabled ? 1 : 0.38)
    }
    private struct Chrome: View {
        let label: ButtonStyle.Configuration.Label
        let pressed, strong, selected, bordered: Bool
        @State private var hovering = false
        var body: some View {
            label.font(Desk.label).lineLimit(1).padding(.horizontal, strong ? 14 : 9)
                .frame(minWidth: 34, minHeight: 34)
                .foregroundStyle(strong ? Color.white : selected ? StudioDesign.accent : Desk.ink)
                .background(strong ? StudioDesign.accent : selected ? Desk.selected : bordered ? .white : .clear)
                .overlay(Color.black.opacity(pressed ? 0.12 : hovering ? 0.055 : 0).allowsHitTesting(false))
                .clipShape(RoundedRectangle(cornerRadius: 7))
                .overlay(RoundedRectangle(cornerRadius: 7).stroke(bordered ? Desk.line : .clear))
                .contentShape(Rectangle()).onHover { hovering = $0 }
        }
    }
}

struct DeskSearch: View {
    let prompt: String
    @Binding var text: String
    var body: some View {
        HStack(spacing: 7) {
            Image(systemName: "magnifyingglass").foregroundStyle(Desk.muted)
            TextField(prompt, text: $text).textFieldStyle(.plain).autocorrectionDisabled()
            if !text.isEmpty {
                Button { text = "" } label: { Image(systemName: "xmark.circle.fill") }
                    .buttonStyle(.plain).accessibilityLabel("Clear search")
            }
        }.font(Desk.small).padding(.horizontal, 10).frame(height: 34)
            .background(.white, in: RoundedRectangle(cornerRadius: 7))
            .overlay(RoundedRectangle(cornerRadius: 7).stroke(Desk.line))
    }
}

struct PhoneWallpaperPreset: Identifiable {
    let name: String
    let size: WallpaperSize
    var id: String { "\(size.width)x\(size.height)" }

    init(_ name: String, _ width: Int, _ height: Int) {
        self.name = name
        size = WallpaperSize(width: width, height: height)
    }

    static let iPhones: [Self] = [
        .init("iPhone 17 / 17 Pro / 16 Pro", 1206, 2622),
        .init("iPhone 17 Pro Max / 16 Pro Max", 1320, 2868),
        .init("iPhone Air", 1260, 2736),
        .init("iPhone 16 / 15 / 15 Pro / 14 Pro", 1179, 2556),
        .init("iPhone 16 Plus / 15 Plus / 15 Pro Max / 14 Pro Max", 1290, 2796),
        .init("iPhone 16e / 14 / 13 / 12", 1170, 2532),
        .init("iPhone 14 Plus / 13 Pro Max / 12 Pro Max", 1284, 2778),
        .init("iPhone 13 mini / 12 mini", 1080, 2340),
        .init("iPhone SE (2nd and 3rd generation)", 750, 1334)
    ]
    static let otherPhones: [Self] = [
        .init("Full HD", 1080, 1920),
        .init("Full HD+", 1080, 2400),
        .init("QHD+", 1440, 3200)
    ]
}

struct PhoneWallpaperMenu: View {
    var selected: WallpaperSize?
    let choose: (WallpaperSize) -> Void

    private func choices(_ presets: [PhoneWallpaperPreset]) -> some View {
        ForEach(presets) { preset in
            Button { choose(preset.size) } label: {
                let label = "\(preset.name)  ·  \(Desk.pixels(preset.size.size))"
                if preset.size == selected {
                    Label(label, systemImage: "checkmark")
                } else {
                    Text(label)
                }
            }
        }
    }

    var body: some View {
        Menu {
            Section("iPhone") { choices(PhoneWallpaperPreset.iPhones) }
            Section("Other phones") { choices(PhoneWallpaperPreset.otherPhones) }
        } label: {
            HStack(spacing: 8) {
                Label("Phone wallpaper", systemImage: "iphone")
                Image(systemName: "chevron.down").font(.caption)
            }.font(Desk.label).foregroundStyle(StudioDesign.accent).padding(.vertical, 6)
        }.help("Choose a phone’s wallpaper dimensions").accessibilityIdentifier("phoneWallpaper")
    }
}

struct DeskFormatPicker: View {
    @Binding var format: CanvasFormat
    let wallpaper: WallpaperSize
    var body: some View {
        ForEach(CanvasFormat.allCases, id: \.self) { item in
            Button {
                format = item
            } label: {
                HStack(spacing: 9) {
                    RoundedRectangle(cornerRadius: 2).stroke(lineWidth: 1.4)
                        .frame(width: 19 * min(1, item.ratio), height: 19 / max(1, item.ratio)).frame(width: 22)
                    Text(item == .wallpaper ? "Wallpaper" : item.rawValue)
                    Spacer()
                    Text(ratio(item)).font(Desk.small).foregroundStyle(Desk.muted)
                    Image(systemName: "checkmark").opacity(format == item ? 1 : 0)
                }
            }.buttonStyle(DeskButton(selected: format == item))
                .accessibilityAddTraits(format == item ? .isSelected : [])
        }
    }
    private func ratio(_ item: CanvasFormat) -> String {
        switch item {
        case .portrait: "4:5"
        case .square: "1:1"
        case .landscape: "4:3"
        case .story: "9:16"
        case .wallpaper: format == .wallpaper ? Desk.pixels(wallpaper.size) : "Custom"
        }
    }
}

struct DesktopSetup: View {
    @Binding var name: String
    @Binding var format: CanvasFormat
    @Binding var wallpaper: WallpaperSize
    let blank: () -> Void
    let template: () -> Void
    private var size: CGSize {
        format == .wallpaper ? wallpaper.size : CGSize(width: 1800, height: (1800 / format.ratio).rounded())
    }
    var body: some View {
        VStack(spacing: 0) {
            Divider()
            HStack(spacing: 0) {
                ScrollView {
                    VStack(alignment: .leading, spacing: 8) {
                        Desk.heading("Project name")
                        TextField("Untitled project", text: $name).textFieldStyle(.roundedBorder).padding(.bottom, 16)
                        Desk.heading("Canvas")
                        DeskFormatPicker(format: $format, wallpaper: wallpaper)
                        PhoneWallpaperMenu(selected: format == .wallpaper ? wallpaper : nil) { size in
                            wallpaper = size
                            format = .wallpaper
                        }
                        if format == .wallpaper {
                            WallpaperControls(size: $wallpaper)
                            NavigationLink("Wallpaper alignment tips") { WallpaperSetupHelp() }
                        }
                    }.padding(20)
                }.frame(maxWidth: 315)
                Divider()
                VStack(spacing: 18) {
                    GeometryReader { proxy in
                        let scale = min(proxy.size.width / size.width, proxy.size.height / size.height)
                        Rectangle().fill(.white).frame(width: size.width * scale, height: size.height * scale)
                            .shadow(color: .black.opacity(0.13), radius: 9, y: 4)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                    }
                    Text(Desk.pixels(size)).font(Desk.small.monospacedDigit()).foregroundStyle(Desk.muted)
                }.padding(34).background(Desk.paper)
            }
            Divider()
            HStack {
                Spacer()
                Button("Browse templates", action: template).buttonStyle(DeskButton(bordered: true))
                Button("Create blank canvas", action: blank).buttonStyle(DeskButton(strong: true)).keyboardShortcut(.defaultAction)
            }.padding(16)
        }.background(.white)
    }
}

extension View {
    @ViewBuilder func desktopSheet(width: CGFloat = 860, height: CGFloat = 650) -> some View {
        if #available(macCatalyst 18, *) {
            self.frame(width: min(width, UIScreen.main.bounds.width * 0.86),
                       height: min(height, UIScreen.main.bounds.height * 0.79)).presentationSizing(.fitted)
        } else { self }
    }
}
#endif
