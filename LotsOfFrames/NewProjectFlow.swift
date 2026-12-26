import SwiftUI

/// Setup is deliberately two steps: choose the destination, then the starting layout.
struct NewProjectFlow: View {
    @Binding var name: String
    @Binding var format: CanvasFormat
    @Binding var wallpaper: WallpaperSize
    let blank: () -> Void
    let template: () -> Void
    @State private var step = 0
    @FocusState private var naming: Bool
    private func dimensions(_ item: CanvasFormat) -> String {
        switch item {
        case .portrait: "4:5"
        case .story: "9:16"
        case .square: "1:1"
        case .landscape: "4:3"
        case .wallpaper: "Screen size"
        }
    }
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                HStack(spacing: 8) {
                    ForEach(0..<2) { index in
                        Capsule().fill(index <= step ? StudioDesign.accent : Color(.systemGray5)).frame(height: 4)
                    }
                }.accessibilityLabel("Step \(step + 1) of 2")
                VStack(alignment: .leading, spacing: 8) {
                    Text(step == 0 ? "Where will it live?" : "How would you like to start?")
                        .font(.largeTitle.bold()).foregroundStyle(StudioDesign.ink)
                    Text(step == 0 ? "Choose a canvas for your collage. You can change it later." : "Begin with a clean canvas or make a ready-made layout your own.")
                        .font(.subheadline).foregroundStyle(.secondary)
                }
                if step == 0 {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 135))], spacing: 10) {
                        ForEach(CanvasFormat.allCases, id: \.self) { item in
                            Button { format = item } label: {
                                HStack(spacing: 8) {
                                    RoundedRectangle(cornerRadius: 2)
                                        .stroke(lineWidth: 1.5)
                                        .frame(width: 19 * min(item.ratio, 1), height: 19 / max(item.ratio, 1))
                                    VStack(alignment: .leading) {
                                        Text(item.rawValue).font(.subheadline.weight(.semibold))
                                        Text(dimensions(item)).font(.caption).foregroundStyle(.secondary)
                                    }.fixedSize(horizontal: false, vertical: true)
                                    Spacer(minLength: 0)
                                    if format == item { Image(systemName: "checkmark.circle.fill") }
                                }.padding(14).frame(maxWidth: .infinity, minHeight: 52)
                                    .background(format == item ? StudioDesign.accent.opacity(0.1) : .white, in: RoundedRectangle(cornerRadius: 14))
                                    .overlay(RoundedRectangle(cornerRadius: 14).stroke(format == item ? StudioDesign.accent : .black.opacity(0.08)))
                            }.buttonStyle(.plain).accessibilityLabel(item.rawValue).accessibilityValue(dimensions(item)).accessibilityAddTraits(format == item ? .isSelected : [])
                        }
                    }
                    if format != .wallpaper {
                        Text("Exports at \(1800) × \(Int((1800 / format.ratio).rounded())) pixels")
                            .font(.subheadline).foregroundStyle(.secondary)
                    }
                    if format == .wallpaper {
                        VStack(alignment: .leading, spacing: 16) {
                            WallpaperControls(size: $wallpaper)
                            CanvasSizePreview(format: format, wallpaper: wallpaper)
                            NavigationLink { WallpaperSetupHelp().navigationTitle("Wallpaper alignment") } label: { Label("Wallpaper alignment tips", systemImage: "info.circle") }
                        }.padding(16).background(.white, in: RoundedRectangle(cornerRadius: 20))
                    }
                } else {
                    Button { naming = false; withAnimation { step = 0 } } label: {
                        HStack {
                            Label(format.rawValue, systemImage: "aspectratio")
                            Spacer()
                            Text("Change").bold()
                        }.frame(minHeight: 44)
                    }.accessibilityLabel("Change canvas").accessibilityValue(format.rawValue)
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Project name (optional)").font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                        TextField("Untitled project", text: $name).focused($naming).submitLabel(.done).onSubmit { naming = false }
                            .padding(14).background(.white, in: RoundedRectangle(cornerRadius: 12))
                    }
                    StudioChoice(title: "Blank canvas", detail: "Add your own photos, text, and stickers.", symbol: "rectangle.badge.plus") { naming = false; blank() }
                    StudioChoice(title: "Choose a template", detail: "Browse layouts with frames ready to fill.", symbol: "square.grid.2x2") { naming = false; template() }
                }
            }.padding(24).frame(maxWidth: 700).frame(maxWidth: .infinity)
        }.background(StudioDesign.workspace).scrollDismissesKeyboard(.interactively)
            .safeAreaInset(edge: .bottom) {
                if step == 0 {
                    Button("Continue") { withAnimation { step = 1 } }.buttonStyle(StudioPrimaryButton()).padding(20).background(.regularMaterial)
                } else if naming {
                    Button("Done naming") { naming = false }.padding().frame(maxWidth: .infinity).background(.regularMaterial)
                }
            }
    }
}
