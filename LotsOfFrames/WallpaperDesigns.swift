import SwiftUI

/// Vector artwork shares one renderer between the gallery, canvas, and full-resolution export.
struct WallpaperDesign: Identifiable {
    let id: String
    let name: String
    let pattern: Int
    let base: Paint
    let accent: Paint
    var collection: String = "Everyday"
    var motifs: [String] = []
    var arrangement: Int = 0
    static let collections = ["Everyday", "Halloween", "Christmas", "Thanksgiving", "New Year’s", "Valentine’s Day", "Easter", "4th of July"]
    struct Border {
        let label: String
        let symbol: String
    }
    var border: Border?
    private static func journal(_ id: String, _ name: String, _ label: String, _ symbol: String) -> WallpaperDesign {
        WallpaperDesign(id: id, name: name, pattern: 7, base: Paint(0.047, 0.048, 0.107),
                        accent: Paint(0.98, 0.81, 0.49), border: Border(label: label, symbol: symbol))
    }
    static let starlitLibrary = journal("starlit-library", "Starlit Library", "Stars", "star.fill")
    static let journals: [WallpaperDesign] = [
        starlitLibrary,
        journal("golden-books", "Golden Books", "Books", "book.fill"),
        journal("crescent-moons", "Crescent Moons", "Moons", "moon.fill"),
        journal("golden-hearts", "Golden Hearts", "Hearts", "heart.fill"),
        journal("golden-flowers", "Golden Flowers", "Flowers", "camera.macro")
    ]
    static let all: [WallpaperDesign] = [
        .init(id: "sage-leaves", name: "Sage Leaves", pattern: 0, base: Paint(0.94, 0.95, 0.89), accent: Paint(0.40, 0.52, 0.39)),
        .init(id: "rose-garden", name: "Rose Garden", pattern: 6, base: Paint(0.98, 0.91, 0.89), accent: Paint(0.65, 0.38, 0.41), motifs: ["rose", "leaf"]),
        .init(id: "picnic", name: "Sunday Picnic", pattern: 1, base: Paint(1, 0.97, 0.90), accent: Paint(0.76, 0.44, 0.35)),
        .init(id: "blue-linen", name: "Blue Linen", pattern: 1, base: Paint(0.93, 0.96, 0.98), accent: Paint(0.38, 0.55, 0.68)),
        .init(id: "confetti", name: "Peach Confetti", pattern: 6, base: Paint(0.99, 0.94, 0.88), accent: Paint(0.75, 0.46, 0.32), motifs: ["confetti"]),
        .init(id: "lavender", name: "Lavender Dots", pattern: 2, base: Paint(0.95, 0.92, 0.98), accent: Paint(0.58, 0.48, 0.69)),
        .init(id: "tidal", name: "Tidal Blue", pattern: 3, base: Paint(0.88, 0.95, 0.95), accent: Paint(0.28, 0.55, 0.62)),
        .init(id: "dunes", name: "Desert Waves", pattern: 3, base: Paint(0.98, 0.92, 0.81), accent: Paint(0.73, 0.48, 0.31)),
        .init(id: "terracotta", name: "Terracotta Arches", pattern: 4, base: Paint(0.97, 0.90, 0.82), accent: Paint(0.69, 0.37, 0.27)),
        .init(id: "olive", name: "Olive Arches", pattern: 4, base: Paint(0.94, 0.94, 0.85), accent: Paint(0.49, 0.52, 0.32)),
        .init(id: "midnight", name: "Midnight Stars", pattern: 5, base: Paint(0.12, 0.17, 0.28), accent: Paint(0.89, 0.78, 0.53)),
        .init(id: "starlight", name: "Soft Starlight", pattern: 5, base: Paint(0.96, 0.93, 0.88), accent: Paint(0.63, 0.51, 0.32))
    ] + journals + additional
    static let additional: [WallpaperDesign] = [
        .init(id: "everyday-daisy-meadow", name: "Daisy Meadow", pattern: 6, base: Paint(0.9529, 0.9451, 0.8745), accent: Paint(0.3961, 0.5137, 0.3882), collection: "Everyday", motifs: ["daisy", "leaf"], arrangement: 0),
        .init(id: "everyday-wildflower-sprigs", name: "Wildflower Sprigs", pattern: 6, base: Paint(0.9686, 0.9137, 0.8980), accent: Paint(0.7098, 0.4627, 0.4980), collection: "Everyday", motifs: ["flower", "stem"], arrangement: 0),
        .init(id: "everyday-sunflower-sunday", name: "Sunflower Sunday", pattern: 6, base: Paint(1.0000, 0.9490, 0.8275), accent: Paint(0.7098, 0.5412, 0.2157), collection: "Everyday", motifs: ["sunflower", "leaf"], arrangement: 2),
        .init(id: "everyday-petal-parade", name: "Petal Parade", pattern: 6, base: Paint(0.9098, 0.9373, 0.9490), accent: Paint(0.3216, 0.4902, 0.5686), collection: "Everyday", motifs: ["flower", "daisy"], arrangement: 1),
        .init(id: "everyday-fern-study", name: "Fern Study", pattern: 6, base: Paint(0.94, 0.96, 0.9), accent: Paint(0.32, 0.49, 0.36), collection: "Everyday", motifs: ["fern"], arrangement: 0),
        .init(id: "everyday-eucalyptus-mist", name: "Eucalyptus Mist", pattern: 6, base: Paint(0.93, 0.96, 0.94), accent: Paint(0.38, 0.55, 0.49), collection: "Everyday", motifs: ["eucalyptus"], arrangement: 3),
        .init(id: "everyday-citrus-grove", name: "Citrus Grove", pattern: 6, base: Paint(0.99, 0.97, 0.86), accent: Paint(0.66, 0.56, 0.18), collection: "Everyday", motifs: ["lemon", "leaf"], arrangement: 0),
        .init(id: "everyday-cherry-orchard", name: "Cherry Orchard", pattern: 6, base: Paint(0.9686, 0.9137, 0.8980), accent: Paint(0.7098, 0.4627, 0.4980), collection: "Everyday", motifs: ["cherries", "flower"], arrangement: 2),
        .init(id: "everyday-strawberry-patch", name: "Strawberry Patch", pattern: 6, base: Paint(0.99, 0.93, 0.88), accent: Paint(0.72, 0.32, 0.34), collection: "Everyday", motifs: ["berry", "leaf"], arrangement: 0),
        .init(id: "everyday-pear-picnic", name: "Pear Picnic", pattern: 6, base: Paint(0.9098, 0.9373, 0.9490), accent: Paint(0.3216, 0.4902, 0.5686), collection: "Everyday", motifs: ["pear", "daisy"], arrangement: 1),
        .init(id: "everyday-ocean-shells", name: "Ocean Shells", pattern: 6, base: Paint(0.9333, 0.9059, 0.9569), accent: Paint(0.5412, 0.4588, 0.6275), collection: "Everyday", motifs: ["shell", "wave"], arrangement: 0),
        .init(id: "everyday-seaside-scallops", name: "Seaside Scallops", pattern: 6, base: Paint(0.9608, 0.9137, 0.8431), accent: Paint(0.6627, 0.4627, 0.3176), collection: "Everyday", motifs: ["scallop"], arrangement: 2),
        .init(id: "everyday-coral-reef", name: "Coral Reef", pattern: 6, base: Paint(0.91, 0.96, 0.95), accent: Paint(0.77, 0.42, 0.36), collection: "Everyday", motifs: ["coral", "bubble"], arrangement: 0),
        .init(id: "everyday-rainy-afternoon", name: "Rainy Afternoon", pattern: 6, base: Paint(0.91, 0.94, 0.97), accent: Paint(0.38, 0.52, 0.66), collection: "Everyday", motifs: ["cloud", "drop"], arrangement: 1),
        .init(id: "everyday-cloud-nine", name: "Cloud Nine", pattern: 6, base: Paint(0.91, 0.96, 0.99), accent: Paint(0.48, 0.65, 0.78), collection: "Everyday", motifs: ["cloud", "sparkle"], arrangement: 0),
        .init(id: "everyday-golden-hour", name: "Golden Hour", pattern: 6, base: Paint(0.98, 0.94, 0.83), accent: Paint(0.68, 0.49, 0.22), collection: "Everyday", motifs: ["sun", "arch"], arrangement: 2),
        .init(id: "everyday-moonlit-garden", name: "Moonlit Garden", pattern: 6, base: Paint(0.13, 0.19, 0.25), accent: Paint(0.72, 0.79, 0.66), collection: "Everyday", motifs: ["moon", "fern"], arrangement: 0),
        .init(id: "everyday-constellation-map", name: "Constellation Map", pattern: 6, base: Paint(0.11, 0.16, 0.25), accent: Paint(0.86, 0.77, 0.56), collection: "Everyday", motifs: ["star", "sparkle"], arrangement: 4),
        .init(id: "everyday-mountain-retreat", name: "Mountain Retreat", pattern: 6, base: Paint(0.9529, 0.9451, 0.8745), accent: Paint(0.3961, 0.5137, 0.3882), collection: "Everyday", motifs: ["mountain", "sun"], arrangement: 1),
        .init(id: "everyday-desert-cactus", name: "Desert Cactus", pattern: 6, base: Paint(0.98, 0.93, 0.85), accent: Paint(0.4, 0.52, 0.34), collection: "Everyday", motifs: ["cactus", "sun"], arrangement: 0),
        .init(id: "everyday-diamond-weave", name: "Diamond Weave", pattern: 6, base: Paint(1.0000, 0.9490, 0.8275), accent: Paint(0.7098, 0.5412, 0.2157), collection: "Everyday", motifs: ["diamond"], arrangement: 2),
        .init(id: "everyday-ribbon-stripes", name: "Ribbon Stripes", pattern: 6, base: Paint(0.9098, 0.9373, 0.9490), accent: Paint(0.3216, 0.4902, 0.5686), collection: "Everyday", motifs: ["ribbon"], arrangement: 1),
        .init(id: "everyday-honeycomb-honey", name: "Honeycomb Honey", pattern: 6, base: Paint(0.99, 0.96, 0.83), accent: Paint(0.68, 0.48, 0.18), collection: "Everyday", motifs: ["hexagon", "bee"], arrangement: 2),
        .init(id: "everyday-modern-terrazzo", name: "Modern Terrazzo", pattern: 6, base: Paint(0.9608, 0.9137, 0.8431), accent: Paint(0.6627, 0.4627, 0.3176), collection: "Everyday", motifs: ["shard", "dot"], arrangement: 0),
        .init(id: "everyday-art-deco-fans", name: "Art Deco Fans", pattern: 6, base: Paint(0.9529, 0.9451, 0.8745), accent: Paint(0.3961, 0.5137, 0.3882), collection: "Everyday", motifs: ["fan"], arrangement: 2),
        .init(id: "everyday-dancing-bows", name: "Dancing Bows", pattern: 6, base: Paint(0.9686, 0.9137, 0.8980), accent: Paint(0.7098, 0.4627, 0.4980), collection: "Everyday", motifs: ["bow", "sparkle"], arrangement: 0),
        .init(id: "everyday-pearl-garland", name: "Pearl Garland", pattern: 6, base: Paint(1.0000, 0.9490, 0.8275), accent: Paint(0.7098, 0.5412, 0.2157), collection: "Everyday", motifs: ["pearl", "bow"], arrangement: 3),
        .init(id: "everyday-butterfly-journal", name: "Butterfly Journal", pattern: 6, base: Paint(0.9098, 0.9373, 0.9490), accent: Paint(0.3216, 0.4902, 0.5686), collection: "Everyday", motifs: ["butterfly", "flower"], arrangement: 0),
        .init(id: "everyday-little-mushrooms", name: "Little Mushrooms", pattern: 6, base: Paint(0.97, 0.94, 0.86), accent: Paint(0.65, 0.37, 0.28), collection: "Everyday", motifs: ["mushroom", "fern"], arrangement: 2),
        .init(id: "everyday-coffee-croissants", name: "Coffee & Croissants", pattern: 6, base: Paint(0.9608, 0.9137, 0.8431), accent: Paint(0.6627, 0.4627, 0.3176), collection: "Everyday", motifs: ["cup", "croissant"], arrangement: 0),
        .init(id: "halloween-pumpkin-patch", name: "Pumpkin Patch", pattern: 6, base: Paint(0.1294, 0.1137, 0.1882), accent: Paint(0.9059, 0.6549, 0.3569), collection: "Halloween", motifs: ["pumpkin", "leaf"], arrangement: 0),
        .init(id: "halloween-midnight-bats", name: "Midnight Bats", pattern: 6, base: Paint(0.9373, 0.8941, 0.8353), accent: Paint(0.5686, 0.3569, 0.1922), collection: "Halloween", motifs: ["bat", "moon"], arrangement: 0),
        .init(id: "halloween-friendly-ghosts", name: "Friendly Ghosts", pattern: 6, base: Paint(0.2039, 0.1725, 0.2706), accent: Paint(0.8431, 0.7843, 0.9098), collection: "Halloween", motifs: ["ghost", "sparkle"], arrangement: 2),
        .init(id: "halloween-witching-hour", name: "Witching Hour", pattern: 6, base: Paint(0.9333, 0.8627, 0.8078), accent: Paint(0.6078, 0.3373, 0.2000), collection: "Halloween", motifs: ["hat", "star"], arrangement: 0),
        .init(id: "halloween-cobweb-corners", name: "Cobweb Corners", pattern: 6, base: Paint(0.1294, 0.1137, 0.1882), accent: Paint(0.9059, 0.6549, 0.3569), collection: "Halloween", motifs: ["web", "spider"], arrangement: 2),
        .init(id: "halloween-candy-night", name: "Candy Night", pattern: 6, base: Paint(0.9373, 0.8941, 0.8353), accent: Paint(0.5686, 0.3569, 0.1922), collection: "Halloween", motifs: ["candy", "pumpkin"], arrangement: 1),
        .init(id: "halloween-haunted-windows", name: "Haunted Windows", pattern: 6, base: Paint(0.2039, 0.1725, 0.2706), accent: Paint(0.8431, 0.7843, 0.9098), collection: "Halloween", motifs: ["house", "ghost"], arrangement: 0),
        .init(id: "halloween-black-cat-moon", name: "Black Cat Moon", pattern: 6, base: Paint(0.91, 0.86, 0.76), accent: Paint(0.18, 0.16, 0.23), collection: "Halloween", motifs: ["cat", "moon"], arrangement: 2),
        .init(id: "halloween-jack-o-lantern-glow", name: "Jack-o’-Lantern Glow", pattern: 6, base: Paint(0.1294, 0.1137, 0.1882), accent: Paint(0.9059, 0.6549, 0.3569), collection: "Halloween", motifs: ["jack", "star"], arrangement: 0),
        .init(id: "halloween-spooky-garland", name: "Spooky Garland", pattern: 6, base: Paint(0.9373, 0.8941, 0.8353), accent: Paint(0.5686, 0.3569, 0.1922), collection: "Halloween", motifs: ["bat", "pumpkin", "ghost"], arrangement: 3),
        .init(id: "christmas-evergreen-forest", name: "Evergreen Forest", pattern: 6, base: Paint(0.9294, 0.9412, 0.8941), accent: Paint(0.2824, 0.3882, 0.2980), collection: "Christmas", motifs: ["tree", "snow"], arrangement: 0),
        .init(id: "christmas-vintage-ornaments", name: "Vintage Ornaments", pattern: 6, base: Paint(0.4627, 0.1216, 0.1961), accent: Paint(0.9529, 0.8392, 0.6314), collection: "Christmas", motifs: ["ornament", "sparkle"], arrangement: 3),
        .init(id: "christmas-candy-cane-lane", name: "Candy Cane Lane", pattern: 6, base: Paint(0.9882, 0.9490, 0.8980), accent: Paint(0.7098, 0.2824, 0.2784), collection: "Christmas", motifs: ["cane", "bow"], arrangement: 1),
        .init(id: "christmas-snowflake-lace", name: "Snowflake Lace", pattern: 6, base: Paint(0.8745, 0.9176, 0.9451), accent: Paint(0.3922, 0.5176, 0.6235), collection: "Christmas", motifs: ["snow"], arrangement: 2),
        .init(id: "christmas-holly-berries", name: "Holly & Berries", pattern: 6, base: Paint(0.9294, 0.9412, 0.8941), accent: Paint(0.2824, 0.3882, 0.2980), collection: "Christmas", motifs: ["holly"], arrangement: 0),
        .init(id: "christmas-wrapped-with-love", name: "Wrapped With Love", pattern: 6, base: Paint(0.4627, 0.1216, 0.1961), accent: Paint(0.9529, 0.8392, 0.6314), collection: "Christmas", motifs: ["gift", "bow"], arrangement: 2),
        .init(id: "christmas-gingerbread-kitchen", name: "Gingerbread Kitchen", pattern: 6, base: Paint(0.99, 0.95, 0.89), accent: Paint(0.62, 0.36, 0.22), collection: "Christmas", motifs: ["ginger", "candy"], arrangement: 0),
        .init(id: "christmas-christmas-bells", name: "Christmas Bells", pattern: 6, base: Paint(0.8745, 0.9176, 0.9451), accent: Paint(0.3922, 0.5176, 0.6235), collection: "Christmas", motifs: ["bell", "holly"], arrangement: 3),
        .init(id: "christmas-cozy-stockings", name: "Cozy Stockings", pattern: 6, base: Paint(0.9294, 0.9412, 0.8941), accent: Paint(0.2824, 0.3882, 0.2980), collection: "Christmas", motifs: ["stocking", "snow"], arrangement: 1),
        .init(id: "christmas-silent-night", name: "Silent Night", pattern: 6, base: Paint(0.1, 0.19, 0.23), accent: Paint(0.89, 0.81, 0.6), collection: "Christmas", motifs: ["tree", "star", "moon"], arrangement: 4),
        .init(id: "thanksgiving-harvest-pumpkins", name: "Harvest Pumpkins", pattern: 6, base: Paint(0.9569, 0.8980, 0.7961), accent: Paint(0.6510, 0.3647, 0.2078), collection: "Thanksgiving", motifs: ["pumpkin", "wheat"], arrangement: 0),
        .init(id: "thanksgiving-autumn-leaves", name: "Autumn Leaves", pattern: 6, base: Paint(0.9216, 0.9098, 0.8235), accent: Paint(0.5098, 0.4510, 0.3059), collection: "Thanksgiving", motifs: ["maple", "leaf"], arrangement: 0),
        .init(id: "thanksgiving-gather-together", name: "Gather Together", pattern: 6, base: Paint(0.4275, 0.2471, 0.1961), accent: Paint(0.9137, 0.7412, 0.4824), collection: "Thanksgiving", motifs: ["turkey", "heart"], arrangement: 2),
        .init(id: "thanksgiving-golden-wheat", name: "Golden Wheat", pattern: 6, base: Paint(0.9608, 0.9137, 0.8667), accent: Paint(0.6745, 0.4627, 0.3176), collection: "Thanksgiving", motifs: ["wheat"], arrangement: 0),
        .init(id: "thanksgiving-acorn-walk", name: "Acorn Walk", pattern: 6, base: Paint(0.9569, 0.8980, 0.7961), accent: Paint(0.6510, 0.3647, 0.2078), collection: "Thanksgiving", motifs: ["acorn", "leaf"], arrangement: 0),
        .init(id: "thanksgiving-pumpkin-pie", name: "Pumpkin Pie", pattern: 6, base: Paint(0.9216, 0.9098, 0.8235), accent: Paint(0.5098, 0.4510, 0.3059), collection: "Thanksgiving", motifs: ["pie", "pumpkin"], arrangement: 2),
        .init(id: "thanksgiving-orchard-harvest", name: "Orchard Harvest", pattern: 6, base: Paint(0.4275, 0.2471, 0.1961), accent: Paint(0.9137, 0.7412, 0.4824), collection: "Thanksgiving", motifs: ["apple", "pear"], arrangement: 0),
        .init(id: "thanksgiving-fall-plaid", name: "Fall Plaid", pattern: 6, base: Paint(0.9608, 0.9137, 0.8667), accent: Paint(0.6745, 0.4627, 0.3176), collection: "Thanksgiving", motifs: ["leaf", "acorn"], arrangement: 1),
        .init(id: "thanksgiving-thankful-hearts", name: "Thankful Hearts", pattern: 6, base: Paint(0.9569, 0.8980, 0.7961), accent: Paint(0.6510, 0.3647, 0.2078), collection: "Thanksgiving", motifs: ["heart", "wheat"], arrangement: 3),
        .init(id: "thanksgiving-harvest-table", name: "Harvest Table", pattern: 6, base: Paint(0.9216, 0.9098, 0.8235), accent: Paint(0.5098, 0.4510, 0.3059), collection: "Thanksgiving", motifs: ["corn", "pie", "leaf"], arrangement: 0),
        .init(id: "new-year-s-midnight-fireworks", name: "Midnight Fireworks", pattern: 6, base: Paint(0.1020, 0.1333, 0.2000), accent: Paint(0.8824, 0.7490, 0.4549), collection: "New Year’s", motifs: ["firework", "star"], arrangement: 0),
        .init(id: "new-year-s-champagne-toast", name: "Champagne Toast", pattern: 6, base: Paint(0.9608, 0.9333, 0.8745), accent: Paint(0.6941, 0.5804, 0.3216), collection: "New Year’s", motifs: ["glass", "sparkle"], arrangement: 2),
        .init(id: "new-year-s-countdown-clock", name: "Countdown Clock", pattern: 6, base: Paint(0.2000, 0.1412, 0.2471), accent: Paint(0.8510, 0.7137, 0.8510), collection: "New Year’s", motifs: ["clock", "star"], arrangement: 0),
        .init(id: "new-year-s-golden-confetti", name: "Golden Confetti", pattern: 6, base: Paint(0.98, 0.94, 0.83), accent: Paint(0.68, 0.49, 0.22), collection: "New Year’s", motifs: ["confetti"], arrangement: 0),
        .init(id: "new-year-s-party-streamers", name: "Party Streamers", pattern: 6, base: Paint(0.1020, 0.1333, 0.2000), accent: Paint(0.8824, 0.7490, 0.4549), collection: "New Year’s", motifs: ["ribbon", "confetti"], arrangement: 1),
        .init(id: "new-year-s-disco-midnight", name: "Disco Midnight", pattern: 6, base: Paint(0.16, 0.18, 0.28), accent: Paint(0.79, 0.77, 0.88), collection: "New Year’s", motifs: ["disco", "sparkle"], arrangement: 2),
        .init(id: "new-year-s-wish-upon-a-star", name: "Wish Upon a Star", pattern: 6, base: Paint(0.2000, 0.1412, 0.2471), accent: Paint(0.8510, 0.7137, 0.8510), collection: "New Year’s", motifs: ["star", "moon"], arrangement: 4),
        .init(id: "new-year-s-celebration-bows", name: "Celebration Bows", pattern: 6, base: Paint(0.9059, 0.9373, 0.9412), accent: Paint(0.3922, 0.5490, 0.5686), collection: "New Year’s", motifs: ["bow", "firework"], arrangement: 3),
        .init(id: "new-year-s-party-hats", name: "Party Hats", pattern: 6, base: Paint(0.1020, 0.1333, 0.2000), accent: Paint(0.8824, 0.7490, 0.4549), collection: "New Year’s", motifs: ["party", "confetti"], arrangement: 0),
        .init(id: "new-year-s-bubbles-at-midnight", name: "Bubbles at Midnight", pattern: 6, base: Paint(0.12, 0.16, 0.24), accent: Paint(0.88, 0.77, 0.52), collection: "New Year’s", motifs: ["bubble", "glass"], arrangement: 0),
        .init(id: "valentine-s-day-sweetheart-scatter", name: "Sweetheart Scatter", pattern: 6, base: Paint(0.9725, 0.9020, 0.9098), accent: Paint(0.7608, 0.3961, 0.4824), collection: "Valentine’s Day", motifs: ["heart", "sparkle"], arrangement: 0),
        .init(id: "valentine-s-day-love-letters", name: "Love Letters", pattern: 6, base: Paint(0.5412, 0.2039, 0.3020), accent: Paint(0.9608, 0.7961, 0.8157), collection: "Valentine’s Day", motifs: ["envelope", "heart"], arrangement: 2),
        .init(id: "valentine-s-day-rose-romance", name: "Rose Romance", pattern: 6, base: Paint(0.9843, 0.9333, 0.8941), accent: Paint(0.7098, 0.4196, 0.4706), collection: "Valentine’s Day", motifs: ["rose", "heart"], arrangement: 0),
        .init(id: "valentine-s-day-cupid-s-ribbon", name: "Cupid’s Ribbon", pattern: 6, base: Paint(0.9725, 0.9020, 0.9098), accent: Paint(0.7608, 0.3961, 0.4824), collection: "Valentine’s Day", motifs: ["arrow", "bow"], arrangement: 3),
        .init(id: "valentine-s-day-candy-hearts", name: "Candy Hearts", pattern: 6, base: Paint(0.5412, 0.2039, 0.3020), accent: Paint(0.9608, 0.7961, 0.8157), collection: "Valentine’s Day", motifs: ["heart", "candy"], arrangement: 1),
        .init(id: "easter-painted-eggs", name: "Painted Eggs", pattern: 6, base: Paint(0.9412, 0.9176, 0.9647), accent: Paint(0.6118, 0.5255, 0.7098), collection: "Easter", motifs: ["egg", "flower"], arrangement: 0),
        .init(id: "easter-bunny-meadow", name: "Bunny Meadow", pattern: 6, base: Paint(0.9294, 0.9490, 0.8549), accent: Paint(0.4706, 0.5725, 0.3569), collection: "Easter", motifs: ["bunny", "daisy"], arrangement: 2),
        .init(id: "easter-spring-tulips", name: "Spring Tulips", pattern: 6, base: Paint(1.0000, 0.9451, 0.8314), accent: Paint(0.8078, 0.6392, 0.3412), collection: "Easter", motifs: ["tulip", "leaf"], arrangement: 0),
        .init(id: "easter-easter-basket", name: "Easter Basket", pattern: 6, base: Paint(0.8941, 0.9373, 0.9529), accent: Paint(0.4863, 0.6431, 0.6863), collection: "Easter", motifs: ["basket", "egg"], arrangement: 0),
        .init(id: "easter-carrot-patch", name: "Carrot Patch", pattern: 6, base: Paint(0.97, 0.95, 0.87), accent: Paint(0.74, 0.44, 0.24), collection: "Easter", motifs: ["carrot", "bunny"], arrangement: 1),
        .init(id: "4th-of-july-stars-stripes", name: "Stars & Stripes", pattern: 6, base: Paint(0.9725, 0.9451, 0.8980), accent: Paint(0.6784, 0.2314, 0.2706), collection: "4th of July", motifs: ["star", "stripes"], arrangement: 1),
        .init(id: "4th-of-july-fireworks-picnic", name: "Fireworks Picnic", pattern: 6, base: Paint(0.1176, 0.2392, 0.3843), accent: Paint(0.9569, 0.9098, 0.8235), collection: "4th of July", motifs: ["firework", "star"], arrangement: 0),
        .init(id: "4th-of-july-american-bunting", name: "American Bunting", pattern: 6, base: Paint(0.9176, 0.9412, 0.9529), accent: Paint(0.6784, 0.2314, 0.2706), collection: "4th of July", motifs: ["bunting", "star"], arrangement: 3),
        .init(id: "4th-of-july-liberty-bows", name: "Liberty Bows", pattern: 6, base: Paint(0.9725, 0.9451, 0.8980), accent: Paint(0.6784, 0.2314, 0.2706), collection: "4th of July", motifs: ["bow", "stripes"], arrangement: 2),
        .init(id: "4th-of-july-summer-sparklers", name: "Summer Sparklers", pattern: 6, base: Paint(0.1176, 0.2392, 0.3843), accent: Paint(0.9569, 0.9098, 0.8235), collection: "4th of July", motifs: ["sparkler", "star"], arrangement: 0)
    ]
    static func find(_ id: String?) -> WallpaperDesign { all.first { $0.id == id } ?? all[0] }
}

struct WallpaperDesignView: View {
    let design: WallpaperDesign
    let base: Color
    let accent: Color
    var body: some View {
        Canvas { context, size in
            context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(base))
            // Work in normalized coordinates so patterns retain their proportions at every resolution.
            let unit = size.width / 6
            guard unit > 0 else { return }
            let rows = Int(ceil(size.height / unit)) + 1
            if drawSpecialPattern(context: context, size: size) {
                // Named textile and border compositions have their own repeat geometry.
            } else if design.pattern == 6 {
                drawCollection(context: context, size: size)
            } else if design.pattern == 1 {
                for col in 0..<7 {
                    context.fill(Path(CGRect(x: CGFloat(col) * unit, y: 0, width: unit / 2, height: size.height)), with: .color(accent.opacity(0.16)))
                }
                for row in 0..<rows {
                    context.fill(Path(CGRect(x: 0, y: CGFloat(row) * unit, width: size.width, height: unit / 2)), with: .color(accent.opacity(0.16)))
                }
            } else if design.pattern == 3 {
                for row in 0..<rows * 2 {
                    var path = Path()
                    let y = CGFloat(row) * unit / 2
                    path.move(to: CGPoint(x: -unit, y: y))
                    for col in -1..<7 {
                        let x = CGFloat(col) * unit
                        path.addCurve(to: CGPoint(x: x + unit, y: y), control1: CGPoint(x: x + unit * 0.3, y: y - unit * 0.4), control2: CGPoint(x: x + unit * 0.7, y: y + unit * 0.4))
                    }
                    context.stroke(path, with: .color(accent.opacity(0.3)), lineWidth: unit * 0.025)
                }
            } else {
                for row in 0..<rows {
                    for col in -1..<7 {
                        let x = (CGFloat(col) + (row.isMultiple(of: 2) ? 0.5 : 1)) * unit
                        let y = (CGFloat(row) + 0.5) * unit
                        var path = Path()
                        switch design.pattern {
                        case 0:
                            path.move(to: CGPoint(x: x, y: y + unit * 0.3))
                            path.addQuadCurve(to: CGPoint(x: x, y: y - unit * 0.3), control: CGPoint(x: x - unit * 0.18, y: y))
                            context.stroke(path, with: .color(accent.opacity(0.5)), lineWidth: unit * 0.018)
                            for leaf in 0..<3 {
                                let ly = y - unit * 0.18 + CGFloat(leaf) * unit * 0.15
                                var shape = Path(); shape.move(to: CGPoint(x: x - unit * 0.05, y: ly + unit * 0.1))
                                let side: CGFloat = leaf.isMultiple(of: 2) ? 1 : -1
                                shape.addQuadCurve(to: CGPoint(x: x + side * unit * 0.24, y: ly - unit * 0.12), control: CGPoint(x: x + side * unit * 0.28, y: ly + unit * 0.12))
                                shape.addQuadCurve(to: CGPoint(x: x - unit * 0.05, y: ly + unit * 0.1), control: CGPoint(x: x - side * unit * 0.03, y: ly - unit * 0.13))
                                context.fill(shape, with: .color(accent.opacity(0.28)))
                            }
                        case 2:
                            let r = unit * (col.isMultiple(of: 2) ? 0.045 : 0.075)
                            context.fill(Path(ellipseIn: CGRect(x: x-r, y: y-r, width: r*2, height: r*2)), with: .color(accent.opacity(0.38)))
                        case 4:
                            for ring in 0..<3 {
                                let r = unit * (0.32 - CGFloat(ring) * 0.07)
                                var arch = Path(); arch.move(to: CGPoint(x: x-r, y: y+unit*0.3))
                                arch.addLine(to: CGPoint(x: x-r, y: y))
                                arch.addArc(center: CGPoint(x: x, y: y), radius: r, startAngle: .degrees(180), endAngle: .degrees(0), clockwise: false)
                                arch.addLine(to: CGPoint(x: x+r, y: y+unit*0.3))
                                context.stroke(arch, with: .color(accent.opacity(0.32)), lineWidth: unit*0.025)
                            }
                        default:
                            let r = unit * (col.isMultiple(of: 2) ? 0.13 : 0.07)
                            path.move(to: CGPoint(x: x, y: y-r))
                            path.addLines([CGPoint(x: x+r*0.25, y: y-r*0.25), CGPoint(x: x+r, y: y), CGPoint(x: x+r*0.25, y: y+r*0.25), CGPoint(x: x, y: y+r), CGPoint(x: x-r*0.25, y: y+r*0.25), CGPoint(x: x-r, y: y), CGPoint(x: x-r*0.25, y: y-r*0.25)])
                            path.closeSubpath(); context.fill(path, with: .color(accent.opacity(0.65)))
                        }
                    }
                }
            }
        }.clipped().accessibilityHidden(true)
    }
}

extension WallpaperDesignView {
    private func drawCollection(context: GraphicsContext, size: CGSize) {
        let columns = design.arrangement == 4 ? 4 : 5
        let unit = size.width / CGFloat(columns)
        guard unit > 0, !design.motifs.isEmpty else { return }
        let rows = Int(ceil(size.height / unit)) + 1
        if design.arrangement == 1 {
            for col in 0..<columns {
                context.fill(Path(CGRect(x: CGFloat(col) * unit, y: 0, width: unit * 0.42, height: size.height)), with: .color(accent.opacity(0.07)))
            }
        }
        for row in 0..<rows {
            if design.arrangement == 3 {
                var line = Path()
                line.move(to: CGPoint(x: 0, y: CGFloat(row) * unit + unit * 0.28))
                line.addQuadCurve(to: CGPoint(x: size.width, y: CGFloat(row) * unit + unit * 0.28), control: CGPoint(x: size.width / 2, y: CGFloat(row) * unit + unit * 0.65))
                context.stroke(line, with: .color(accent.opacity(0.25)), lineWidth: unit * 0.015)
            }
            for col in -1..<columns + 1 {
                let index = abs(row * 7 + col)
                let motif = design.motifs[index % design.motifs.count]
                let stagger: CGFloat = row.isMultiple(of: 2) ? 0.5 : 1
                var x = (CGFloat(col) + stagger) * unit
                var y = (CGFloat(row) + 0.5) * unit
                if design.arrangement == 3 {
                    let t = x / size.width
                    let stringY = CGFloat(row) * unit + unit * (0.28 + 0.74*t*(1-t))
                    y = stringY + unit * 0.34
                    var hanger = Path();hanger.move(to:CGPoint(x:x,y:stringY));hanger.addLine(to:CGPoint(x:x,y:y-unit*0.22))
                    context.stroke(hanger,with:.color(accent.opacity(0.35)),lineWidth:unit*0.012)
                }
                if design.arrangement == 0 || design.arrangement == 4 {
                    x += CGFloat((index * 13) % 7 - 3) * unit * 0.025
                    y += CGFloat((index * 11) % 5 - 2) * unit * 0.035
                }
                var tile = context
                tile.translateBy(x: x, y: y)
                if design.arrangement == 0 { tile.rotate(by: .degrees(Double(index % 5 - 2) * 9)) }
                let scale = unit * (design.arrangement == 4 ? 0.22 : 0.28)
                tile.scaleBy(x: scale, y: scale)
                drawMotif(motif, in: tile)
                // Connect actual neighboring star centers.
                if design.arrangement == 4 && design.id == "everyday-constellation-map" {
                    var link = Path(); link.move(to: CGPoint(x: x, y: y))
                    link.addLine(to: CGPoint(x: x + unit * 0.65, y: y - unit * 0.32))
                    context.stroke(link, with: .color(accent.opacity(0.15)), lineWidth: unit * 0.012)
                }
            }
        }
    }

    private func drawMotif(_ motif: String, in c: GraphicsContext) {
        func fill(_ p: Path, _ opacity: Double = 0.65) { c.fill(p, with: .color(accent.opacity(opacity))) }
        func stroke(_ p: Path, _ width: CGFloat = 0.065) { c.stroke(p, with: .color(accent.opacity(0.7)), style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round)) }
        func ellipse(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) -> Path { Path(ellipseIn: CGRect(x: x, y: y, width: w, height: h)) }
        func polygon(_ points: [CGPoint]) -> Path { var p = Path(); p.addLines(points); p.closeSubpath(); return p }
        func line(_ points: [CGPoint]) { var p = Path(); p.addLines(points); stroke(p) }
        func dot(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat = 0.09) { fill(ellipse(x-r, y-r, r*2, r*2)) }
        func star(_ rays: Int = 5, inner: CGFloat = 0.43) -> Path {
            polygon((0..<rays*2).map { i in
                let a = CGFloat(i) * .pi / CGFloat(rays) - .pi/2
                let r: CGFloat = i.isMultiple(of: 2) ? 0.85 : inner
                return CGPoint(x: cos(a)*r, y: sin(a)*r)
            })
        }
        func leaf(_ x: CGFloat, _ y: CGFloat, _ sign: CGFloat = 1) {
            var p = Path(); p.move(to: CGPoint(x:x,y:y))
            p.addQuadCurve(to: CGPoint(x:x+sign*0.65,y:y-0.5), control: CGPoint(x:x+sign*0.8,y:y+0.1))
            p.addQuadCurve(to: CGPoint(x:x,y:y), control: CGPoint(x:x-sign*0.1,y:y-0.6)); fill(p,0.5)
        }
        switch motif {
        case "star", "sparkle": fill(star(motif == "star" ? 5 : 4, inner: motif == "star" ? 0.38 : 0.18))
        case "sun", "firework", "sparkler", "snow":
            let n = motif == "snow" ? 6 : 12
            for i in 0..<n {
                let a = CGFloat(i)*2 * .pi/CGFloat(n)
                let inner: CGFloat = motif == "sun" ? 0.52 : 0.16
                line([CGPoint(x:cos(a)*inner,y:sin(a)*inner),CGPoint(x:cos(a)*0.9,y:sin(a)*0.9)])
                if motif == "snow" {
                    for side: CGFloat in [-1,1] { line([CGPoint(x:cos(a)*0.6,y:sin(a)*0.6),CGPoint(x:cos(a)*0.78+cos(a+side * .pi/2)*0.2,y:sin(a)*0.78+sin(a+side * .pi/2)*0.2)]) }
                }
                if motif == "firework" { dot(cos(a)*1.08,sin(a)*1.08,0.045) }
            }
            if motif == "sun" { fill(ellipse(-0.35,-0.35,0.7,0.7),0.5) }
            if motif == "sparkler" { line([CGPoint(x:0,y:0.8),CGPoint(x:-0.3,y:1.4)]) }
        case "moon":
            var p=Path();p.move(to:CGPoint(x:0.4,y:-0.85))
            p.addCurve(to:CGPoint(x:0.4,y:0.85),control1:CGPoint(x:-1.1,y:-1),control2:CGPoint(x:-1.1,y:1))
            p.addCurve(to:CGPoint(x:0.4,y:-0.85),control1:CGPoint(x:-0.25,y:0.45),control2:CGPoint(x:-0.25,y:-0.45));fill(p)
        case "leaf", "stem", "fern", "wheat", "holly", "maple", "eucalyptus":
            if motif == "maple" {
                fill(polygon([CGPoint(x:0,y:-1),CGPoint(x:0.22,y:-0.45),CGPoint(x:0.55,y:-0.65),CGPoint(x:0.45,y:-0.1),CGPoint(x:0.95,y:-0.25),CGPoint(x:0.65,y:0.45),CGPoint(x:0.12,y:0.65),CGPoint(x:-0.12,y:0.65),CGPoint(x:-0.65,y:0.45),CGPoint(x:-0.95,y:-0.25),CGPoint(x:-0.45,y:-0.1),CGPoint(x:-0.55,y:-0.65),CGPoint(x:-0.22,y:-0.45)]),0.55)
                line([CGPoint(x:0,y:0),CGPoint(x:0.1,y:1)])
            } else if motif == "holly" {
                for side: CGFloat in [-1, 1] {
                    var t = c; t.scaleBy(x: side, y: 1)
                    let points: [CGPoint] = [.init(x:0,y:0.3),.init(x:0.1,y:-0.1),.init(x:0.25,y:-0.15),.init(x:0.18,y:-0.45),.init(x:0.45,y:-0.4),.init(x:0.6,y:-0.85),.init(x:0.8,y:-0.4),.init(x:0.65,y:-0.15),.init(x:0.8,y:0),.init(x:0.5,y:0.1),.init(x:0.45,y:0.35)]
                    t.fill(polygon(points), with: .color(accent.opacity(0.6)))
                }
                dot(-0.16,0.48,0.15); dot(0.16,0.48,0.15); dot(0,0.72,0.15)
            } else {
                line([CGPoint(x:0,y:1),CGPoint(x:0,y:-0.95)])
                let count = motif == "fern" ? 7 : motif == "wheat" ? 5 : 3
                for i in 0..<count {
                    let y = -0.65 + CGFloat(i) * 1.35 / CGFloat(count)
                    for side: CGFloat in [-1,1] {
                        var t = c; t.translateBy(x: 0, y: y); t.scaleBy(x: side, y: 1)
                        if motif == "eucalyptus" {
                            t.fill(ellipse(0.03,-0.2,0.56,0.42), with: .color(accent.opacity(0.46)))
                        } else {
                            let length: CGFloat = motif == "wheat" ? 0.32 : (motif == "fern" ? 0.18 + CGFloat(i) * 0.075 : 0.65)
                            var blade = Path(); blade.move(to: .zero)
                            blade.addQuadCurve(to: CGPoint(x:length,y:-0.35), control: CGPoint(x:length*0.15,y:-0.4))
                            blade.addQuadCurve(to: .zero, control: CGPoint(x:length*1.1,y:-0.02))
                            t.fill(blade, with: .color(accent.opacity(0.6)))
                        }
                    }
                }
                if motif == "wheat" { fill(ellipse(-0.09,-1.1,0.18,0.35)); }
            }
        case "daisy", "flower", "sunflower":
            let petals = motif == "sunflower" ? 12 : motif == "flower" ? 5 : 8
            for i in 0..<petals {
                var t=c; t.rotate(by:.degrees(Double(i)*360/Double(petals)))
                t.fill(ellipse(-0.16,-0.88,0.32,0.6),with:.color(accent.opacity(0.5)))
            }
            fill(ellipse(-0.28,-0.28,0.56,0.56),0.9)
            if motif == "sunflower" {
                for x: CGFloat in [-0.12,0,0.12] { for y: CGFloat in [-0.12,0,0.12] { c.fill(ellipse(x-0.025,y-0.025,0.05,0.05),with:.color(base)) } }
            }
        case "rose":
            for i in 0..<5 {
                var t=c; t.rotate(by:.degrees(Double(i)*72))
                t.fill(ellipse(-0.44,-0.78,0.88,0.85), with:.color(accent.opacity(0.35)))
            }
            var spiral = Path()
            for i in 0...70 {
                let a = CGFloat(i) * 0.18, r = 0.04 + CGFloat(i)*0.007
                let point = CGPoint(x:cos(a)*r,y:sin(a)*r)
                if i == 0 { spiral.move(to:point) } else { spiral.addLine(to:point) }
            }
            stroke(spiral,0.065)
        case "heart":
            var p=Path();p.move(to:CGPoint(x:0,y:0.85));p.addCurve(to:CGPoint(x:0,y:-0.4),control1:CGPoint(x:-1.8,y:-0.3),control2:CGPoint(x:-0.5,y:-1.4));p.addCurve(to:CGPoint(x:0,y:0.85),control1:CGPoint(x:0.5,y:-1.4),control2:CGPoint(x:1.8,y:-0.3));fill(p,0.55)
        case "bee":
            for side:CGFloat in [-1,1] { var t=c;t.scaleBy(x:side,y:1);t.fill(ellipse(0.05,-0.72,0.65,0.75),with:.color(accent.opacity(0.22))) }
            let body=ellipse(-0.3,-0.35,0.6,1.05);fill(body,0.3);stroke(body,0.04)
            var stripes=c;stripes.clip(to:body)
            for y:CGFloat in [-0.1,0.15,0.4] {stripes.fill(Path(CGRect(x:-0.35,y:y,width:0.7,height:0.12)),with:.color(accent.opacity(0.8)))}
            fill(ellipse(-0.2,-0.6,0.4,0.4),0.8)
            line([CGPoint(x:-0.1,y:-0.5),CGPoint(x:-0.3,y:-0.85)]);line([CGPoint(x:0.1,y:-0.5),CGPoint(x:0.3,y:-0.85)])
        case "butterfly":
            for side: CGFloat in [-1,1] {
                var t=c; t.scaleBy(x:side,y:1)
                t.fill(ellipse(0.05,-0.75,0.85,0.85),with:.color(accent.opacity(0.4)))
                if motif == "butterfly" {t.fill(ellipse(0.05,-0.05,0.65,0.65),with:.color(accent.opacity(0.28)))}
            }
            fill(ellipse(-0.15,-0.5,0.3,1.1),0.8)
            line([CGPoint(x:0,y:-0.4),CGPoint(x:-0.3,y:-0.85)]);line([CGPoint(x:0,y:-0.4),CGPoint(x:0.3,y:-0.85)])
        case "pear":
            var p=Path();p.move(to:CGPoint(x:0,y:-0.8));p.addCurve(to:CGPoint(x:0,y:0.9),control1:CGPoint(x:0.4,y:-0.95),control2:CGPoint(x:1.25,y:0.85));p.addCurve(to:CGPoint(x:0,y:-0.8),control1:CGPoint(x:-1.25,y:0.85),control2:CGPoint(x:-0.4,y:-0.95));fill(p,0.35);stroke(p);line([CGPoint(x:0,y:-0.7),CGPoint(x:0.1,y:-1.1)]);leaf(0,-0.8)
        case "berry":
            var p=Path();p.move(to:CGPoint(x:0,y:0.9));p.addCurve(to:CGPoint(x:0,y:-0.55),control1:CGPoint(x:-1.4,y:-0.3),control2:CGPoint(x:-0.65,y:-0.9));p.addCurve(to:CGPoint(x:0,y:0.9),control1:CGPoint(x:0.65,y:-0.9),control2:CGPoint(x:1.4,y:-0.3));fill(p,0.4);stroke(p);leaf(0,-0.55);leaf(0,-0.55,-1)
            for y:CGFloat in [-0.2,0.1,0.4] {for x:CGFloat in [-0.2,0.2] {dot(x,y,0.045)}}
        case "pumpkin", "jack":
            fill(ellipse(-0.9,-0.55,1.8,1.3),0.25); stroke(ellipse(-0.9,-0.55,1.8,1.3))
            stroke(ellipse(-0.48,-0.55,0.96,1.3),0.04); stroke(ellipse(-0.2,-0.55,0.4,1.3),0.04)
            line([CGPoint(x:0,y:-0.55),CGPoint(x:0.08,y:-0.95),CGPoint(x:0.25,y:-1)])
            if motif == "jack" {
                for side:CGFloat in [-1,1] { fill(polygon([CGPoint(x:side*0.5,y:0),CGPoint(x:side*0.3,y:-0.28),CGPoint(x:side*0.12,y:0)]),1) }
                line([CGPoint(x:-0.45,y:0.3),CGPoint(x:-0.2,y:0.48),CGPoint(x:0,y:0.32),CGPoint(x:0.2,y:0.48),CGPoint(x:0.45,y:0.3)])
            }
        case "lemon":
            var p=Path();p.move(to:CGPoint(x:-0.95,y:0));p.addCurve(to:CGPoint(x:0.95,y:0),control1:CGPoint(x:-0.5,y:-0.9),control2:CGPoint(x:0.5,y:-0.9));p.addCurve(to:CGPoint(x:-0.95,y:0),control1:CGPoint(x:0.5,y:0.9),control2:CGPoint(x:-0.5,y:0.9));fill(p,0.3);stroke(p)
            leaf(0.45,-0.4)
        case "apple":
            var p=Path();p.move(to:CGPoint(x:0,y:-0.55));p.addCurve(to:CGPoint(x:0,y:0.8),control1:CGPoint(x:1.45,y:-1.2),control2:CGPoint(x:0.85,y:1.05));p.addCurve(to:CGPoint(x:0,y:-0.55),control1:CGPoint(x:-0.85,y:1.05),control2:CGPoint(x:-1.45,y:-1.2));fill(p,0.3);stroke(p);line([CGPoint(x:0,y:-0.55),CGPoint(x:0.1,y:-1)]);leaf(0.1,-0.65)
        case "egg":
            var egg=Path();egg.move(to:CGPoint(x:0,y:-0.95));egg.addCurve(to:CGPoint(x:0,y:0.85),control1:CGPoint(x:0.7,y:-0.95),control2:CGPoint(x:1.2,y:0.85));egg.addCurve(to:CGPoint(x:0,y:-0.95),control1:CGPoint(x:-1.2,y:0.85),control2:CGPoint(x:-0.7,y:-0.95));fill(egg,0.2);stroke(egg)
            var decoration=c;decoration.clip(to:egg)
            var zig=Path();zig.addLines([CGPoint(x:-0.9,y:0),CGPoint(x:-0.45,y:-0.2),CGPoint(x:0,y:0),CGPoint(x:0.45,y:-0.2),CGPoint(x:0.9,y:0)])
            decoration.stroke(zig,with:.color(accent),lineWidth:0.08)
            for x:CGFloat in [-0.4,0,0.4] {dot(x,0.4,0.06)}
        case "ghost":
            var p=Path();p.move(to:CGPoint(x:-0.65,y:0.8));p.addLine(to:CGPoint(x:-0.65,y:-0.2));p.addCurve(to:CGPoint(x:0.65,y:-0.2),control1:CGPoint(x:-0.65,y:-1.15),control2:CGPoint(x:0.65,y:-1.15));p.addLines([CGPoint(x:0.65,y:0.8),CGPoint(x:0.3,y:0.6),CGPoint(x:0,y:0.85),CGPoint(x:-0.3,y:0.6)]);p.closeSubpath();fill(p,0.23);stroke(p);dot(-0.23,-0.1);dot(0.23,-0.1)
        case "bat":
            fill(polygon([CGPoint(x:-1,y:-0.6),CGPoint(x:-0.7,y:0.35),CGPoint(x:-0.4,y:0.1),CGPoint(x:0,y:0.55),CGPoint(x:0.4,y:0.1),CGPoint(x:0.7,y:0.35),CGPoint(x:1,y:-0.6),CGPoint(x:0.3,y:-0.2),CGPoint(x:0.16,y:-0.5),CGPoint(x:0,y:-0.3),CGPoint(x:-0.16,y:-0.5),CGPoint(x:-0.3,y:-0.2)]))
        case "hat", "party":
            fill(polygon([CGPoint(x:-0.6,y:0.6),CGPoint(x:0,y:-1),CGPoint(x:0.7,y:0.6)]),0.4)
            if motif == "hat" {fill(ellipse(-1,0.4,2,0.3));line([CGPoint(x:-0.4,y:0.2),CGPoint(x:0.45,y:0.2)])} else {dot(0,-1,0.14);dot(0,0,0.12);dot(0.25,0.4,0.09)}
        case "spider":
            fill(ellipse(-0.25,-0.15,0.5,0.65));fill(ellipse(-0.18,-0.4,0.36,0.35))
            for side:CGFloat in [-1,1] { for i in 0..<4 { let y = CGFloat(i)*0.22-0.35; line([CGPoint(x:side*0.2,y:y*0.4),CGPoint(x:side*0.55,y:y),CGPoint(x:side*0.8,y:y+0.3)]) } }
        case "web":
            if motif == "web" {for r:CGFloat in [0.4,0.7,1] {stroke(polygon((0..<8).map {CGPoint(x:cos(CGFloat($0) * .pi / 4)*r,y:sin(CGFloat($0) * .pi / 4)*r)}),0.035)}}
            else {fill(ellipse(-0.3,-0.4,0.6,0.8))}
            for i in 0..<8 {let a=CGFloat(i)*CGFloat.pi/4;line([CGPoint(x:0,y:0),CGPoint(x:cos(a),y:sin(a))])}
        case "tree":
            for y:CGFloat in [-0.5,0,0.5] {fill(polygon([CGPoint(x:0,y:y-0.6),CGPoint(x:-0.7,y:y+0.35),CGPoint(x:0.7,y:y+0.35)]),0.5)}
            line([CGPoint(x:0,y:0.6),CGPoint(x:0,y:1)])
        case "gift", "envelope", "basket", "house":
            let rect=Path(roundedRect:CGRect(x:-0.8,y:-0.45,width:1.6,height:1.2),cornerRadius:0.08);fill(rect,0.2);stroke(rect)
            if motif == "gift" {line([CGPoint(x:0,y:-0.45),CGPoint(x:0,y:0.75)]);stroke(ellipse(-0.6,-0.85,0.6,0.4));stroke(ellipse(0,-0.85,0.6,0.4))}
            if motif == "envelope" {line([CGPoint(x:-0.8,y:-0.45),CGPoint(x:0,y:0.2),CGPoint(x:0.8,y:-0.45)])}
            if motif == "house" {
                fill(polygon([CGPoint(x:-1,y:-0.45),CGPoint(x:0,y:-1),CGPoint(x:1,y:-0.45)]));fill(Path(CGRect(x:-0.17,y:0.2,width:0.34,height:0.55)))
                for x:CGFloat in [-0.55,0.3] {stroke(Path(CGRect(x:x,y:-0.2,width:0.25,height:0.3)),0.035)}
            }
            if motif == "basket" {var p=Path();p.addArc(center:CGPoint(x:0,y:-0.35),radius:0.6,startAngle:.degrees(180),endAngle:.degrees(0),clockwise:false);stroke(p);for x:CGFloat in [-0.4,0,0.4] {line([CGPoint(x:x,y:-0.4),CGPoint(x:x,y:0.7)])}}
        case "ornament", "disco", "clock", "bubble", "pearl":
            stroke(ellipse(-0.7,-0.7,1.4,1.4));fill(ellipse(-0.7,-0.7,1.4,1.4),0.12)
            if motif == "clock" {
                line([CGPoint(x:0,y:-0.5),CGPoint(x:0,y:0),CGPoint(x:-0.17,y:-0.4)])
                for i in 0..<12 {let a=CGFloat(i) * .pi/6;dot(cos(a)*0.58,sin(a)*0.58,0.025)}
            }
            if motif == "ornament" {stroke(Path(CGRect(x:-0.15,y:-0.95,width:0.3,height:0.25)));line([CGPoint(x:0,y:-0.95),CGPoint(x:0,y:-1.25)]);stroke(star(4,inner:0.18),0.03)}
            if motif == "disco" {stroke(ellipse(-0.3,-0.7,0.6,1.4));for y:CGFloat in [-0.35,0,0.35] {line([CGPoint(x:-0.6,y:y),CGPoint(x:0.6,y:y)])}}
        case "candy":
            for side:CGFloat in [-1,1] {fill(polygon([CGPoint(x:side*0.4,y:0),CGPoint(x:side*0.9,y:-0.45),CGPoint(x:side*0.8,y:0),CGPoint(x:side*0.9,y:0.45)]),0.45)}
            let sweet=Path(roundedRect:CGRect(x:-0.48,y:-0.35,width:0.96,height:0.7),cornerRadius:0.22);fill(sweet,0.25);stroke(sweet)
            var stripe=c;stripe.clip(to:sweet)
            for x:CGFloat in [-0.4,0,0.4] {var p=Path();p.move(to:CGPoint(x:x-0.2,y:-0.4));p.addLine(to:CGPoint(x:x+0.2,y:0.4));stripe.stroke(p,with:.color(accent.opacity(0.6)),lineWidth:0.12)}
        case "bow":
            fill(polygon([CGPoint(x:-0.85,y:-0.5),CGPoint(x:-0.85,y:0.5),CGPoint(x:0,y:0),CGPoint(x:0.85,y:-0.5),CGPoint(x:0.85,y:0.5),CGPoint(x:0,y:0)]),0.5)
            fill(ellipse(-0.25,-0.25,0.5,0.5))
            if motif == "bow" {line([CGPoint(x:-0.1,y:0.1),CGPoint(x:-0.5,y:0.9)]);line([CGPoint(x:0.1,y:0.1),CGPoint(x:0.5,y:0.9)])}
        case "ginger":
            // A single cookie silhouette, with separate head, arms, and legs.
            var body=Path();body.addLines([CGPoint(x:-0.25,y:-0.35),CGPoint(x:-0.7,y:-0.35),CGPoint(x:-0.78,y:-0.08),CGPoint(x:-0.32,y:0.12),CGPoint(x:-0.5,y:0.85),CGPoint(x:-0.18,y:0.95),CGPoint(x:0,y:0.45),CGPoint(x:0.18,y:0.95),CGPoint(x:0.5,y:0.85),CGPoint(x:0.32,y:0.12),CGPoint(x:0.78,y:-0.08),CGPoint(x:0.7,y:-0.35),CGPoint(x:0.25,y:-0.35)]);body.closeSubpath()
            fill(body,0.55);fill(ellipse(-0.36,-1.02,0.72,0.75),0.55)
            for point in [CGPoint(x:-0.12,y:-0.7),CGPoint(x:0.12,y:-0.7),CGPoint(x:0,y:0),CGPoint(x:0,y:0.24)] { c.fill(ellipse(point.x-0.045,point.y-0.045,0.09,0.09),with:.color(base)) }
        case "turkey":
            for i in 0..<7 {var t=c;t.rotate(by:.degrees(Double(i-3)*24));t.fill(ellipse(-0.18,-1,0.36,1.15),with:.color(accent.opacity(0.45)))}
            fill(ellipse(-0.38,-0.05,0.76,0.9),0.85);fill(ellipse(-0.2,-0.5,0.4,0.55),0.9)
            c.fill(polygon([CGPoint(x:-0.1,y:-0.2),CGPoint(x:0.1,y:-0.2),CGPoint(x:0,y:-0.06)]),with:.color(base))
            for x:CGFloat in [-0.18,0.18] {line([CGPoint(x:x,y:0.7),CGPoint(x:x,y:1),CGPoint(x:x+0.15,y:1)])}
        case "bunny", "cat":
            if motif == "bunny" {fill(ellipse(-0.5,-1.2,0.35,1),0.4);fill(ellipse(0.15,-1.2,0.35,1),0.4)}
            if motif == "cat" {fill(polygon([CGPoint(x:-0.65,y:0),CGPoint(x:-0.6,y:-0.85),CGPoint(x:0,y:-0.4),CGPoint(x:0.6,y:-0.85),CGPoint(x:0.65,y:0)]),0.5)}
            fill(ellipse(-0.6,-0.4,1.2,1.1),0.35);dot(-0.22,0,0.065);dot(0.22,0,0.065);dot(0,0.25,0.07)
            if motif == "cat" { for side:CGFloat in [-1,1] {for y:CGFloat in [0.12,0.3] {line([CGPoint(x:side*0.35,y:0.2),CGPoint(x:side*0.9,y:y)])} } }
        case "carrot":
            fill(polygon([CGPoint(x:-0.38,y:-0.45),CGPoint(x:0.38,y:-0.45),CGPoint(x:-0.1,y:1)]),0.5)
            for x:CGFloat in [-0.35,0,0.35] {line([CGPoint(x:0,y:-0.4),CGPoint(x:x,y:-1)])}
            line([CGPoint(x:-0.25,y:-0.1),CGPoint(x:0,y:-0.06)]);line([CGPoint(x:-0.16,y:0.3),CGPoint(x:0.02,y:0.34)])
        case "corn":
            fill(ellipse(-0.38,-0.9,0.76,1.65),0.25);stroke(ellipse(-0.38,-0.9,0.76,1.65),0.04)
            for y:CGFloat in [-0.65,-0.4,-0.15,0.1,0.35] {for x:CGFloat in [-0.18,0,0.18] {dot(x,y,0.055)}}
            for side:CGFloat in [-1,1] {var husk=Path();husk.move(to:CGPoint(x:0,y:0.95));husk.addQuadCurve(to:CGPoint(x:side*0.75,y:-0.25),control:CGPoint(x:side*0.9,y:0.65));husk.addQuadCurve(to:CGPoint(x:0,y:0.95),control:CGPoint(x:side*0.28,y:0.05));fill(husk,0.6)}
        case "acorn":
            var nut=Path();nut.move(to:CGPoint(x:-0.5,y:-0.15));nut.addQuadCurve(to:CGPoint(x:0,y:0.85),control:CGPoint(x:-0.52,y:0.6));nut.addQuadCurve(to:CGPoint(x:0.5,y:-0.15),control:CGPoint(x:0.52,y:0.6));nut.closeSubpath();fill(nut,0.3);stroke(nut)
            fill(Path(roundedRect:CGRect(x:-0.65,y:-0.45,width:1.3,height:0.42),cornerRadius:0.18),0.75);line([CGPoint(x:0,y:-0.4),CGPoint(x:0.1,y:-0.85)])
        case "mushroom":
            fill(Path(roundedRect:CGRect(x:-0.2,y:-0.05,width:0.4,height:0.95),cornerRadius:0.12),0.4)
            var cap=Path();cap.move(to:CGPoint(x:-0.9,y:0));cap.addCurve(to:CGPoint(x:0.9,y:0),control1:CGPoint(x:-0.75,y:-1.25),control2:CGPoint(x:0.75,y:-1.25));cap.closeSubpath();fill(cap,0.7)
            for point in [CGPoint(x:0,y:-0.55),CGPoint(x:-0.4,y:-0.25),CGPoint(x:0.4,y:-0.25)] {c.fill(ellipse(point.x-0.09,point.y-0.09,0.18,0.18),with:.color(base))}
        case "tulip":
            line([CGPoint(x:0,y:0),CGPoint(x:0,y:1)]);leaf(0,0.85)
            var bloom=Path();bloom.move(to:CGPoint(x:-0.6,y:-0.8));bloom.addLines([CGPoint(x:-0.25,y:-0.5),CGPoint(x:0,y:-0.9),CGPoint(x:0.25,y:-0.5),CGPoint(x:0.6,y:-0.8)]);bloom.addCurve(to:CGPoint(x:-0.6,y:-0.8),control1:CGPoint(x:0.7,y:0.65),control2:CGPoint(x:-0.7,y:0.65));fill(bloom,0.6)
        case "stripes":
            for y:CGFloat in [-0.45,0,0.45] { line([CGPoint(x:-0.95,y:y),CGPoint(x:0.95,y:y)]) }
        case "ribbon", "wave", "bunting", "arrow":
            if motif == "bunting" {line([CGPoint(x:-1,y:-0.5),CGPoint(x:1,y:-0.5)]);fill(polygon([CGPoint(x:-0.7,y:-0.5),CGPoint(x:0.7,y:-0.5),CGPoint(x:0,y:0.7)]),0.5)}
            else if motif == "arrow" {line([CGPoint(x:-1,y:0.5),CGPoint(x:1,y:-0.5)]);line([CGPoint(x:0.45,y:-0.5),CGPoint(x:1,y:-0.5),CGPoint(x:0.8,y:0)])}
            else {for y:CGFloat in [-0.4,0,0.4] {var p=Path();p.move(to:CGPoint(x:-1,y:y));p.addCurve(to:CGPoint(x:1,y:y),control1:CGPoint(x:-0.4,y:y-0.6),control2:CGPoint(x:0.4,y:y+0.6));stroke(p,motif == "stripes" ? 0.18:0.07)}}
        case "shard":
            fill(polygon([CGPoint(x:-0.65,y:-0.6),CGPoint(x:0.4,y:-0.8),CGPoint(x:0.75,y:0.15),CGPoint(x:0.1,y:0.7),CGPoint(x:-0.5,y:0.35)]),0.4)
            fill(polygon([CGPoint(x:0.6,y:0.6),CGPoint(x:1,y:0.45),CGPoint(x:0.9,y:1)]),0.65)
        case "diamond", "hexagon", "confetti", "dot":
            if motif == "dot" {dot(0,0,0.3)}
            else if motif == "confetti" {for i in 0..<6 {var t=c;t.rotate(by:.degrees(Double(i)*67));t.fill(Path(CGRect(x:0.4,y:-0.1,width:0.3,height:0.12)),with:.color(accent.opacity(0.65)))}}
            else {stroke(star(motif == "hexagon" ? 3 : 2,inner:0.85));if motif == "shard" {fill(polygon([CGPoint(x:-0.6,y:-0.7),CGPoint(x:0.7,y:-0.2),CGPoint(x:0.2,y:0.6)]),0.3)}}
        case "cane":
            var p=Path(); p.move(to:CGPoint(x:0.4,y:0.95));p.addLine(to:CGPoint(x:0.4,y:-0.5));p.addCurve(to:CGPoint(x:-0.4,y:-0.5),control1:CGPoint(x:0.4,y:-1.2),control2:CGPoint(x:-0.4,y:-1.2));stroke(p,0.26)
            for y:CGFloat in [-0.4,0,0.4,0.8] {c.stroke(Path { $0.move(to:CGPoint(x:0.27,y:y-0.08));$0.addLine(to:CGPoint(x:0.53,y:y+0.08)) },with:.color(base),lineWidth:0.07)}
        case "stocking":
            var p=Path();p.addLines([CGPoint(x:-0.35,y:-0.85),CGPoint(x:0.4,y:-0.85),CGPoint(x:0.4,y:0.3),CGPoint(x:0.8,y:0.3)])
            p.addCurve(to:CGPoint(x:-0.35,y:0.65),control1:CGPoint(x:1.15,y:1.1),control2:CGPoint(x:-0.35,y:1.1));p.closeSubpath();fill(p,0.4);stroke(p);line([CGPoint(x:-0.35,y:-0.5),CGPoint(x:0.4,y:-0.5)])
        case "pie":
            fill(polygon([CGPoint(x:-0.85,y:0.5),CGPoint(x:0.75,y:-0.6),CGPoint(x:0.85,y:0.7)]),0.3)
            line([CGPoint(x:-0.85,y:0.5),CGPoint(x:0.75,y:-0.6),CGPoint(x:0.85,y:0.7),CGPoint(x:-0.85,y:0.5)])
            stroke(ellipse(0.54,-0.65,0.32,1.35),0.13)
            line([CGPoint(x:-0.3,y:0.15),CGPoint(x:0.6,y:0.5)]);line([CGPoint(x:0.15,y:-0.15),CGPoint(x:0.65,y:0.15)])
        case "cherries":
            fill(ellipse(-0.8,0,0.7,0.75),0.55);fill(ellipse(0.1,0.15,0.7,0.75),0.55)
            line([CGPoint(x:-0.45,y:0.1),CGPoint(x:0,y:-0.8),CGPoint(x:0.45,y:0.25)]);leaf(0,-0.7)
        case "coral":
            line([CGPoint(x:0,y:1),CGPoint(x:-0.1,y:0.2),CGPoint(x:0.1,y:-0.35),CGPoint(x:0,y:-0.95)])
            for side:CGFloat in [-1,1] {
                line([CGPoint(x:0,y:0.55),CGPoint(x:side*0.5,y:0.1),CGPoint(x:side*0.65,y:-0.7)])
                line([CGPoint(x:side*0.5,y:0.1),CGPoint(x:side*0.9,y:-0.1),CGPoint(x:side*1,y:-0.45)])
                line([CGPoint(x:side*0.58,y:-0.35),CGPoint(x:side*0.3,y:-0.65),CGPoint(x:side*0.28,y:-1)])
            }
        case "cactus":
            var p=Path();p.move(to:CGPoint(x:0,y:0.95));p.addLine(to:CGPoint(x:0,y:-0.85));stroke(p,0.25)
            for side:CGFloat in [-1,1] {
                var arm=Path();arm.move(to:CGPoint(x:0,y:0.25*side));arm.addQuadCurve(to:CGPoint(x:0.6*side,y:-0.2),control:CGPoint(x:0.6*side,y:0.5));arm.addLine(to:CGPoint(x:0.6*side,y:-0.65));stroke(arm,motif == "cactus" ? 0.2:0.09)
                if motif == "coral" {line([CGPoint(x:0.6*side,y:-0.2),CGPoint(x:0.95*side,y:-0.5)])}
            }
        case "fan":
            var fan=Path();fan.move(to:CGPoint(x:0,y:0.75));fan.addArc(center:CGPoint(x:0,y:0.75),radius:1.5,startAngle:.degrees(220),endAngle:.degrees(320),clockwise:false);fan.closeSubpath();fill(fan,0.15);stroke(fan)
            for i in 0...6 {let a=CGFloat(220)+CGFloat(i)*100/6;line([CGPoint(x:0,y:0.75),CGPoint(x:cos(a * .pi/180)*1.5,y:0.75+sin(a * .pi/180)*1.5)])}
        case "shell", "scallop":
            var outline=Path();outline.move(to:CGPoint(x:0,y:0.8));outline.addCurve(to:CGPoint(x:-0.8,y:-0.3),control1:CGPoint(x:-0.4,y:0.6),control2:CGPoint(x:-1.1,y:0));outline.addCurve(to:CGPoint(x:0.8,y:-0.3),control1:CGPoint(x:-0.75,y:-1.15),control2:CGPoint(x:0.75,y:-1.15));outline.addQuadCurve(to:CGPoint(x:0,y:0.8),control:CGPoint(x:1.1,y:0.1));fill(outline,0.15);stroke(outline)
            for x:CGFloat in [-0.6,-0.3,0,0.3,0.6] {line([CGPoint(x:0,y:0.7),CGPoint(x:x,y:-0.6)])}
        case "croissant":
            var p=Path();p.move(to:CGPoint(x:-0.9,y:0.45));p.addCurve(to:CGPoint(x:0.9,y:0.45),control1:CGPoint(x:-0.9,y:-1.2),control2:CGPoint(x:0.9,y:-1.2));p.addCurve(to:CGPoint(x:-0.9,y:0.45),control1:CGPoint(x:0.35,y:-0.05),control2:CGPoint(x:-0.35,y:-0.05));fill(p,0.4);stroke(p)
            for x:CGFloat in [-0.4,0,0.4] {line([CGPoint(x:x,y:-0.55),CGPoint(x:x*0.7,y:0)])}
        case "arch":
            for r:CGFloat in [0.4,0.65,0.9] {var p=Path();p.addArc(center:CGPoint(x:0,y:0.4),radius:r,startAngle:.degrees(180),endAngle:.degrees(0),clockwise:false);stroke(p,0.09)}
        default:
            // SF Symbols are vector-backed and inherit the user's selected pattern color.
            let symbols = ["cloud":"cloud", "drop":"drop", "mountain":"mountain.2", "cup":"cup.and.saucer", "bell":"bell", "glass":"wineglass"]
            guard let symbol = symbols[motif] else { return }
            var image = c.resolve(Image(systemName: symbol))
            image.shading = .color(accent.opacity(0.65))
            let natural = image.size
            let factor = 1.7 / max(natural.width, natural.height, 1)
            let width = natural.width * factor, height = natural.height * factor
            c.draw(image, in: CGRect(x:-width/2,y:-height/2,width:width,height:height))
        }
    }
}

extension WallpaperDesignView {
    private func drawJournalBorder(_ c: GraphicsContext, size: CGSize, border: WallpaperDesign.Border) {
        // Deterministic flecks keep previews, saved projects and exports aligned.
        var seed: UInt64 = 2026
        func sample() -> CGFloat {
            seed = seed &* 6364136223846793005 &+ 1
            return CGFloat(seed >> 40) / 16777216
        }
        let unit = min(size.width, size.height)
        for tier in 1...3 {
            var dust = Path()
            for _ in 0..<(600 / tier) {
                let d = unit * CGFloat(tier) * 0.0008
                dust.addEllipse(in: CGRect(x: sample() * size.width, y: sample() * size.height, width: d, height: d))
            }
            c.fill(dust, with: .color(accent.opacity(0.085 * Double(tier))))
        }
        var symbol = c.resolve(Image(systemName: border.symbol))
        let aspect = symbol.size.height / max(1, symbol.size.width)
        func stamp(_ x: CGFloat, _ y: CGFloat) {
            let radius = unit * (0.016 + 0.015 * sample())
            var context = c
            context.translateBy(x: x * size.width, y: y * size.height)
            context.rotate(by: .radians(sample() - 0.5))
            let width = radius / max(1, aspect)
            let height = width * aspect
            symbol.shading = .linearGradient(Gradient(colors: [accent, .white, accent, accent.opacity(0.65)]),
                startPoint: CGPoint(x: -width, y: -height), endPoint: CGPoint(x: width, y: height))
            context.draw(symbol, in: CGRect(x: -width, y: -height, width: width * 2, height: height * 2))
        }
        for index in 0..<7 {
            let x = (CGFloat(index) + 0.5) / 7
            stamp(x, 0.019 + sample() * 0.033)
            stamp(1 - x, 0.944 + sample() * 0.036)
        }
        for index in 0..<8 {
            let y = CGFloat(index) * 0.108
            stamp(0.022 + sample() * 0.043, 0.115 + y)
            stamp(0.934 + sample() * 0.047, 0.155 + y)
        }
    }

    /// Repeat geometry for designs whose names describe a material or a connected pattern.
    private func drawSpecialPattern(context c: GraphicsContext, size: CGSize) -> Bool {
        let u = size.width / 5
        guard u > 0 else { return true }
        func line(_ points: [CGPoint], _ width: CGFloat, _ opacity: Double) {
            var p=Path();p.addLines(points)
            c.stroke(p,with:.color(accent.opacity(opacity)),style:StrokeStyle(lineWidth:width,lineCap:.round,lineJoin:.round))
        }
        if let border = design.border {
            drawJournalBorder(c, size: size, border: border)
            return true
        }
        switch design.id {
        case "blue-linen":
            let step = u / 12
            for col in 0...Int(size.width/step) {
                let x=CGFloat(col)*step
                line([CGPoint(x:x,y:0),CGPoint(x:x,y:size.height)],step*0.32,col.isMultiple(of:3) ? 0.22 : 0.10)
            }
            for row in 0...Int(size.height/step) {
                let y=CGFloat(row)*step
                line([CGPoint(x:0,y:y),CGPoint(x:size.width,y:y)],step*0.28,row.isMultiple(of:4) ? 0.20 : 0.09)
            }
        case "thanksgiving-fall-plaid":
            for col in 0...5 {
                let x=CGFloat(col)*u
                line([CGPoint(x:x,y:0),CGPoint(x:x,y:size.height)],u*0.3,0.18)
                line([CGPoint(x:x+u*0.28,y:0),CGPoint(x:x+u*0.28,y:size.height)],u*0.04,0.40)
            }
            for row in 0...Int(size.height/u)+1 {
                let y=CGFloat(row)*u
                line([CGPoint(x:0,y:y),CGPoint(x:size.width,y:y)],u*0.3,0.18)
                line([CGPoint(x:0,y:y+u*0.28),CGPoint(x:size.width,y:y+u*0.28)],u*0.04,0.4)
            }
        case "everyday-diamond-weave":
            // Continuous crossing bands form a diamond lattice.
            let count=Int(size.height/u)+7
            for i in -count...count {
                let x=CGFloat(i)*u
                for direction:CGFloat in [-1,1] {
                    line([CGPoint(x:x,y:0),CGPoint(x:x+direction*size.height,y:size.height)],u*0.075,0.3)
                    line([CGPoint(x:x+u*0.12,y:0),CGPoint(x:x+u*0.12+direction*size.height,y:size.height)],u*0.02,0.35)
                }
            }
        case "everyday-ribbon-stripes":
            for col in -1...6 {
                var p=Path();p.move(to:CGPoint(x:CGFloat(col)*u,y:-u))
                for row in -1...Int(size.height/u)+1 {
                    let y=CGFloat(row)*u,x=CGFloat(col)*u
                    p.addCurve(to:CGPoint(x:x,y:y+u),control1:CGPoint(x:x-u*0.3,y:y+u*0.25),control2:CGPoint(x:x+u*0.3,y:y+u*0.75))
                }
                c.stroke(p,with:.color(accent.opacity(0.28)),lineWidth:u*0.15)
                c.stroke(p,with:.color(accent.opacity(0.65)),lineWidth:u*0.018)
            }
        case "everyday-honeycomb-honey":
            let radius=u*0.53, h=sqrt(CGFloat(3))*u*0.53
            for col in -1...7 {
                for row in -1...Int(size.height/h)+1 {
                    let x=CGFloat(col)*radius*1.5,y=(CGFloat(row)+(col.isMultiple(of:2) ? 0 : 0.5))*h
                    var p=Path();p.addLines((0..<6).map { i in let a=CGFloat(i)*CGFloat.pi/3;return CGPoint(x:x+cos(a)*radius,y:y+sin(a)*radius) });p.closeSubpath()
                    c.stroke(p,with:.color(accent.opacity(0.2)),lineWidth:u*0.025)
                    if (row+col*2).isMultiple(of:5) {
                        var t=c;t.translateBy(x:x,y:y);t.scaleBy(x:u*0.23,y:u*0.23);drawMotif("bee",in:t)
                    }
                }
            }
        case "everyday-seaside-scallops", "everyday-art-deco-fans":
            for row in -1...Int(size.height/(u*0.65))+1 {
                for col in -1...5 {
                    let x=(CGFloat(col)+(row.isMultiple(of:2) ? 0 : 0.5))*u,y=CGFloat(row)*u*0.65
                    for ring in 0..<(design.id == "everyday-art-deco-fans" ? 4 : 2) {
                        var arc=Path();arc.addArc(center:CGPoint(x:x,y:y),radius:u*(0.5-CGFloat(ring)*0.08),startAngle:.degrees(180),endAngle:.degrees(360),clockwise:false)
                        c.stroke(arc,with:.color(accent.opacity(0.35)),lineWidth:u*0.018)
                    }
                    if design.id == "everyday-art-deco-fans" {
                        for i in 1..<6 {let a=CGFloat(i)*CGFloat.pi/6;line([CGPoint(x:x,y:y),CGPoint(x:x+cos(a)*u*0.5,y:y-sin(a)*u*0.5)],u*0.012,0.2)}
                    }
                }
            }
        case "halloween-cobweb-corners":
            // Webs grow from the four corners and leave a quiet center for photos/icons.
            let radius=min(size.width*0.68,size.height*0.4)
            for origin in [CGPoint.zero,CGPoint(x:size.width,y:0),CGPoint(x:0,y:size.height),CGPoint(x:size.width,y:size.height)] {
                var t=c;t.translateBy(x:origin.x,y:origin.y);t.scaleBy(x:origin.x == 0 ? 1 : -1,y:origin.y == 0 ? 1 : -1)
                for i in 0...6 {
                    let a=CGFloat(i)*CGFloat.pi/12
                    var ray=Path();ray.move(to:.zero);ray.addLine(to:CGPoint(x:cos(a)*radius,y:sin(a)*radius));t.stroke(ray,with:.color(accent.opacity(0.4)),lineWidth:u*0.016)
                }
                for ring in 1...6 {
                    let r=CGFloat(ring)*radius/6
                    var web=Path();web.move(to:CGPoint(x:r,y:0))
                    for i in 0..<6 {
                        let a=CGFloat(i)*CGFloat.pi/12,b=CGFloat(i+1)*CGFloat.pi/12,m=(a+b)/2
                        web.addQuadCurve(to:CGPoint(x:cos(b)*r,y:sin(b)*r),control:CGPoint(x:cos(m)*r*0.85,y:sin(m)*r*0.85))
                    }
                    t.stroke(web,with:.color(accent.opacity(0.4)),lineWidth:u*0.016)
                }
            }
            var t=c;t.translateBy(x:u*1.3,y:u*1.4);t.scaleBy(x:u*0.24,y:u*0.24);drawMotif("spider",in:t)
        case "everyday-constellation-map":
            for row in 0...Int(size.height/(u*2)) {
                for col in 0...2 {
                    let origin=CGPoint(x:CGFloat(col)*u*2.1,y:CGFloat(row)*u*2+u*0.3)
                    let points=[CGPoint(x:0.15,y:0.1),CGPoint(x:0.8,y:0.4),CGPoint(x:1.35,y:0.15),CGPoint(x:1.15,y:1.1),CGPoint(x:0.45,y:1.35)].map {CGPoint(x:origin.x+$0.x*u,y:origin.y+$0.y*u)}
                    line(points,u*0.018,0.3)
                    for (index,point) in points.enumerated() {
                        var t=c;t.translateBy(x:point.x,y:point.y);let r=u*(index.isMultiple(of:2) ? 0.10 : 0.06);t.scaleBy(x:r,y:r);drawMotif("sparkle",in:t)
                    }
                }
            }
        case "everyday-pearl-garland":
            for row in 0...Int(size.height/u) {
                for bead in 0...30 {
                    let x=CGFloat(bead)*size.width/30,t=x/size.width
                    let y=CGFloat(row)*u+u*(0.2+1.5*t*(1-t)),r=u*0.045
                    let circle=Path(ellipseIn:CGRect(x:x-r,y:y-r,width:r*2,height:r*2))
                    c.fill(circle,with:.color(accent.opacity(0.15)));c.stroke(circle,with:.color(accent.opacity(0.5)),lineWidth:u*0.012)
                }
                var t=c;t.translateBy(x:size.width/2,y:CGFloat(row)*u+u*0.6);t.scaleBy(x:u*0.22,y:u*0.22);drawMotif("bow",in:t)
            }
        default: return false
        }
        return true
    }
}
