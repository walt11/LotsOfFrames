import SwiftUI

/// Original, recolorable line-art frames. Geometry stays crisp at export resolution.
struct DecorativeFrame: View {
    let style: PhotoBorderStyle
    let color: Color
    let thickness: CGFloat
    var body: some View {
        Canvas { context, size in
            if style == .woven || style == .braided {
                drawTextileFrame(context: &context, size: size, color: color, thickness: thickness, braided: style == .braided)
                return
            }
            let t = max(0.1, thickness)
            let bounds = CGRect(origin: .zero, size: size)
            let line = max(0.35, t * 0.075)
            func stroke(_ path: Path, _ width: CGFloat = 1) {
                context.stroke(path, with: .color(color), style: StrokeStyle(lineWidth: line * width, lineCap: .round, lineJoin: .round))
            }
            func rect(_ inset: CGFloat) -> Path { Path(roundedRect: bounds.insetBy(dx: inset, dy: inset), cornerRadius: style == .ornate ? t * 0.28 : 0) }
            if style == .beadedOval {
                stroke(Path(ellipseIn: bounds.insetBy(dx: t * 0.87, dy: t * 0.87)), 1.4)
                stroke(Path(ellipseIn: bounds.insetBy(dx: t * 0.68, dy: t * 0.68)))
                let rx = (size.width - t) / 2, ry = (size.height - t) / 2
                let count = max(16, Int(.pi * (rx + ry) / (t * 0.55)))
                for i in 0..<count {
                    let angle = CGFloat(i) * 2 * .pi / CGFloat(count)
                    let point = CGPoint(x: size.width / 2 + rx * cos(angle), y: size.height / 2 + ry * sin(angle))
                    let bead = CGRect(x: point.x - t * 0.19, y: point.y - t * 0.19, width: t * 0.38, height: t * 0.38)
                    stroke(Path(ellipseIn: bead))
                }
            } else {
                stroke(rect(t * 0.90), 1.3)
                stroke(rect(t * 0.72))
                // Work in a local coordinate system along each side, pointing outward.
                let edges: [(CGPoint, CGVector, CGVector, CGFloat)] = [
                    (CGPoint(x: t, y: t * 0.65), CGVector(dx: 1, dy: 0), CGVector(dx: 0, dy: -1), size.width - 2*t),
                    (CGPoint(x: size.width-t*0.65, y: t), CGVector(dx: 0, dy: 1), CGVector(dx: 1, dy: 0), size.height - 2*t),
                    (CGPoint(x: size.width-t, y: size.height-t*0.65), CGVector(dx: -1, dy: 0), CGVector(dx: 0, dy: 1), size.width - 2*t),
                    (CGPoint(x: t*0.65, y: size.height-t), CGVector(dx: 0, dy: -1), CGVector(dx: -1, dy: 0), size.height - 2*t)
                ]
                for (origin, direction, normal, length) in edges {
                    func point(_ along: CGFloat, _ out: CGFloat) -> CGPoint {
                        CGPoint(x: origin.x + direction.dx * along + normal.dx * out, y: origin.y + direction.dy * along + normal.dy * out)
                    }
                    let count = max(1, Int(length / (t * (style == .ornate ? 2.3 : 0.95))))
                    let step = max(0, length) / CGFloat(count)
                    for i in 0..<count {
                        let start = CGFloat(i) * step
                        var p = Path()
                        switch style {
                        case .scalloped:
                            p.move(to: point(start, 0))
                            p.addCurve(to: point(start+step, 0), control1: point(start, t*0.65), control2: point(start+step, t*0.65))
                        case .looped:
                            p.move(to: point(start, 0))
                            p.addCurve(to: point(start+step*0.55, t*0.48), control1: point(start+step*0.9, -t*0.15), control2: point(start+step*0.9, t*0.6))
                            p.addCurve(to: point(start+step, 0), control1: point(start+step*0.1, t*0.6), control2: point(start+step*0.1, -t*0.15))
                        case .postage:
                            p.move(to: point(start, t*0.45)); p.addLine(to: point(start+step*0.2, t*0.45))
                            p.addCurve(to: point(start+step*0.8, t*0.45), control1: point(start+step*0.2, 0), control2: point(start+step*0.8, 0))
                            p.addLine(to: point(start+step, t*0.45))
                        case .artDeco:
                            p.move(to: point(start, t*0.1)); p.addLine(to: point(start+step*0.5, t*0.48))
                            p.addLine(to: point(start+step, t*0.1))
                        default:
                            p.move(to: point(start, 0))
                            p.addCurve(to: point(start+step*0.5, t*0.42), control1: point(start+step*0.15, -t*0.35), control2: point(start+step*0.7, t*0.75))
                            p.addCurve(to: point(start+step*0.5, t*0.1), control1: point(start+step*0.2, t*0.48), control2: point(start+step*0.25, t*0.08))
                            p.move(to: point(start+step*0.5, t*0.1))
                            p.addCurve(to: point(start+step, 0), control1: point(start+step*0.7, t*0.35), control2: point(start+step*0.8, -t*0.2))
                        }
                        stroke(p)
                    }
                }
                if style == .artDeco || style == .ornate {
                    for corner in [CGPoint(x:t*0.55,y:t*0.55), CGPoint(x:size.width-t*0.55,y:t*0.55), CGPoint(x:t*0.55,y:size.height-t*0.55), CGPoint(x:size.width-t*0.55,y:size.height-t*0.55)] {
                        let r = t*0.3
                        if style == .ornate { stroke(Path(ellipseIn: CGRect(x:corner.x-r,y:corner.y-r,width:r*2,height:r*2))) }
                        else {
                            var p = Path(); p.move(to: CGPoint(x:corner.x,y:corner.y-r))
                            p.addLine(to: CGPoint(x:corner.x+r,y:corner.y)); p.addLine(to: CGPoint(x:corner.x,y:corner.y+r))
                            p.addLine(to: CGPoint(x:corner.x-r,y:corner.y)); p.closeSubpath(); stroke(p)
                        }
                    }
                }
            }
        }.allowsHitTesting(false)
    }
}


// Continuous rope follows the entire rounded perimeter, including the corners.
private func drawTextileFrame(context: inout GraphicsContext, size: CGSize, color: Color, thickness: CGFloat, braided: Bool) {
    let t = max(0.5, min(thickness, min(size.width, size.height) / 4))
    let a = t * 0.5, r = t * 0.65
    let horizontal = max(0, size.width - 2*a - 2*r)
    let vertical = max(0, size.height - 2*a - 2*r)
    let arc = CGFloat.pi * r / 2
    let lengths = [horizontal, vertical, horizontal, vertical]
    let starts = [CGPoint(x:a+r,y:a), CGPoint(x:size.width-a,y:a+r),
                  CGPoint(x:size.width-a-r,y:size.height-a), CGPoint(x:a,y:size.height-a-r)]
    let directions = [CGVector(dx:1,dy:0), CGVector(dx:0,dy:1), CGVector(dx:-1,dy:0), CGVector(dx:0,dy:-1)]
    let normals = [CGVector(dx:0,dy:-1), CGVector(dx:1,dy:0), CGVector(dx:0,dy:1), CGVector(dx:-1,dy:0)]
    let centers = [CGPoint(x:size.width-a-r,y:a+r), CGPoint(x:size.width-a-r,y:size.height-a-r),
                   CGPoint(x:a+r,y:size.height-a-r), CGPoint(x:a+r,y:a+r)]
    let perimeter = 2 * (horizontal + vertical) + 4 * arc
    func point(_ distance: CGFloat, _ offset: CGFloat) -> CGPoint {
        var d = distance.truncatingRemainder(dividingBy: perimeter)
        if d < 0 { d += perimeter }
        for side in 0..<4 {
            if d <= lengths[side] {
                return CGPoint(x:starts[side].x+directions[side].dx*d+normals[side].dx*offset,
                               y:starts[side].y+directions[side].dy*d+normals[side].dy*offset)
            }
            d -= lengths[side]
            if d <= arc {
                let angle = -CGFloat.pi/2 + CGFloat(side)*CGFloat.pi/2 + d/r
                return CGPoint(x:centers[side].x+(r+offset)*cos(angle), y:centers[side].y+(r+offset)*sin(angle))
            }
            d -= arc
        }
        return starts[0]
    }
    let repeats = max(4, Int((perimeter / (t * (braided ? 2.5 : 2.8))).rounded()))
    let period = perimeter / CGFloat(repeats)
    let strands = braided ? 3 : 2

    let strandWidth = t * (braided ? 0.29 : 0.39)
    func phase(_ distance: CGFloat, _ strand: Int) -> CGFloat {
        distance / period * 2 * .pi + CGFloat(strand) * 2 * .pi / CGFloat(strands)
    }
    func strandPath(_ strand: Int, from start: CGFloat, to end: CGFloat) -> Path {
        var path = Path()
        let samples = max(8, Int(ceil((end-start)/period*80)))
        for index in 0...samples {
            let d = start + (end-start)*CGFloat(index)/CGFloat(samples)
            let p = point(d, sin(phase(d,strand))*t*0.25)
            if index == 0 { path.move(to:p) } else { path.addLine(to:p) }
        }
        return path
    }
    func draw(_ path: Path) {
        context.stroke(path, with:.color(color), style:StrokeStyle(lineWidth:strandWidth,lineCap:.butt,lineJoin:.round))
        context.stroke(path, with:.color(.white), style:StrokeStyle(lineWidth:strandWidth-t*0.085,lineCap:.butt,lineJoin:.round))
    }
    for strand in 0..<strands {
        var path = strandPath(strand, from:0, to:perimeter)
        path.closeSubpath()
        draw(path)
    }
    // Redraw the front strand only around crossings, leaving continuous clean outlines.
    for first in 0..<strands {
        for second in (first+1)..<strands {
            let phaseA = CGFloat(first)*2 * .pi/CGFloat(strands)
            let phaseB = CGFloat(second)*2 * .pi/CGFloat(strands)
            for crossing in -2...(repeats*2+2) {
                let angle = (.pi-phaseA-phaseB)/2 + CGFloat(crossing) * .pi
                let distance = angle/(2 * .pi)*period
                guard distance >= 0 && distance < perimeter else { continue }
                let front = cos(phase(distance,first)) > cos(phase(distance,second)) ? first : second
                let extent = period * (braided ? 0.09 : 0.13)
                draw(strandPath(front, from:distance-extent, to:distance+extent))
            }
        }
    }
}
