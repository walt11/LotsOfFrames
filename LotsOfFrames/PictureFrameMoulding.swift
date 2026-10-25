import SwiftUI

/// Resolution-independent molding; used by swatches, the editor, and PNG export.
struct PictureFrameMoulding: View {
    let style: PhotoBorderStyle
    let thickness: CGFloat
    let corner: CGFloat
    let mat: Color
    private var finish: FrameFinish { FrameFinish(style) }
    private var outer: RoundedRectangle { RoundedRectangle(cornerRadius: corner + thickness, style: .continuous) }
    private var rail: CGFloat { thickness * (style == .gold ? 0.76 : 0.65) }
    var body: some View {
        ZStack {
            outer.fill(mat)
            // Broad face with a light upper-left edge and shaded lower-right edge.
            outer.strokeBorder(
                LinearGradient(colors: finish.face, startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: rail)
            outer.strokeBorder(finish.dark, lineWidth: thickness * 0.055)
            outer.inset(by: thickness * 0.055).strokeBorder(
                LinearGradient(colors: [finish.light, finish.base, finish.dark], startPoint: .topLeading, endPoint: .bottomTrailing),
                lineWidth: thickness * 0.10)
            // Fine concentric grain follows the wood rails and their mitered corners.
            if style == .oak || style == .walnut {
                ForEach(0..<7) { line in
                    outer.inset(by: thickness * (0.19 + CGFloat(line) * 0.055))
                        .strokeBorder(line.isMultiple(of: 2) ? finish.dark.opacity(0.26) : finish.light.opacity(0.35), lineWidth: thickness * 0.012)
                }
            }
            if style == .gold || style == .silver {
                outer.inset(by: thickness * 0.23).strokeBorder(finish.dark.opacity(0.65), lineWidth: thickness * 0.035)
                outer.inset(by: thickness * 0.28).strokeBorder(finish.light, lineWidth: thickness * 0.045)
                outer.inset(by: thickness * 0.38).strokeBorder(finish.dark.opacity(0.45), lineWidth: thickness * 0.018)
            }
            // Raised inner lip and a narrow shadow falling onto the mat.
            outer.inset(by: rail - thickness * 0.10)
                .strokeBorder(LinearGradient(colors: [finish.dark, finish.light], startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: thickness * 0.10)
            outer.inset(by: rail).strokeBorder(.black.opacity(0.18), lineWidth: thickness * 0.045)
            // A cut mat edge around the photo opening.
            outer.inset(by: thickness * 0.93)
                .strokeBorder(LinearGradient(colors: [.black.opacity(0.22), .white.opacity(0.7)], startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: thickness * 0.07)
        }
    }
}

private struct FrameFinish {
    let base: Color
    let light: Color
    let dark: Color
    let face: [Color]
    init(_ style: PhotoBorderStyle) {
        let values: (UInt, UInt, UInt)
        switch style {
        case .oak: values = (0xB78D5A, 0xE6C99A, 0x75502F)
        case .walnut: values = (0x68442F, 0xAA7C55, 0x302019)
        case .gold: values = (0xAF8540, 0xF5DEA0, 0x655024)
        case .silver: values = (0xA6ADB1, 0xF4F5F2, 0x535C64)
        case .galleryBlack: values = (0x292A29, 0x535650, 0x0D100F)
        default: values = (0xE8E5DE, 0xFFFFFF, 0xAAA69D)
        }
        func color(_ hex: UInt) -> Color {
            Color(red: Double((hex >> 16) & 255) / 255, green: Double((hex >> 8) & 255) / 255, blue: Double(hex & 255) / 255)
        }
        base = color(values.0); light = color(values.1); dark = color(values.2)
        face = style == .gold || style == .silver ? [dark, base, light, base, light, dark] : [light, base, base, dark]
    }
}
