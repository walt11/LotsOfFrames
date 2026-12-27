import SwiftUI

extension CollageTemplate {
    private static func paper(_ x: Double, _ y: Double, _ w: Double, _ h: Double, _ angle: Double, _ accent: PhotoAccent, _ color: Paint, torn: Bool = false) -> TemplateSlot {
        TemplateSlot(x:x,y:y,width:w,height:h,style:torn ? .tornPaper : .solid,angle:angle,accent:accent,accentColor:color,borderWidth:16)
    }
    private static func box(_ x: Double, _ y: Double, _ w: Double, _ h: Double) -> TemplateSlot {
        TemplateSlot(x:x+w/2,y:y+h/2,width:w,height:h,style:.solid,borderWidth:5)
    }
    static let scrapbook: [Self] = {
        let pink = Paint(0.88,0.50,0.53), teal = Paint(0.26,0.62,0.65), gold = Paint(0.83,0.70,0.34), olive = Paint(0.49,0.54,0.32)
        let warm = Paint(0.94,0.87,0.76), lavender = Paint(0.90,0.86,0.95), sage = Paint(0.85,0.88,0.80)
        return [
            Self(id:"washi-weekend",name:"Washi Weekend",format:.square,slots:[paper(0.27,0.28,0.33,0.32,-7,.tape,pink),paper(0.73,0.27,0.32,0.31,6,.tape,teal),paper(0.27,0.73,0.32,0.31,4,.tape,gold),paper(0.73,0.73,0.32,0.32,-5,.tape,pink)],background:warm,ink:.white,collection:.scrapbook,texture:.kraft),
            Self(id:"pinboard",name:"Pinned Memories",format:.portrait,slots:[paper(0.27,0.22,0.32,0.23,0,.pin,olive,torn:true),paper(0.73,0.22,0.32,0.23,0,.pin,olive,torn:true),paper(0.27,0.51,0.32,0.23,0,.pin,olive,torn:true),paper(0.73,0.51,0.32,0.23,0,.pin,olive,torn:true),paper(0.27,0.80,0.32,0.23,0,.pin,olive,torn:true),paper(0.73,0.80,0.32,0.23,0,.pin,olive,torn:true)],background:sage,ink:.white,collection:.scrapbook,texture:.linen),
            Self(id:"paper-pile",name:"Paper Pile",format:.square,slots:[paper(0.28,0.40,0.35,0.47,-12,.tape,gold),paper(0.72,0.43,0.33,0.48,10,.tape,pink),paper(0.50,0.62,0.39,0.36,-3,.clip,teal)],background:lavender,ink:.white,collection:.scrapbook),
            Self(id:"travel-journal",name:"Travel Journal",format:.portrait,slots:[paper(0.32,0.24,0.40,0.27,-5,.tape,gold),paper(0.73,0.28,0.28,0.24,7,.clip,teal),paper(0.28,0.60,0.28,0.26,-7,.pin,pink,torn:true),paper(0.66,0.65,0.38,0.27,4,.tape,teal)],background:warm,ink:.white,collection:.scrapbook,captions:[TemplateCaption(text:"places we went",x:0.5,y:0.89,width:0.66,fontSize:40,paper:Paint.cream)],texture:.ruled),
            Self(id:"little-notes",name:"Little Notes",format:.portrait,slots:[paper(0.29,0.25,0.33,0.29,-6,.clip,teal),paper(0.73,0.30,0.29,0.26,8,.pin,pink,torn:true),paper(0.34,0.70,0.34,0.28,4,.tape,gold)],background:sage,ink:.white,collection:.scrapbook,captions:[TemplateCaption(text:"a few\nfavorite things",x:0.74,y:0.72,width:0.25,fontSize:42,paper:Paint(0.97,0.81,0.80))],texture:.linen),
            Self(id:"memory-board",name:"Memory Board",format:.square,slots:(0..<9).map { index in
                let row = index/3, col = index%3
                return paper(0.20+Double(col)*0.30,0.20+Double(row)*0.30,0.22,0.21,Double(index%3-1)*5,index%2 == 0 ? .tape : .pin,[pink,teal,gold][index%3],torn:index%2 == 1)
            },background:Paint(0.83,0.87,0.92),ink:.white,collection:.scrapbook)
        ]
    }()
    static func monthlyTitle(year: Int, format: CanvasFormat) -> String {
        format == .square ? "TWELVE MONTHS   /   \(year)" : "My Year in Photos  \(year)"
    }

    static let monthly: [Self] = {
        let months = ["January", "February", "March", "April", "May", "June",
                      "July", "August", "September", "October", "November", "December"]
        let year = Calendar(identifier: .gregorian).component(.year, from: Date())
        func layout(_ id: String, _ name: String, _ format: CanvasFormat, columns: Int,
                    spacing: Double, width: Double, height: Double, rowStep: Double,
                    background: Paint, placeholder: Paint, ink: Paint, face: Typeface,
                    design: WallpaperDesign? = nil) -> Self {
            let story = format == .story
            let square = format == .square
            let title = monthlyTitle(year: year, format: format)
            var captions = [TemplateCaption(text: title, x: 0.5, y: story ? 0.105 : 0.073,
                                            width: 0.90, fontSize: square ? 46 : 68, typeface: face, color: ink)]
            var slots: [TemplateSlot] = []
            for (index, month) in months.enumerated() {
                let x = 0.5 + (Double(index % columns) - Double(columns - 1) / 2) * spacing
                let top = (story ? 0.162 : 0.14) + Double(index / columns) * rowStep
                slots.append(TemplateSlot(x: x, y: top + height / 2, width: width, height: height,
                                          style: .none, borderWidth: 0))
                captions.append(TemplateCaption(text: square ? month.uppercased() : month,
                                                x: x, y: top + height + (story ? 0.019 : 0.025),
                                                width: width, fontSize: square ? 24 : 34,
                                                typeface: square ? .avenir : face, color: ink))
            }
            return Self(id: id, name: name, format: format, slots: slots, background: background,
                        ink: ink, collection: .monthly, captions: captions, design: design,
                        emptyFrameColor: placeholder)
        }
        return [
            layout("monthly-portrait", "A Photo a Month", .portrait, columns: 3,
                   spacing: 0.309, width: 0.285, height: 0.144, rowStep: 0.211,
                   background: Paint(0.975, 0.964, 0.92), placeholder: Paint(0.55, 0.64, 0.56),
                   ink: Paint(0.13, 0.27, 0.22), face: .baskerville),
            layout("monthly-square", "Twelve Months", .square, columns: 4,
                   spacing: 0.235, width: 0.217, height: 0.217, rowStep: 0.283,
                   background: Paint(1, 0.94, 0.895), placeholder: Paint(0.77, 0.48, 0.39),
                   ink: Paint(0.37, 0.15, 0.11), face: .futura),
            layout("monthly-story", "Starlit Year", .story, columns: 3,
                   spacing: 0.279, width: 0.255, height: 0.14, rowStep: 0.185,
                   background: WallpaperDesign.starlitLibrary.base, placeholder: Paint(0.175, 0.174, 0.245),
                   ink: .white, face: .didot, design: .starlitLibrary)
        ]
    }()

    static let booksRead: Self = {
        // Four columns of 2:3 covers on a Story canvas, filled in reading order.
        let width = 0.184
        let height = width * CanvasFormat.story.ratio * 1.5
        let covers = (0..<16).map { index in
            TemplateSlot(x: 0.5 + (Double(index % 4) - 1.5) * 0.204,
                         y: 0.52 + (Double(index / 4) - 1.5) * 0.1665,
                         width: width, height: height, style: .none, borderWidth: 0)
        }
        let year = Calendar(identifier: .gregorian).component(.year, from: Date())
        let sky = WallpaperDesign.starlitLibrary
        return Self(id: "books-read", name: "Books Read", format: .story, slots: covers,
                    background: sky.base, ink: sky.accent, collection: .clean,
                    captions: [
                        TemplateCaption(text: "Books Read in \(year)", x: 0.5, y: 0.115, width: 0.93,
                                        fontSize: 86, typeface: .didot, color: .white),
                        TemplateCaption(text: "My reading journal", x: 0.5, y: 0.884, width: 0.78,
                                        fontSize: 32, typeface: .typewriter, color: .white)
                    ], design: sky, emptyFrameColor: Paint(0.175, 0.174, 0.245))
    }()

    static let cleanGrids: [Self] = {
        let white = Paint.white
        return [
            Self(id:"center-note",name:"Center Note",format:.square,slots:[box(0.07,0.07,0.42,0.42),box(0.51,0.07,0.42,0.42),box(0.07,0.51,0.42,0.42),box(0.51,0.51,0.42,0.42)],background:white,ink:white,collection:.clean,captions:[TemplateCaption(text:"our story",x:0.50,y:0.50,width:0.25,fontSize:42,paper:white)]),
            booksRead,
            Self(id:"love-mosaic",name:"Love Mosaic",format:.square,slots:(1..<9).map { index in box(0.07+Double(index%3)*0.29,0.07+Double(index/3)*0.29,0.27,0.27) },background:white,ink:white,collection:.clean,captions:[TemplateCaption(text:"LO\nVE",x:0.205,y:0.205,width:0.20,fontSize:72)]),
            Self(id:"hero-caption",name:"A Moment",format:.portrait,slots:[box(0.07,0.26,0.86,0.65)],background:white,ink:white,collection:.clean,captions:[TemplateCaption(text:"a moment to remember",x:0.5,y:0.14,width:0.76,fontSize:42)]),
            Self(id:"yours-mine",name:"Yours & Mine",format:.square,slots:[box(0.07,0.07,0.41,0.41),box(0.52,0.52,0.41,0.41)],background:white,ink:white,collection:.clean,captions:[TemplateCaption(text:"your name",x:0.73,y:0.275,width:0.36,fontSize:40),TemplateCaption(text:"my name",x:0.275,y:0.73,width:0.36,fontSize:40)]),
            Self(id:"balanced-trio",name:"Balanced Trio",format:.square,slots:[box(0.07,0.07,0.42,0.86),box(0.51,0.07,0.42,0.53),box(0.51,0.62,0.42,0.31)],background:white,ink:white,collection:.clean),
            Self(id:"together",name:"Together",format:.portrait,slots:[box(0.07,0.07,0.42,0.86),box(0.51,0.07,0.42,0.86)],background:white,ink:white,collection:.clean,captions:[TemplateCaption(text:"you\n&\nme",x:0.50,y:0.50,width:0.24,fontSize:48,paper:white)]),
            Self(id:"offset-four",name:"Offset Four",format:.square,slots:[box(0.07,0.07,0.32,0.42),box(0.41,0.07,0.52,0.42),box(0.07,0.51,0.52,0.42),box(0.61,0.51,0.32,0.42)],background:white,ink:white,collection:.clean),
            Self(id:"feature-strip",name:"Feature Strip",format:.square,slots:[box(0.07,0.07,0.56,0.86),box(0.65,0.07,0.28,0.273),box(0.65,0.363,0.28,0.273),box(0.65,0.656,0.28,0.274)],background:white,ink:white,collection:.clean),
            Self(id:"wide-finale",name:"Wide Finale",format:.square,slots:[box(0.07,0.07,0.55,0.42),box(0.64,0.07,0.29,0.42),box(0.07,0.51,0.86,0.42)],background:white,ink:white,collection:.clean)
        ]
    }()
}

extension CollageTemplate {
    static let photoPiles: [Self] = {
        let cream = Paint(0.96,0.93,0.87), gray = Paint(0.86,0.86,0.87), blush = Paint(0.95,0.87,0.84)
        let sage = Paint(0.86,0.90,0.84), blue = Paint(0.85,0.90,0.94)
        let tape = Paint(0.80,0.69,0.51), pink = Paint(0.91,0.55,0.59), teal = Paint(0.39,0.70,0.72)
        func print(_ x: Double, _ y: Double, _ w: Double, _ h: Double, _ angle: Double = 0, _ accent: PhotoAccent? = nil, _ color: Paint = Paint(0.80,0.69,0.51), torn: Bool = false) -> TemplateSlot {
            TemplateSlot(x:x,y:y,width:w,height:h,style:torn ? .tornPaper : .solid,angle:angle,accent:accent,accentColor:color,borderWidth:12)
        }
        func layout(_ id: String, _ name: String, _ slots: [TemplateSlot], _ background: Paint, _ format: CanvasFormat = .square) -> Self {
            Self(id:id,name:name,format:format,slots:slots,background:background,ink:.white,collection:.scrapbook)
        }
        let item0: Self = layout("scattered-weekend","Scattered Weekend",[
                print(0.25,0.32,0.32,0.31,-16,.tape),print(0.72,0.31,0.32,0.38,9,.tape),
                print(0.48,0.53,0.35,0.47,-3,.tape),print(0.28,0.76,0.29,0.24,-12),print(0.73,0.76,0.31,0.25,8)],cream)
        let item1: Self = layout("memory-rosette","Memory Rosette",[
                print(0.43,0.24,0.29,0.25,-12,.tape),print(0.69,0.27,0.27,0.28,12,.tape),
                print(0.76,0.52,0.28,0.29,-8),print(0.66,0.75,0.30,0.27,-10,.tape),
                print(0.40,0.76,0.29,0.28,-17),print(0.24,0.56,0.28,0.30,14,.tape),
                print(0.25,0.31,0.29,0.26,4),print(0.49,0.50,0.31,0.32,0)],gray)
        let item2: Self = layout("three-on-the-table","Three on the Table",[
                print(0.25,0.50,0.30,0.43,9),print(0.75,0.50,0.30,0.43,-6),
                print(0.50,0.50,0.42,0.46,-13)],blush,.landscape)
        let item3: Self = layout("washi-five","Washi Five",[
                print(0.25,0.26,0.31,0.28,-4,.tape,teal),print(0.66,0.27,0.32,0.32,-13,.tape,tape),
                print(0.73,0.65,0.28,0.38,5,.tape,pink),print(0.32,0.69,0.43,0.28,3,.tape,tape),
                print(0.49,0.48,0.25,0.22,7,.tape,pink)],blue)
        let item4: Self = layout("clipped-collection","Clipped Collection",[
                print(0.28,0.26,0.32,0.31,0,.clip,teal),print(0.73,0.28,0.29,0.30,-10,.tape,tape),
                print(0.26,0.70,0.26,0.27,-13,.tape,pink),print(0.45,0.73,0.25,0.26,12,.tape,tape),
                print(0.73,0.70,0.32,0.27,0,.clip,teal)],cream)
        let item5: Self = layout("loose-leaf-six","Loose Leaf Six",[
                print(0.27,0.20,0.33,0.20,-9,nil,tape,torn:true),print(0.74,0.24,0.29,0.27,2,nil,tape,torn:true),
                print(0.26,0.51,0.28,0.28,-4,nil,tape,torn:true),print(0.71,0.56,0.35,0.20,8,nil,tape,torn:true),
                print(0.30,0.81,0.32,0.20,3,nil,tape,torn:true),print(0.75,0.82,0.27,0.18,-5,nil,tape,torn:true)],gray,.portrait)
        let item6: Self = layout("color-tape-six","Color Tape Six",(0..<6).map { i in
                print(0.22+Double(i%3)*0.28,0.29+Double(i/3)*0.42,0.23,0.29,[-5.0,4,-3,3,-6,5][i],.tape,[teal,pink,tape][i%3])
            },cream)
        let item7: Self = layout("tucked-together","Tucked Together",[
                print(0.25,0.53,0.31,0.38,-18),print(0.73,0.54,0.31,0.38,17),
                print(0.49,0.31,0.43,0.34,-8),print(0.49,0.69,0.35,0.32,7)],sage)
        let confettiAngles: [Double] = [-8,5,-3,6,-6,9,-4,7,-5,4,-7,2]
        var confetti: [TemplateSlot] = []
        for i in 0..<12 {
            let x = 0.20 + Double(i % 3) * 0.30
            let y = 0.15 + Double(i / 3) * 0.23
            let accent: PhotoAccent? = i % 3 == 0 ? .tape : nil
            let color: Paint = [tape,pink,teal][i % 3]
            confetti.append(print(x,y,0.22,0.17,confettiAngles[i],accent,color))
        }
        let item8 = layout("photo-confetti","Photo Confetti",confetti,blush,.portrait)
        let item9: Self = layout("diary-stack","Diary Stack",[
                print(0.32,0.23,0.36,0.24,-10,.tape),print(0.69,0.28,0.32,0.29,10,.tape),
                print(0.28,0.54,0.32,0.27,7),print(0.70,0.60,0.34,0.27,-8),
                print(0.47,0.79,0.42,0.25,-4,.clip,teal)],blue,.portrait)
        return [item0, item1, item2, item3, item4, item5, item6, item7, item8, item9]
    }()
}

extension CollageTemplate {
    enum GridOrientation: String, CaseIterable {
        case auto = "Auto", portrait = "Portrait", landscape = "Landscape"

        var aspect: Double? {
            switch self {
            case .auto: nil
            case .portrait: 3.0 / 4.0
            case .landscape: 4.0 / 3.0
            }
        }
    }

    /// Work in units of canvas height so horizontal and vertical gaps match in pixels.
    static func automaticGrid(count: Int, format: CanvasFormat, wallpaper: WallpaperSize,
                              orientation: GridOrientation = .auto, spacingPercent: Double = 1.4) -> Self {
        precondition(count > 0)
        let ratio = format == .wallpaper ? wallpaper.ratio : format.ratio
        // Existing projects may exceed the builder's 100-photo limit.
        let limit = 0.8 / (ceil(sqrt(Double(count))) + 1)
        let gap = min(limit, min(4, max(0, spacingPercent)) / 100) * min(1, ratio)
        let slots: [TemplateSlot]
        if let aspect = orientation.aspect {
            slots = fixedAspectGrid(count: count, ratio: ratio, aspect: aspect, gap: gap)
        } else {
            slots = balancedGrid(count: count, ratio: ratio, gap: gap)
        }
        return Self(id: "grid-builder-\(count)", name: "\(count)-Photo Grid", format: format,
                    slots: slots, background: .white, ink: .white, collection: .clean,
                    emptyFrameColor: Paint(0.52, 0.61, 0.67))
    }

    /// Size the largest uniform frames that fit, centering any shorter final row.
    private static func fixedAspectGrid(count: Int, ratio: Double, aspect: Double, gap: Double) -> [TemplateSlot] {
        var best = (columns: 1, rows: count, height: 0.0)
        for columns in 1...count {
            let rows = (count + columns - 1) / columns
            let width = (ratio - gap) / Double(columns) - gap
            let height = min(width / aspect, (1 - gap) / Double(rows) - gap)
            if height > best.height { best = (columns, rows, height) }
        }
        let width = best.height * aspect
        return (0..<count).map { index in
            let row = index / best.columns
            let columns = min(best.columns, count - row * best.columns)
            let x = Double(index % best.columns) - Double(columns - 1) / 2
            let y = Double(row) - Double(best.rows - 1) / 2
            return TemplateSlot(x: 0.5 + x * (width + gap) / ratio, y: 0.5 + y * (best.height + gap),
                                width: width / ratio, height: best.height, style: .none, borderWidth: 0)
        }
    }

    /// Auto expands shorter rows to fill the available space.
    private static func balancedGrid(count: Int, ratio: Double, gap: Double) -> [TemplateSlot] {
        func score(_ rows: Int) -> Double {
            let columns = count / rows
            let extra = count % rows
            func cost(_ n: Int) -> Double {
                let aspect = ratio * Double(rows) / Double(n)
                return pow(log(aspect), 2)
            }
            let regular = Double((rows - extra) * columns) * cost(columns)
            let wider = Double(extra * (columns + 1)) * cost(columns + 1)
            return (regular + wider) / Double(count) + (extra == 0 ? 0 : 0.06)
        }
        let rows = (1...count).min { score($0) < score($1) } ?? 1
        let maxColumns = (count + rows - 1) / rows
        let gap = min(gap, 0.8 / Double(rows + 1), 0.8 * ratio / Double(maxColumns + 1))
        let dx = gap / ratio
        let h = (1 - gap) / Double(rows) - gap
        var slots: [TemplateSlot] = []
        for row in 0..<rows {
            let columns = count / rows + (row < count % rows ? 1 : 0)
            let w = (1 - dx) / Double(columns) - dx
            for col in 0..<columns {
                slots.append(TemplateSlot(x: dx + w / 2 + Double(col) * (w + dx),
                                          y: gap + h / 2 + Double(row) * (h + gap),
                                          width: w, height: h, style: .none, borderWidth: 0))
            }
        }
        return slots
    }
}
