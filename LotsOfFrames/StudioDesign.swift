import SwiftUI

/// Shared visual language for the library, workspace, and editing tools.
enum StudioDesign {
    static let accent = Color(red: 0.76, green: 0.30, blue: 0.17)
    static let workspace = Color(red: 0.93, green: 0.94, blue: 0.95)
    static let surface = Color.white
    static let ink = Color(red: 0.12, green: 0.17, blue: 0.20)
}

struct StudioPrimaryButton: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.headline).frame(maxWidth: .infinity).padding(.vertical, 16)
            .foregroundStyle(.white).background(StudioDesign.accent, in: RoundedRectangle(cornerRadius: 16))
            .opacity(configuration.isPressed ? 0.75 : 1)
    }
}

struct StudioTool: View {
    let title: String
    let symbol: String
    var active = false
    @Environment(\.dynamicTypeSize) private var typeSize
    var body: some View {
        VStack(spacing: 5) {
            Image(systemName: symbol).font(.system(size: 21, weight: .medium)).frame(height: 25)
            Text(title).font(.caption.weight(.semibold)).minimumScaleFactor(typeSize.isAccessibilitySize ? 1 : 0.85).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
        }.frame(maxWidth: .infinity).frame(minHeight: 54)
            .foregroundStyle(StudioDesign.accent)
            .background(active ? StudioDesign.accent.opacity(0.09) : .clear, in: RoundedRectangle(cornerRadius: 12))
            .contentShape(Rectangle())
    }
}

struct StudioSearch: View {
    let prompt: String
    @Binding var text: String
    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
            TextField(prompt, text: $text).autocorrectionDisabled()
            if !text.isEmpty {
                Button { text = "" } label: { Image(systemName: "xmark.circle.fill").frame(width: 44, height: 44) }.accessibilityLabel("Clear search")
            }
        }.padding(13).background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 14))
    }
}

struct StudioChoice: View {
    let title: String
    let detail: String
    let symbol: String
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            HStack(spacing: 16) {
                Image(systemName: symbol).font(.title2).frame(width: 48, height: 48)
                    .background(StudioDesign.accent.opacity(0.09), in: RoundedRectangle(cornerRadius: 12))
                VStack(alignment: .leading, spacing: 4) {
                    Text(title).font(.headline).foregroundStyle(StudioDesign.ink)
                    Text(detail).font(.subheadline).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right").font(.caption.weight(.bold))
            }.padding(16).background(.white, in: RoundedRectangle(cornerRadius: 18))
                .overlay(RoundedRectangle(cornerRadius: 18).stroke(.black.opacity(0.06)))
        }.buttonStyle(.plain).accessibilityLabel(title)
    }
}
