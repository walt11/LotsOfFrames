import SwiftUI

struct TornPaper: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let tooth = max(1, min(rect.width, rect.height) * 0.012)
        path.move(to: CGPoint(x: rect.minX, y: rect.minY + tooth))
        let edges: [(CGPoint, CGPoint, CGVector)] = [
            (CGPoint(x:rect.minX,y:rect.minY+tooth), CGPoint(x:rect.maxX,y:rect.minY+tooth), CGVector(dx:0,dy:1)),
            (CGPoint(x:rect.maxX-tooth,y:rect.minY), CGPoint(x:rect.maxX-tooth,y:rect.maxY), CGVector(dx:-1,dy:0)),
            (CGPoint(x:rect.maxX,y:rect.maxY-tooth), CGPoint(x:rect.minX,y:rect.maxY-tooth), CGVector(dx:0,dy:-1)),
            (CGPoint(x:rect.minX+tooth,y:rect.maxY), CGPoint(x:rect.minX+tooth,y:rect.minY), CGVector(dx:1,dy:0))
        ]
        for (start, end, normal) in edges {
            let length = hypot(end.x-start.x, end.y-start.y)
            let count = max(2, Int(length / (tooth*1.8)))
            for index in 0...count {
                let f = CGFloat(index)/CGFloat(count)
                let jitter = (sin(CGFloat(index)*2.7)+cos(CGFloat(index)*1.3))*tooth*0.45
                path.addLine(to: CGPoint(x:start.x+(end.x-start.x)*f+normal.dx*jitter,y:start.y+(end.y-start.y)*f+normal.dy*jitter))
            }
        }
        path.closeSubpath(); return path
    }
}
struct PhotoAccentView: View {
    let accent: PhotoAccent
    let color: Color
    let unit: CGFloat
    var body: some View {
        GeometryReader { proxy in
            Group {
                switch accent {
                case .tape:
                    TornPaper().fill(color.opacity(0.78))
                        .overlay { Rectangle().fill(.white.opacity(0.12)).padding(.vertical, 5 * unit) }
                        .frame(width: 115 * unit, height: 34 * unit).rotationEffect(.degrees(-13))
                        .position(x: proxy.size.width * 0.47, y: 4 * unit)
                case .stripedTape:
                    TornPaper().fill(color.opacity(0.85))
                        .overlay {
                            Canvas { context, size in
                                var stripes = Path()
                                for i in -2..<12 {
                                    let x = CGFloat(i) * size.width / 8
                                    stripes.move(to: CGPoint(x: x, y: 0))
                                    stripes.addLine(to: CGPoint(x: x + size.height, y: size.height))
                                }
                                context.stroke(stripes, with: .color(.white.opacity(0.55)), lineWidth: 5 * unit)
                            }.clipShape(TornPaper())
                        }
                        .frame(width: 115 * unit, height: 34 * unit).rotationEffect(.degrees(-13))
                        .position(x: proxy.size.width * 0.47, y: 4 * unit)
                case .photoCorners:
                    Path { path in
                        let w = proxy.size.width, h = proxy.size.height, d = min(40 * unit, min(w, h) * 0.25)
                        for corner in 0..<4 {
                            let x: CGFloat = corner % 2 == 0 ? 0 : w
                            let y: CGFloat = corner < 2 ? 0 : h
                            let dx: CGFloat = corner % 2 == 0 ? d : -d
                            let dy: CGFloat = corner < 2 ? d : -d
                            path.move(to: CGPoint(x: x, y: y))
                            path.addLine(to: CGPoint(x: x + dx, y: y))
                            path.addLine(to: CGPoint(x: x, y: y + dy)); path.closeSubpath()
                        }
                    }.fill(color).shadow(color: .black.opacity(0.2), radius: 2 * unit, y: unit)
                case .binderClip:
                    RoundedRectangle(cornerRadius: 5 * unit).fill(color)
                        .overlay(alignment: .top) {
                            RoundedRectangle(cornerRadius: 8 * unit).stroke(color.opacity(0.8), lineWidth: 3 * unit)
                                .frame(width: 24 * unit, height: 33 * unit).offset(y: -24 * unit)
                        }
                        .overlay(alignment: .bottom) { Capsule().fill(.white.opacity(0.4)).frame(height: 3 * unit) }
                        .frame(width: 48 * unit, height: 28 * unit)
                        .shadow(color: .black.opacity(0.2), radius: 2 * unit, y: 3 * unit)
                        .position(x: proxy.size.width * 0.5, y: 5 * unit)
                case .bow:
                    Path { path in
                        path.move(to: CGPoint(x: 45, y: 26))
                        path.addCurve(to: CGPoint(x: 45, y: 26), control1: CGPoint(x: -15, y: -20), control2: CGPoint(x: -12, y: 65))
                        path.addCurve(to: CGPoint(x: 45, y: 26), control1: CGPoint(x: 105, y: -20), control2: CGPoint(x: 102, y: 65))
                        path.move(to: CGPoint(x: 40, y: 26)); path.addLines([CGPoint(x: 20, y: 65), CGPoint(x: 35, y: 59), CGPoint(x: 44, y: 68), CGPoint(x: 49, y: 26)])
                        path.closeSubpath()
                        path.move(to: CGPoint(x: 45, y: 26)); path.addLines([CGPoint(x: 65, y: 65), CGPoint(x: 68, y: 52), CGPoint(x: 80, y: 53), CGPoint(x: 50, y: 26)])
                        path.closeSubpath()
                    }.fill(color)
                        .overlay { Circle().fill(color).overlay(Circle().stroke(.white.opacity(0.3), lineWidth: 2)).frame(width: 16, height: 16).position(x: 45, y: 26) }
                        .frame(width: 90, height: 70).scaleEffect(unit)
                        .position(x: proxy.size.width * 0.5, y: 10 * unit)
                case .heartSeal, .waxSeal:
                    Image(systemName: accent == .heartSeal ? "heart.fill" : "seal.fill")
                        .resizable().scaledToFit().foregroundStyle(color)
                        .overlay {
                            if accent == .waxSeal {
                                Circle().stroke(.white.opacity(0.4), lineWidth: 2 * unit).padding(8 * unit)
                                Image(systemName: "leaf.fill").resizable().scaledToFit().foregroundStyle(.white.opacity(0.5)).padding(15 * unit)
                            }
                        }
                        .frame(width: 54 * unit, height: 54 * unit)
                        .shadow(color: .black.opacity(0.2), radius: 2 * unit, y: 3 * unit)
                        .rotationEffect(.degrees(-12))
                        .position(x: proxy.size.width * 0.8, y: proxy.size.height - 5 * unit)
                case .pin:
                    Circle().fill(LinearGradient(colors: [color, color.opacity(0.8), .black.opacity(0.5)], startPoint: .topLeading, endPoint: .bottomTrailing))
                        .overlay(alignment: .topLeading) { Circle().fill(.white.opacity(0.6)).frame(width: 5*unit,height:5*unit).offset(x:5*unit,y:4*unit) }
                        .frame(width: 24 * unit, height: 24 * unit)
                        .shadow(color:.black.opacity(0.3),radius:3*unit,y:4*unit)
                        .position(x: proxy.size.width * 0.5, y: 4 * unit)
                case .clip:
                    Capsule().stroke(color, lineWidth: 5 * unit)
                        .overlay { Capsule().stroke(color.opacity(0.8), lineWidth: 3 * unit).padding(7 * unit).offset(y: -5 * unit) }
                        .frame(width: 28 * unit, height: 74 * unit).rotationEffect(.degrees(8))
                        .shadow(color:.black.opacity(0.2),radius:1*unit,y:2*unit)
                        .position(x: proxy.size.width * 0.72, y: 8 * unit)
                }
            }
        }.allowsHitTesting(false)
    }
}
struct PaperTextureView: View {
    let texture: PaperTexture
    var body: some View {
        Canvas { context, size in
            guard texture != .plain else { return }
            let spacing: CGFloat = texture == .ruled ? size.width / 22 : size.width / 90
            var lines = Path()
            for index in 0...max(1,Int(size.height / max(1, spacing))) {
                let y = CGFloat(index)*spacing
                lines.move(to: CGPoint(x:0,y:y)); lines.addLine(to: CGPoint(x:size.width,y:y))
            }
            context.stroke(lines, with:.color(.black.opacity(texture == .ruled ? 0.10 : 0.035)), lineWidth: max(0.3,size.width/1400))
            if texture == .linen {
                var vertical = Path()
                for index in 0...90 {
                    let x = CGFloat(index)*spacing
                    vertical.move(to: CGPoint(x:x,y:0)); vertical.addLine(to: CGPoint(x:x,y:size.height))
                }
                context.stroke(vertical,with:.color(.white.opacity(0.18)),lineWidth:max(0.4,size.width/1000))
            }
            if texture == .kraft {
                // One combined path draws all fibers in a single fill.
                var fibers = Path()
                let r = max(0.4,size.width/1000)
                for index in 0..<750 {
                    let x = CGFloat((index*73)%997)/997*size.width
                    let y = CGFloat((index*137)%991)/991*size.height
                    fibers.addEllipse(in: CGRect(x:x,y:y,width:r,height:r))
                }
                context.fill(fibers,with:.color(.black.opacity(0.08)))
            }
        }
    }
}

enum CollageObject: String, Codable, CaseIterable {
    case circle = "Circle", square = "Square", rounded = "Rounded square", triangle = "Triangle", diamond = "Diamond", heart = "Heart", star = "Star"
    case sparkle = "Sparkles", flower = "Flower", leaf = "Leaf", sun = "Sun", moon = "Moon", cloud = "Cloud", bolt = "Lightning", arrow = "Arrow", butterfly = "Butterfly"
    case oval = "Oval", rectangle = "Rectangle", capsule = "Capsule", pentagon = "Pentagon", hexagon = "Hexagon", octagon = "Octagon", badge = "Scalloped badge", shield = "Shield"
    case balloon = "Balloon", gift = "Gift", crown = "Crown", rainbow = "Rainbow", snowflake = "Snowflake", flame = "Flame", drop = "Raindrop", paw = "Paw print", music = "Music note", camera = "Camera", airplane = "Airplane", umbrella = "Umbrella", pin = "Pushpin", clip = "Paper clip", key = "Key", book = "Book", mug = "Coffee cup", spark = "Starburst"
    case cross = "Cross"
    case tape = "Tape strip", note = "Paper note", emoji = "Emoji"
    var isShape: Bool { [.circle, .square, .rounded, .triangle, .diamond, .heart, .star, .oval, .rectangle, .capsule, .pentagon, .hexagon, .octagon, .badge, .shield].contains(self) }
    var symbol: String {
        switch self {
        case .cross: "cross.fill"
        case .oval: "oval.fill"
        case .rectangle: "rectangle.fill"
        case .capsule: "capsule.fill"
        case .pentagon: "pentagon.fill"
        case .hexagon: "hexagon.fill"
        case .octagon: "octagon.fill"
        case .badge: "seal.fill"
        case .shield: "shield.fill"
        case .balloon: "balloon.fill"
        case .gift: "gift.fill"
        case .crown: "crown.fill"
        case .rainbow: "rainbow"
        case .snowflake: "snowflake"
        case .flame: "flame.fill"
        case .drop: "drop.fill"
        case .paw: "pawprint.fill"
        case .music: "music.note"
        case .camera: "camera.fill"
        case .airplane: "airplane"
        case .umbrella: "umbrella.fill"
        case .pin: "pin.fill"
        case .clip: "paperclip"
        case .key: "key.fill"
        case .book: "book.fill"
        case .mug: "cup.and.saucer.fill"
        case .spark: "sparkle"
        case .circle: "circle.fill"
        case .square: "square.fill"
        case .rounded: "app.fill"
        case .triangle: "triangle.fill"
        case .diamond: "diamond.fill"
        case .heart: "heart.fill"
        case .star: "star.fill"
        case .sparkle: "sparkles"
        case .flower: "camera.macro"
        case .leaf: "leaf.fill"
        case .sun: "sun.max.fill"
        case .moon: "moon.fill"
        case .cloud: "cloud.fill"
        case .bolt: "bolt.fill"
        case .arrow: "arrow.right"
        case .butterfly: "sparkles"
        case .tape: "rectangle.fill"
        case .note: "note"
        case .emoji: "face.smiling"
        }
    }
    func layer(emoji: String = "😊") -> CollageLayer {
        var layer = CollageLayer()
        layer.object = self; layer.width = 0.24; layer.textColor = .peach
        layer.text = emoji
        if self == .tape { layer.objectStretch = 0.28 }
        if [.oval, .rectangle, .capsule].contains(self) { layer.objectStretch = 0.65 }
        return layer
    }
}
struct CollageObjectView: View {
    let layer: CollageLayer
    let width: CGFloat
    var body: some View {
        let object = layer.object ?? .circle
        Group {
            if object == .emoji {
                Text(layer.text).font(.system(size: width * 0.82)).minimumScaleFactor(0.1).lineLimit(1)
                    .frame(width: width, height: width)
            } else if object == .cross {
                CrossSticker().fill(layer.textColor.color)
            } else if object == .butterfly {
                ZStack {
                    ForEach(0..<4) { index in
                        Ellipse().fill(layer.textColor.color)
                            .frame(width: width * 0.43, height: width * (index < 2 ? 0.55 : 0.37))
                            .rotationEffect(.degrees(index % 2 == 0 ? -30 : 30))
                            .offset(x: width * (index % 2 == 0 ? -0.22 : 0.22), y: width * (index < 2 ? -0.16 : 0.21))
                    }
                    Capsule().fill(layer.textColor.color).frame(width: width * 0.09, height: width * 0.7)
                }
            } else if object == .tape || object == .note {
                TornPaper().fill(layer.textColor.color)
                    .overlay { if object == .tape { Rectangle().fill(.white.opacity(0.15)).padding(.vertical, width * 0.03) } }
            } else {
                if object.isShape {
                    Image(systemName: layer.objectOutline == true ? String(object.symbol.dropLast(5)) : object.symbol)
                        .resizable().foregroundStyle(layer.textColor.color)
                } else {
                    Image(systemName: object.symbol).resizable().scaledToFit().foregroundStyle(layer.textColor.color)
                }
            }
        }
        .frame(width: width, height: width * (layer.objectStretch ?? 1))
        .opacity(layer.objectOpacity ?? 1)
    }
}
struct ObjectLibrary: View {
    let insert: (CollageLayer) -> Void
    @State private var category = "Shapes"
    @State private var customEmoji = ""
    private let emojis = ["😊","🥰","😂","😎","🥳","😍","❤️","💕","✨","🌸","🌼","🌻","🍃","🌿","🦋","🌈","☀️","🌙","⭐️","🎉","🎀","🧸","☕️","🍒","🍋","🐾","🐶","🐱","🏝️","📍","✈️","🎵"]
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Text("Little things that make it yours").font(.title2.weight(.semibold))
                Text("Add a sticker, then move, resize, or rotate it on your canvas. Tap its pencil to adjust color, size, and opacity.").font(.subheadline).foregroundStyle(.secondary)
                Picker("Sticker category", selection: $category) {
                    ForEach(["Shapes", "Emojis", "Decorations"], id: \.self) { Text($0) }
                }.pickerStyle(.segmented)
                if category == "Emojis" {
                    HStack {
                        TextField("Paste or type an emoji", text: $customEmoji).textFieldStyle(.roundedBorder)
                        Button("Add") { insert(CollageObject.emoji.layer(emoji: String(customEmoji.prefix(8)))) }
                            .disabled(customEmoji.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 60))], spacing: 14) {
                        ForEach(emojis, id: \.self) { emoji in
                            Button { insert(CollageObject.emoji.layer(emoji: emoji)) } label: {
                                Text(emoji).font(.system(size: 36)).frame(width: 60, height: 60)
                            }.accessibilityLabel("Add " + emoji)
                        }
                    }
                } else {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 90))], spacing: 16) {
                        ForEach(CollageObject.allCases.filter { $0 != .emoji && $0.isShape == (category == "Shapes") }, id: \.self) { object in
                            Button { insert(object.layer()) } label: {
                                VStack(spacing: 12) {
                                    CollageObjectView(layer: object.layer(), width: 48).frame(height: 55)
                                    Text(object.rawValue).font(.caption).foregroundStyle(.primary)
                                }.frame(maxWidth: .infinity).padding(.vertical, 14)
                                    .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 12))
                            }.buttonStyle(.plain).accessibilityIdentifier("insert-" + object.rawValue)
                        }
                    }
                }
            }.padding(20)
        }
    }
}

/// Uses the actual decoration renderer so the list matches the finished photo.
struct PhotoDecorationPreview: View {
    let accent: PhotoAccent?
    let color: Color
    var body: some View {
        RoundedRectangle(cornerRadius: 2).fill(Color(red: 0.81, green: 0.85, blue: 0.80))
            .overlay(RoundedRectangle(cornerRadius: 2).stroke(.white, lineWidth: 3))
            .overlay { if let accent { PhotoAccentView(accent: accent, color: color, unit: 0.42) } }
            .frame(width: 66, height: 44).padding(.vertical, 18).padding(.horizontal, 8)
            .accessibilityHidden(true)
    }
}
struct PhotoDecorationList: View {
    @Binding var selection: PhotoAccent?
    let color: Color
    var body: some View {
        ForEach([nil] + PhotoAccent.allCases.map(Optional.some), id: \.self) { accent in
            Button { selection = accent } label: {
                HStack(spacing: 14) {
                    PhotoDecorationPreview(accent: accent, color: color)
                    Text(accent?.title ?? "None").foregroundStyle(.primary)
                    Spacer()
                    if selection == accent { Image(systemName: "checkmark").foregroundStyle(Color.accentColor) }
                }.contentShape(Rectangle())
            }.buttonStyle(.plain)
                .accessibilityLabel(accent?.title ?? "None")
                .accessibilityAddTraits(selection == accent ? [.isSelected] : [])
        }
    }
}

struct CrossSticker: Shape {
    func path(in rect: CGRect) -> Path {
        let points: [CGPoint] = [
            CGPoint(x: 0.39, y: 0), CGPoint(x: 0.61, y: 0),
            CGPoint(x: 0.61, y: 0.28), CGPoint(x: 0.91, y: 0.28),
            CGPoint(x: 0.91, y: 0.48), CGPoint(x: 0.61, y: 0.48),
            CGPoint(x: 0.61, y: 1), CGPoint(x: 0.39, y: 1),
            CGPoint(x: 0.39, y: 0.48), CGPoint(x: 0.09, y: 0.48),
            CGPoint(x: 0.09, y: 0.28), CGPoint(x: 0.39, y: 0.28)
        ]
        var path = Path()
        path.addLines(points.map { CGPoint(x: rect.minX + $0.x * rect.width, y: rect.minY + $0.y * rect.height) })
        path.closeSubpath()
        return path
    }
}
