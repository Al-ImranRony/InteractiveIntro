import SwiftUI

extension IntroPreset {
    /// Print: halftone dots, serif type, square corners.
    public static let reading = IntroPreset(
        "reading", "Reading", "Books, notes and audiobooks", in: [.books, .reference],
        artwork: .symbol("quote.opening"),
        theme: .preset(
            IntroPalette(
                background: Color(hex: 0xFFD23F), surface: Color(hex: 0xFFE48A), ink: Color(hex: 0x1B1A17), secondaryInk: Color(hex: 0x4A4120),
                accent: Color(hex: 0x1B1A17), onAccent: Color(hex: 0xFFD23F), particles: [Color(hex: 0x1B1A17)]
            ),
            .family(.serif, .bold), IntroParticles(arrangement: .halftone, count: 1100), progress: .bar, controls: .rectangle
        ),
        titleReveal: .typewriter
    ) { _ in
        [
            .page("quote", "quote.opening", "Keep the lines that stay with you", "Point your camera at a page. We'll save the words and where they came from."),
            .page("books", "books.vertical.fill", "Every note finds its book", "Highlights from paper, e-books and audio, on one shelf."),
            .choice("genres", artwork: .symbol("bookmark.fill"), title: "What do you read?", message: "Pick up to three.", options: [
                IntroOption("fiction", "Fiction", "theatermasks.fill"), IntroOption("history", "History", "building.columns.fill"),
                IntroOption("science", "Science", "atom"), IntroOption("poetry", "Poetry", "pencil.and.scribble")
            ], selection: .multiple(limit: 3)),
            .text("name", artwork: .symbol("signature"), title: "Whose notebook is this?", placeholder: "First name")
                .buttonLabel("Open my notebook")
        ]
    }

    /// Blush paper, an oversized italic and an ampersand made of ink.
    public static let magazine = IntroPreset(
        "magazine", "Magazine", "Issues, features and subscriptions", in: [.magazinesAndNewspapers, .lifestyle], asksFor: .notifications,
        artwork: .text("&"),
        theme: .preset(
            IntroPalette(0xF3C6BC, ink: 0x1C1214, accent: 0x1C1214, onAccent: 0xF9DDD6, particles: 0x1C1214),
            .family(.serif, .medium, glyph: .bold, italic: true),
            IntroParticles(arrangement: .halftone, count: 1600, touch: .ripple), progress: .counter, controls: .rectangle
        ),
        titleReveal: .fade
    ) { permission in
        [
            .page("issue", artwork: .text("&"), title: "The new issue is here", message: "Every issue on the day it comes out, and all the ones before."),
            .page("pace", "eyeglasses", "Read it your way", "Page by page or one story at a time. Take it with you for the journey.")
                .mood(IntroPalette(0x7A1626, ink: 0xFBE9E4, accent: 0xFBE9E4, onAccent: 0x7A1626, particles: 0xFBE9E4)),
            .choice("sections", artwork: .text("?"), title: "Where do you turn first?", message: "Pick up to three.", options: [
                IntroOption("culture", "Culture", "theatermasks.fill"), IntroOption("style", "Style", "tshirt.fill"),
                IntroOption("food", "Food", "fork.knife"), IntroOption("travel", "Travel", "airplane")
            ], selection: .multiple(limit: 3))
        ] + permission("issues", "bell.fill", "When it lands", "A notification for each new issue, and nothing in between.")
    }

    /// Newsprint, black type and one red.
    public static let news = IntroPreset(
        "news", "News", "Headlines, briefings and local news", in: [.news, .magazinesAndNewspapers], asksFor: .notifications,
        artwork: .symbol("newspaper.fill"),
        theme: .preset(
            IntroPalette(0xEDEDE8, ink: 0x101010, accent: 0xC8102E, particles: 0x101010, 0xC8102E),
            .family(.default, .black), IntroParticles(shape: .square, arrangement: .halftone, count: 1500, motion: .fall),
            progress: .counter, controls: .rectangle
        ),
        titleReveal: .typewriter
    ) { permission in
        [
            .page("today", "newspaper.fill", "What happened, and why", "The day's stories, with the background to make sense of them."),
            .page("near", "globe.europe.africa.fill", "Near and far", "Your town, your country and everywhere else, in the order you choose.")
                .mood(IntroPalette(0x101010, ink: 0xF6F6F1, accent: 0xF6F6F1, onAccent: 0x101010, particles: 0xF6F6F1, 0xF0384F)),
            .choice("topics", artwork: .symbol("text.alignleft", weight: .black), title: "What do you follow?", message: "Pick up to three.", options: [
                IntroOption("world", "World", "globe"), IntroOption("politics", "Politics", "building.columns.fill"),
                IntroOption("business", "Business", "briefcase.fill"), IntroOption("science", "Science", "atom")
            ], selection: .multiple(limit: 3)),
            .choice("time", artwork: .symbol("clock.fill"), title: "When do you read?", options: [
                IntroOption("morning", "Over breakfast", "sun.max.fill"), IntroOption("break", "On a break", "cup.and.saucer.fill"),
                IntroOption("evening", "In the evening", "moon.fill")
            ])
        ] + permission("alerts", "bell.fill", "Only the big ones", "A notification when something important breaks.")
    }

    /// Leather, ivory and gold leaf.
    public static let reference = IntroPreset(
        "reference", "Reference", "Dictionaries, atlases and guides", in: [.reference, .education],
        artwork: .symbol("character.book.closed.fill"),
        theme: .preset(
            IntroPalette(0x3A2314, ink: 0xF7ECD6, accent: 0xEDBB55, particles: 0xF7ECD6, 0xEDBB55),
            .family(.serif, .bold), IntroParticles(arrangement: .halftone, count: 1500, motion: .swirl, touch: .ripple),
            progress: .bar, controls: .rounded(6)
        ),
        titleReveal: .typewriter
    ) { _ in
        [
            .page("find", "character.book.closed.fill", "Look it up, then carry on", "Definitions, maps and facts that open in a moment."),
            .page("follow", "point.3.connected.trianglepath.dotted", "One thing leads to another", "Follow the links between people, places and ideas.")
                .mood(IntroPalette(0xEDBB55, ink: 0x2B180B, accent: 0x2B180B, onAccent: 0xEDBB55, particles: 0x2B180B)),
            .choice("interests", artwork: .symbol("magnifyingglass", weight: .heavy), title: "What are you curious about?", options: [
                IntroOption("words", "Words", "textformat"), IntroOption("nature", "Nature", "leaf.fill"),
                IntroOption("history", "History", "building.columns.fill"), IntroOption("space", "Space", "moon.stars.fill")
            ], selection: .multiple(), layout: .grid),
            .page("keep", "bookmark.fill", "Keep what you find", "Save an entry and it's ready when you come back.")
        ]
    }

    /// Warm paper and sparks that turn like a thought.
    public static let learning = IntroPreset(
        "learning", "Learning", "Courses, languages and practice", in: [.education], asksFor: .notifications,
        artwork: .symbol("graduationcap.fill"),
        theme: .preset(
            IntroPalette(0xFFF4DC, ink: 0x2A1A4F, accent: 0x6A35F2, particles: 0x6A35F2, 0xFF8A3D, 0x2A1A4F),
            .family(.rounded, .heavy), IntroParticles(shape: .spark, count: 1000, motion: .swirl, touch: .swirl), alignment: .center
        )
    ) { permission in
        [
            .page("small", "lightbulb.fill", "Learn a little, often", "Short lessons that fit between everything else."),
            .page("try", "puzzlepiece.fill", "Every lesson ends with a try", "Less memorizing. More doing.")
                .mood(IntroPalette(0x6A35F2, ink: 0xFFFFFF, accent: 0xFFD98A, particles: 0xFFFFFF, 0xFFD98A)),
            .choice("subject", artwork: .symbol("book.fill"), title: "What will you start with?", options: [
                IntroOption("languages", "A language", "character.bubble.fill"), IntroOption("maths", "Maths", "function"),
                IntroOption("music", "Music", "music.note"), IntroOption("art", "Art", "paintpalette.fill")
            ], layout: .grid),
            .number("minutes", title: "How many minutes a day?", message: "Small is fine. You can change it any time.", in: 5...60, step: 5, initial: 15)
                .buttonLabel("Make my plan")
        ] + permission("reminder", "bell.fill", "A nudge at a good time", "One notification a day, when you choose.")
    }

    /// Big soft grains and floating bubbles. Asks for no names, and for no permissions.
    public static let storytime = IntroPreset(
        "storytime", "Storytime", "Stories and play for young children", in: [.kids, .books, .education],
        artwork: .symbol("teddybear.fill"),
        theme: .preset(
            IntroPalette(0xA7F0D0, ink: 0x13315C, accent: 0xD12B20, particles: 0x13315C, 0xD12B20, 0x6A35F2),
            .family(.rounded, .black), IntroParticles(count: 900, size: 1.15, motion: .burst, touch: .swirl),
            backdrop: .bubbles([Color(hex: 0x93E6C2), Color(hex: 0xC4F7E2), Color(hex: 0xD8F5B8)]), alignment: .center
        )
    ) { _ in
        [
            .page("once", "teddybear.fill", "Once upon a time", "Stories to read together, or all by yourself."),
            .page("night", "moon.stars.fill", "Just one more", "Quiet ones for the very end of the day.")
                .mood(IntroPalette(0x2A2A80, ink: 0xFFFFFF, accent: 0xFFD95A, particles: 0xFFFFFF, 0xFFD95A),
                      backdrop: .bubbles([Color(hex: 0x33338F), Color(hex: 0x3A3399)])),
            .choice("friend", artwork: .symbol("star.fill"), title: "Who do you want to meet?", options: [
                IntroOption("cat", "Cat", "cat.fill"), IntroOption("bird", "Bird", "bird.fill"),
                IntroOption("turtle", "Turtle", "tortoise.fill"), IntroOption("fish", "Fish", "fish.fill")
            ], layout: .grid),
            .choice("reader", artwork: .symbol("book.fill"), title: "Who's reading?", options: [
                IntroOption("together", "We are", "figure.and.child.holdinghands"), IntroOption("alone", "I am", "person.fill"),
                IntroOption("listen", "Read to me", "headphones")
            ]).buttonLabel("Open the book")
        ]
    }
}
