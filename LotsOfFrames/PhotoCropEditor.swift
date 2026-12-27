import SwiftUI

struct PhotoCropPreview: View {
    let image: UIImage
    @Binding var crop: PhotoCrop
    @GestureState private var drag: CGSize = .zero
    @GestureState private var magnification: Double = 1
    var oval = false
    var previewWidth: CGFloat = 220
    var previewHeight: CGFloat = 240
    private var displayWidth: CGFloat { min(previewWidth, previewHeight * (crop.fixedRatio ?? crop.shape.ratio(for: image.size))) }
    private func adjusted(translation: CGSize, scale: Double) -> PhotoCrop {
        var result = crop
        result.zoom = min(5, max(1, crop.zoom * scale))
        let geometry = result.geometry(image: image.size, width: displayWidth)
        let dx = (geometry.image.width - geometry.frame.width) / 2
        let dy = (geometry.image.height - geometry.frame.height) / 2
        if dx > 0 { result.x = min(1, max(-1, crop.x + translation.width / dx)) }
        if dy > 0 { result.y = min(1, max(-1, crop.y + translation.height / dy)) }
        return result
    }
    var body: some View {
        CroppedPhoto(image: image, crop: adjusted(translation: drag, scale: magnification), width: displayWidth)
            .clipShape(PhotoOpening(oval: oval, corner: 0))
            .overlay(PhotoOpening(oval: oval, corner: 0).stroke(.primary.opacity(0.3), lineWidth: 1))
            .contentShape(Rectangle())
            .gesture(DragGesture()
                .updating($drag) { value, state, _ in state = value.translation }
                .onEnded { crop = adjusted(translation: $0.translation, scale: 1) })
            .simultaneousGesture(MagnifyGesture()
                .updating($magnification) { value, state, _ in state = value.magnification }
                .onEnded { crop = adjusted(translation: .zero, scale: $0.magnification) })
            .frame(maxWidth: .infinity)
            .accessibilityLabel("Crop preview")
    }
}

struct PhotoCropEditor: View {
    let image: UIImage
    @Binding var crop: PhotoCrop
    var body: some View { controls }
    @ViewBuilder var controls: some View {
        Text("Your original photo stays intact.").font(.caption).foregroundStyle(.secondary)
        if crop.fixedRatio == nil {
            Picker("Crop shape", selection: $crop.shape) {
                ForEach(CropShape.allCases, id: \.self) { Text($0.rawValue).tag($0) }
            }
        } else { Text("The template keeps this frame’s shape fixed.").font(.caption).foregroundStyle(.secondary) }
        HStack { Text("Zoom"); Spacer(); Text(crop.zoom, format: .number.precision(.fractionLength(1))) + Text("×") }
        Slider(value: $crop.zoom, in: 1...5).accessibilityLabel("Photo zoom")
        Text("Horizontal crop").font(.subheadline)
        Slider(value: $crop.x, in: -1...1).accessibilityLabel("Horizontal crop")
        Text("Vertical crop").font(.subheadline)
        Slider(value: $crop.y, in: -1...1).accessibilityLabel("Vertical crop")
        Button("Reset crop") { let ratio = crop.fixedRatio; crop = PhotoCrop(); crop.fixedRatio = ratio }
    }
}

struct WallpaperControls: View {
    @Binding var size: WallpaperSize
    private enum Dimension: Hashable { case width, height }
    @FocusState private var focusedDimension: Dimension?
    var body: some View {
        #if targetEnvironment(macCatalyst)
        Button("Use this Mac’s display", systemImage: "display") { focusedDimension = nil; size = .thisDevice }
        #else
        Button("Use this device’s screen", systemImage: "iphone") { focusedDimension = nil; size = .thisDevice }
        #endif
        HStack {
            Text("Width (pixels)")
            TextField("Width", value: $size.width, format: .number.grouping(.never))
                .keyboardType(.numberPad).multilineTextAlignment(.trailing).accessibilityIdentifier("wallpaperWidth")
                .focused($focusedDimension, equals: .width)
            if focusedDimension == .width { dismissKeyboardButton }
        }
        HStack {
            Text("Height (pixels)")
            TextField("Height", value: $size.height, format: .number.grouping(.never))
                .keyboardType(.numberPad).multilineTextAlignment(.trailing).accessibilityIdentifier("wallpaperHeight")
                .focused($focusedDimension, equals: .height)
            if focusedDimension == .height { dismissKeyboardButton }
        }
        Button("Swap portrait / landscape", systemImage: "arrow.triangle.2.circlepath") {
            let previous = size.width; size.width = size.height; size.height = previous
        }
        Text("Canvas and export: \(Int(size.size.width)) × \(Int(size.size.height)) pixels. Use this device’s native screen size, or enter another device’s resolution (320–6000 pixels per side).").font(.caption).foregroundStyle(.secondary)
            .onChange(of: focusedDimension) { _, focus in
                // Show the value that will actually be used once editing ends.
                if focus == nil && size != size.clamped { size = size.clamped }
            }
    }
    private var dismissKeyboardButton: some View {
        Button("Done") {
            focusedDimension = nil
            UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
        }.buttonStyle(.borderless).accessibilityIdentifier("dismissDimensionKeyboard")
    }
}

import PhotosUI

struct HomeScreenGuide: Codable, Equatable {
    var screenshot: Data
    var size: WallpaperSize
    var visible = true
    var opacity = 0.35
    /// Name of the screenshot file inside the project folder; only set in stored project JSON.
    var screenshotFile: String?
}
struct HomeGuideEditor: View {
    @Binding var collage: Collage
    /// Applies a newly imported guide; the canvas switches to the screenshot's dimensions so it lines up.
    var applyGuide: (HomeScreenGuide) -> Void
    @State private var item: PhotosPickerItem?
    @State private var busy = false
    @State private var error: String?
    var body: some View {
        VStack(spacing:0) {
            CanvasView(collage:.constant(collage),selected:.constant(nil),editing:true)
                .frame(height:240).padding(12).allowsHitTesting(false)
            if let guide = collage.homeScreenGuide {
                Text("Canvas: \(guide.size.width) × \(guide.size.height) pixels").font(.caption.monospacedDigit()).foregroundStyle(.secondary)
            }
            Form {
                Section {
                    PhotosPicker(selection:$item,matching:.images) {
                        Label(busy ? "Loading screenshot…" : "Choose Home Screen screenshot",systemImage:"iphone")
                    }.disabled(busy)
                    Text("Use a full screenshot of your Home Screen. Show it faintly behind your photos, text, and objects while you arrange them. The canvas switches to the screenshot’s dimensions so it lines up exactly.").font(.caption).foregroundStyle(.secondary)
                    if busy { ProgressView() }
                    if let error { Text(error).foregroundStyle(.red) }
                }
                if collage.homeScreenGuide != nil {
                    Section {
                        Toggle("Show Home Screen screenshot",isOn:Binding(get:{ collage.homeScreenGuide?.visible ?? false },set:{ collage.homeScreenGuide?.visible = $0 }))
                            .accessibilityIdentifier("showHomeScreenshot")
                        Slider(value:Binding(get:{ collage.homeScreenGuide?.opacity ?? 0.35 },set:{ collage.homeScreenGuide?.opacity = $0 }),in:0.1...0.7) { Text("Screenshot opacity") }
                        Text("Turn this off to return to your selected background. Your background and collage stay unchanged. The screenshot is never exported.").font(.caption).foregroundStyle(.secondary)
                        Button("Remove screenshot",role:.destructive) { collage.homeScreenGuide = nil }
                    }
                }
            }
        }
        .onChange(of:item) { _, item in
            guard let item else { return }
            busy = true; error = nil
            Task {
                defer { busy = false; self.item = nil }
                do {
                    guard let data = try await item.loadTransferable(type:Data.self),
                          let size = ImagePipeline.dimensions(data), let preview = try? await ImagePipeline.load(data) else { throw CocoaError(.fileReadCorruptFile) }
                    applyGuide(HomeScreenGuide(screenshot:preview,
                        size:WallpaperSize(width:Int(size.width),height:Int(size.height)).clamped))
                } catch { self.error = "Could not load this screenshot. Please try another image." }
            }
        }
    }
}


struct WallpaperSetupHelp: View {
    var body: some View {
        List {
            Section("Before exporting") {
                Text("Choose Device wallpaper when creating a project (or later in the editor’s Canvas menu), then tap Use this device’s screen. LotsOfFrames exports at those exact pixel dimensions.")
                Text("For a Home Screen screenshot guide, use a screenshot from the same device and orientation. A different aspect ratio stretches the guide and will not align exactly.")
            }
            Section("When setting your wallpaper") {
                Text("1. Open Settings → Wallpaper and choose the exported image. For Home Screen only, use Customize Home Screen → Photo.")
                Text("2. Pinch closed to zoom out to the full image. If you need to reposition it, drag with two fingers. Compare the edges with your collage before accepting.")
                Text("3. Disable Blur on the Home Screen. If offered, turn off spatial/depth effects and Extend Wallpaper to keep the composition as static as possible.")
            }
            Section("Why alignment can change") {
                Text("iOS controls the final wallpaper crop and effects. LotsOfFrames cannot lock that crop or guarantee pixel-perfect placement after iOS applies it. Adding a fixed zoom correction would be unreliable across devices and wallpaper settings.")
                Text("If it still shifts, take a screenshot of the finished Home Screen, import it as your guide, and refine the collage against the actual result.")
                Link("Apple’s wallpaper setup guide", destination: URL(string: "https://support.apple.com/guide/iphone/iph4d0e6c351/ios")!)
            }
        }
    }
}
