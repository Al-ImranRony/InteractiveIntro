import SwiftUI

extension IntroPreset {
    /// Ledger paper. Square grains that move along its lines.
    public static let invoicing = IntroPreset(
        "invoicing", "Invoicing", "Invoices, quotes and small business", in: [.business, .finance], asksFor: .notifications,
        artwork: .symbol("doc.text.fill"),
        theme: .preset(
            IntroPalette(0xF5F0E4, ink: 0x14261F, accent: 0x0F6B45, particles: 0x14261F, 0x0F6B45),
            .family(.default, .bold, glyph: .heavy),
            IntroParticles(shape: .square, arrangement: .mosaic, count: 1200, motion: .grid),
            backdrop: .grid(Color(hex: 0xE6DECB)), progress: .counter, controls: .rounded(10)
        )
    ) { permission in
        [
            .page("send", "doc.text.fill", "Send it before you pack up", "Make an invoice on the spot, add a photo of the work and send it from your phone."),
            .page("track", "banknote.fill", "Know who has paid", "Sent, seen, paid or late. Every invoice is in one list.")
                .mood(IntroPalette(0x0F5C3C, ink: 0xF7F2E4, accent: 0xF7F2E4, onAccent: 0x0B4A30, particles: 0xF7F2E4, 0x8FD6A8),
                      backdrop: .grid(Color(hex: 0x146847))),
            .choice("trade", artwork: .symbol("briefcase.fill"), title: "What do you bill for?", message: "This sets up your first template.", options: [
                IntroOption("freelance", "Freelance", "pencil.and.ruler.fill", "By the hour or the project"),
                IntroOption("trades", "Trades", "hammer.fill", "Parts and labor"),
                IntroOption("studio", "Studio", "paintbrush.fill", "Deposits and milestones"),
                IntroOption("shop", "Shop", "bag.fill", "Orders and delivery")
            ]),
            .number("terms", title: "How many days to pay?", message: "You can change it on any invoice.", in: 5...60, step: 5, initial: 30)
        ] + permission("alerts", "bell.fill", "Hear when money moves", "One alert when an invoice is opened, paid or overdue.")
    }

    /// Coins on deep green that gather under a finger.
    public static let budgeting = IntroPreset(
        "budgeting", "Budgeting", "Budgets, savings and banking", in: [.finance], asksFor: .notifications,
        artwork: .symbol("chart.pie.fill"),
        theme: .preset(
            IntroPalette(0x0B2B22, ink: 0xF1F7E4, accent: 0xC9F25B, particles: 0xC9F25B, 0xF1F7E4, 0x4FA27C),
            .family(.default, .semibold, width: .expanded, title: .title),
            IntroParticles(shape: .ring, count: 640, size: 1.2, touch: .pull),
            backdrop: .aurora([Color(hex: 0x14503C), Color(hex: 0x173F50)])
        )
    ) { permission in
        [
            .page("overview", "chart.pie.fill", "See where it goes", "Your accounts and cards in one place, sorted as you spend."),
            .page("plan", "umbrella.fill", "Room for surprises", "Set a little aside for the things that always turn up.")
                .mood(IntroPalette(0xC9F25B, ink: 0x0B2B22, accent: 0x0B2B22, onAccent: 0xC9F25B, particles: 0x0B2B22, 0x2F7D5B)),
            .choice("goal", artwork: .symbol("star.fill"), title: "What are you saving for?", options: [
                IntroOption("home", "A home", "house.fill"), IntroOption("trip", "A trip", "airplane"),
                IntroOption("study", "Studying", "graduationcap.fill"), IntroOption("cushion", "A cushion", "umbrella.fill")
            ], layout: .grid),
            .number("weekly", title: "How much each week?", message: "Just a starting point. Nothing moves until you say so.",
                    in: 10...200, step: 10, initial: 40) {
                $0.formatted(.currency(code: Locale.current.currency?.identifier ?? "USD").precision(.fractionLength(0)))
            }
        ] + permission("alerts", "bell.fill", "A heads-up, not a lecture", "Get a notification when a bill is due or a budget runs low.")
    }

    /// Lavender order: even dots that take right-angled routes.
    public static let tasks = IntroPreset(
        "tasks", "Tasks", "To-do lists, planners and notes", in: [.productivity, .business], asksFor: .notifications,
        artwork: .symbol("checkmark", weight: .black),
        theme: .preset(
            IntroPalette(0xEDEBFF, ink: 0x1C1840, accent: 0x5142E6, particles: 0x5142E6, 0x1C1840, 0xFF7A59),
            .family(.default, .heavy), IntroParticles(arrangement: .mosaic, count: 1200, motion: .grid),
            backdrop: .grid(Color(hex: 0xDEDAFA)), progress: .bar, controls: .rounded(18)
        )
    ) { permission in
        [
            .page("capture", artwork: .symbol("checkmark", weight: .black), title: "Get it out of your head", message: "Write it down once. It comes back when you need it."),
            .page("day", "calendar", "A day with edges", "Put tasks beside your calendar and see what really fits.")
                .mood(IntroPalette(0x4636D9, ink: 0xFFFFFF, accent: 0xFFFFFF, onAccent: 0x3A2BC4, particles: 0xFFFFFF, 0xFFA48C),
                      backdrop: .grid(Color(hex: 0x4F40DE))),
            .choice("area", artwork: .symbol("tray.full.fill"), title: "What needs sorting out?", options: [
                IntroOption("work", "Work", "briefcase.fill"), IntroOption("home", "Home", "house.fill"),
                IntroOption("study", "Studies", "graduationcap.fill"), IntroOption("everything", "All of it", "tray.full.fill")
            ], layout: .grid),
            .number("focus", title: "How many big things fit in your day?", message: "Most lists are longer than most days.", in: 1...7, initial: 3)
        ] + permission("reminders", "bell.fill", "Reminders you set", "A notification at the time you choose, and only then.")
    }

    /// Phosphor pixels that fall like output on a terminal.
    public static let developerTools = IntroPreset(
        "developer-tools", "Developer tools", "Code editors, consoles and monitoring", in: [.developerTools], asksFor: .notifications,
        artwork: .symbol("chevron.left.forwardslash.chevron.right", weight: .heavy),
        theme: .preset(
            IntroPalette(0x0B110E, ink: 0xDDF7E8, accent: 0x4BE38A, particles: 0x4BE38A, 0xDDF7E8, 0x268A55),
            .family(.monospaced, .bold, title: .title),
            IntroParticles(shape: .square, arrangement: .mosaic, count: 1400, motion: .fall, touch: .ripple),
            backdrop: .grid(Color(hex: 0x131D18)), progress: .counter, controls: .rectangle
        ),
        titleReveal: .typewriter
    ) { permission in
        [
            .page("pocket", "terminal.fill", "Your setup, in your pocket", "Open a project, read the logs and ship a fix away from your desk."),
            .page("trace", "ladybug.fill", "Catch it where it breaks", "Follow an error from the alert to the line that caused it.")
                .mood(IntroPalette(0x4BE38A, ink: 0x06140D, accent: 0x06140D, onAccent: 0x4BE38A, particles: 0x06140D)),
            .choice("stack", artwork: .symbol("curlybraces"), title: "What do you build?", message: "Pick any that fit.", options: [
                IntroOption("apps", "Apps", "iphone"), IntroOption("web", "Web", "globe"),
                IntroOption("servers", "Servers", "server.rack"), IntroOption("data", "Data", "cylinder.split.1x2.fill")
            ], selection: .multiple(), layout: .grid)
        ] + permission("builds", "bell.fill", "Know when it's done", "Get a notification when a build finishes or fails. Nothing else.")
    }

    /// Workshop gray and safety orange on graph paper.
    public static let toolkit = IntroPreset(
        "toolkit", "Toolkit", "Scanners, converters and everyday tools", in: [.utilities, .productivity], asksFor: .camera,
        artwork: .symbol("wrench.and.screwdriver.fill"),
        theme: .preset(
            IntroPalette(0xDFE2E4, ink: 0x16191C, accent: 0xC93F0C, particles: 0x16191C, 0xC93F0C),
            .family(.default, .heavy, width: .condensed),
            IntroParticles(shape: .square, arrangement: .halftone, count: 1300, motion: .grid, touch: .pull),
            backdrop: .grid(Color(hex: 0xD2D7DA)), progress: .counter, controls: .rounded(8)
        )
    ) { permission in
        [
            .page("drawer", "wrench.and.screwdriver.fill", "A drawer full of tools", "Scan, measure, convert and calculate without hunting for the right app."),
            .page("scan", "barcode.viewfinder", "Point, and it's done", "Read a code, a label or a whole page.")
                .mood(IntroPalette(0xF2632A, ink: 0x1A0A04, accent: 0x1A0A04, onAccent: 0xFFB08F, particles: 0x1A0A04)),
            .choice("tool", artwork: .symbol("gearshape.fill"), title: "What do you reach for?", message: "It'll be on the first screen.", options: [
                IntroOption("scan", "Scanner", "doc.viewfinder.fill"), IntroOption("measure", "Ruler", "ruler.fill"),
                IntroOption("convert", "Converter", "arrow.left.arrow.right"), IntroOption("light", "Flashlight", "flashlight.on.fill")
            ], layout: .grid)
        ] + permission("camera", "camera.fill", "Scanning needs the camera", "It's on only while a scanner is open.")
    }

    /// A calm teal with thin rings, and the step every extension needs.
    public static let safariExtension = IntroPreset(
        "safari-extension", "Safari extension", "Blockers and browsing helpers", in: [.safariExtensions, .utilities],
        artwork: .symbol("puzzlepiece.extension.fill"),
        theme: .preset(
            IntroPalette(0x08665F, ink: 0xF2FFFD, accent: 0xFFD66B, particles: 0xF2FFFD, 0xFFD66B),
            .family(.rounded, .bold), IntroParticles(shape: .ring, count: 640, size: 1.2, motion: .swirl),
            backdrop: .waves(Color(hex: 0x0D726A)), alignment: .center
        )
    ) { _ in
        [
            .page("quiet", "shield.lefthalf.filled", "A quieter web", "Fewer pop-ups, trackers and surprises while you browse in Safari."),
            .choice("block", artwork: .symbol("hand.raised.fill"), title: "What should go?", message: "You can change this for any site.", options: [
                IntroOption("popups", "Pop-ups", "macwindow.on.rectangle"), IntroOption("trackers", "Trackers", "eye.slash.fill"),
                IntroOption("autoplay", "Autoplay", "play.slash.fill"), IntroOption("banners", "Banners", "rectangle.slash.fill")
            ], selection: .multiple(), layout: .grid),
            .page("enable", "switch.2", "Now switch it on", "In Settings, open Safari, then Extensions, and turn it on there.")
                .mood(IntroPalette(0xFFD66B, ink: 0x0B2F2C, accent: 0x0B2F2C, onAccent: 0xFFD66B, particles: 0x0B2F2C, 0x08665F))
        ]
    }
}
