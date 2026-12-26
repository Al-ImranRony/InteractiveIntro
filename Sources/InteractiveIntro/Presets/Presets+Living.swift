import SwiftUI

extension IntroPreset {
    /// Speed: streaks and wide heavy type.
    public static let running = IntroPreset(
        "running", "Running", "Training, workouts and coaching", in: [.healthAndFitness, .sports], asksFor: .notifications,
        artwork: .symbol("figure.run", weight: .black),
        theme: .preset(
            IntroPalette(
                background: Color(hex: 0x1B34E8), surface: Color(hex: 0x3449EC), ink: .white, secondaryInk: Color(hex: 0xDADFFF),
                accent: .white, onAccent: Color(hex: 0x1527B8), particles: [.white, Color(hex: 0xFF9BC9)]
            ),
            IntroTypography(
                wordmark: .largeTitle.weight(.black).width(.expanded), title: .title.weight(.black).width(.expanded), body: .body.weight(.medium),
                button: .headline.weight(.bold), caption: .subheadline.weight(.medium), glyph: .system(size: 240, weight: .black).width(.expanded)
            ),
            IntroParticles(shape: .streak, count: 1300, size: 1.05), progress: .counter, controls: .rounded(14)
        )
    ) { permission in
        [
            .page("coach", artwork: .symbol("figure.run", weight: .black), title: "A coach that runs with you", message: "Your plan changes with your last run, your sleep and the weather."),
            .page("heart", artwork: .symbol("heart.fill"), title: "Train by feel, not guesswork", message: "Heart-rate zones without the maths.")
                .mood(IntroPalette(0xF7B2D4, ink: 0x3B0A26, accent: 0x3B0A26, onAccent: 0xFFFFFF, particles: 0xC2145F, 0x3B0A26)),
            .choice("race", artwork: .symbol("flag.checkered"), title: "What are you training for?", options: [
                IntroOption("5k", "5K", "hare.fill", "Fast and short"), IntroOption("half", "Half marathon", "medal.fill", "The long build"),
                IntroOption("fun", "Just running", "sun.max.fill", "No finish line")
            ]),
            .number("days", title: "How many days a week?", in: 1...7, initial: 3).buttonLabel("Build my plan")
        ] + permission("reminder", "bell.fill", "A reminder to lace up", "One notification on the days you plan to run.")
    }

    /// Calm: fine grains, slow color, rounded type, everything centered.
    public static let sleep = IntroPreset(
        "sleep", "Sleep", "Sleep, breathing and meditation", in: [.healthAndFitness, .lifestyle], asksFor: .notifications,
        artwork: .symbol("water.waves"),
        theme: .preset(
            IntroPalette(
                background: Color(hex: 0x0A2A33), surface: Color(hex: 0x174049), ink: Color(hex: 0xE6F4EF), secondaryInk: Color(hex: 0xB4D0CE),
                accent: Color(hex: 0xFFB59A), onAccent: Color(hex: 0x3A1509), particles: [Color(hex: 0xE6F4EF), Color(hex: 0xFFB59A), Color(hex: 0x7FC4C0)]
            ),
            .family(.rounded, .semibold, glyph: .bold), IntroParticles(count: 1500, touch: .ripple),
            backdrop: .aurora([Color(hex: 0x12606A).opacity(0.9), Color(hex: 0x25406F).opacity(0.75)]), alignment: .center
        )
    ) { permission in
        [
            .page("breathe", artwork: .symbol("wind"), title: "Breathe with the water", message: "Slow, guided breathing for the last few minutes of the day."),
            .page("sleep", artwork: .symbol("moon.stars.fill"), title: "Let the day go quiet", message: "Soundscapes fade as you do, then stop on their own."),
            .choice("goal", artwork: .symbol("sparkles"), title: "What brings you here?", message: "We'll set up your first night around it.", options: [
                IntroOption("fall", "Falling asleep", "moon.zzz.fill"), IntroOption("stay", "Staying asleep", "bed.double.fill"),
                IntroOption("calm", "A calmer mind", "leaf.fill"), IntroOption("wake", "Slower mornings", "sun.max.fill")
            ], layout: .grid)
        ] + permission("reminder", "bell.fill", "A nudge at bedtime", "One quiet notification each evening. Nothing else.")
    }

    /// Very quiet: pale blue, small crosses, nothing promised.
    public static let healthRecords = IntroPreset(
        "health-records", "Health records", "Records, medicines and appointments", in: [.medical, .healthAndFitness], asksFor: .notifications,
        artwork: .symbol("heart.text.square.fill"),
        theme: .preset(
            IntroPalette(0xEEF6FF, ink: 0x0B2447, accent: 0x0B63D1, particles: 0x0B63D1, 0x0B2447, 0x6FB3F5),
            .family(.rounded, .semibold), IntroParticles(shape: .plus, count: 1000, size: 1.05),
            backdrop: .waves(Color(hex: 0xDCEBFC)), progress: .bar, controls: .rounded(18)
        )
    ) { permission in
        [
            .page("records", "heart.text.square.fill", "Your health, on one page", "Results, medicines and appointments, kept together."),
            .page("visit", "stethoscope", "Ready for the next visit", "Write questions down as they come up and take them with you.")
                .mood(IntroPalette(0x0B57B8, ink: 0xFFFFFF, accent: 0xFFFFFF, onAccent: 0x0B4A9C, particles: 0xFFFFFF, 0x9CCBFF), backdrop: .waves(Color(hex: 0x1361C4))),
            .choice("person", artwork: .symbol("person.fill"), title: "Who is this for?", options: [
                IntroOption("me", "Me", "person.fill"), IntroOption("child", "My child", "figure.and.child.holdinghands"),
                IntroOption("other", "Someone I care for", "heart.fill")
            ])
        ] + permission("reminders", "pills.fill", "Reminders you set", "A notification for the medicines and appointments you add.")
    }

    /// Tomato red, cream and steam.
    public static let recipes = IntroPreset(
        "recipes", "Recipes", "Cooking, restaurants and meal plans", in: [.foodAndDrink], asksFor: .notifications,
        artwork: .symbol("fork.knife", weight: .black),
        theme: .preset(
            IntroPalette(0xBF2C1C, ink: 0xFFF3DC, accent: 0xFFF3DC, onAccent: 0x8E1B10, particles: 0xFFF3DC, 0xFFC24B),
            .family(.serif, .black), IntroParticles(arrangement: .halftone, count: 1300, motion: .rise), progress: .dots, controls: .capsule
        )
    ) { permission in
        [
            .page("tonight", "frying.pan.fill", "Dinner, decided", "Ideas from what's already in your kitchen."),
            .page("cook", "flame.fill", "One step at a time", "Each step waits on screen until you're ready for the next.")
                .mood(IntroPalette(0xFFF1D6, ink: 0x4D140B, accent: 0xBF2C1C, particles: 0xBF2C1C, 0xF09A1A)),
            .choice("diet", artwork: .symbol("carrot.fill"), title: "Anything we should know?", message: "Pick any, or carry on.", options: [
                IntroOption("vegetarian", "Vegetarian", "carrot.fill"), IntroOption("vegan", "Vegan", "leaf.fill"),
                IntroOption("fish", "Fish, no meat", "fish.fill"), IntroOption("sweet", "Mostly dessert", "birthday.cake.fill")
            ], selection: .multiple(), layout: .grid, isRequired: false),
            .number("table", title: "How many at the table?", message: "Recipes scale to fit.", in: 1...12, initial: 4)
        ] + permission("timers", "timer", "We'll call you when it's ready", "A notification when a timer ends.")
    }

    /// Sage, terracotta and grains that lift like dust in the light.
    public static let home = IntroPreset(
        "home", "Home and living", "Interiors, gardens and hobbies", in: [.lifestyle], asksFor: .photos,
        artwork: .symbol("sofa.fill"),
        theme: .preset(
            IntroPalette(0xDFE6D3, ink: 0x20331F, accent: 0xA63F23, particles: 0x20331F, 0xA63F23, 0x7E9A6A),
            .family(.serif, .regular, glyph: .semibold), IntroParticles(count: 1600, motion: .rise),
            backdrop: .aurora([Color(hex: 0xCBDABA), Color(hex: 0xF0DEC8)]), alignment: .center
        )
    ) { permission in
        [
            .page("rooms", "lamp.desk.fill", "Come home to it", "Save rooms you love and find the pieces in them."),
            .page("projects", "leaf.fill", "Small projects, real weekends", "Each one lists the tools, the time and the mess.")
                .mood(IntroPalette(0xA63F23, ink: 0xFFF4E6, accent: 0xFFF4E6, onAccent: 0x8A3019, particles: 0xFFF4E6, 0xF5C08A)),
            .choice("room", artwork: .symbol("house.fill"), title: "Where shall we start?", options: [
                IntroOption("living", "Living room", "sofa.fill"), IntroOption("kitchen", "Kitchen", "frying.pan.fill"),
                IntroOption("bedroom", "Bedroom", "bed.double.fill"), IntroOption("garden", "Garden", "tree.fill")
            ], layout: .grid)
        ] + permission("photo", "photo.fill", "Show us the room", "Choose a photo to plan around.")
    }

    /// Hot pink and falling diamonds.
    public static let shopping = IntroPreset(
        "shopping", "Shopping", "Stores, marketplaces and wish lists", in: [.shopping], asksFor: .notifications,
        artwork: .symbol("bag.fill"),
        theme: .preset(
            IntroPalette(0xFF78A6, ink: 0x2B0718, accent: 0x2B0718, onAccent: 0xFFB9D0, particles: 0x2B0718, 0xFFFFFF),
            .family(.default, .black, width: .expanded, title: .title), IntroParticles(shape: .diamond, count: 1200, motion: .fall, touch: .pull),
            backdrop: .rays(Color(hex: 0xFF86B0)), progress: .dots
        )
    ) { permission in
        [
            .page("finds", "handbag.fill", "New finds, every day", "From big names and shops you haven't met yet."),
            .page("save", "tag.fill", "Save it for later", "Keep a list. We'll keep an eye on the price.")
                .mood(IntroPalette(0x2B0718, ink: 0xFFE6EF, accent: 0xFF78A6, particles: 0xFF78A6, 0xFFE6EF)),
            .choice("style", artwork: .symbol("heart.fill"), title: "What are you after?", options: [
                IntroOption("clothes", "Clothes", "tshirt.fill"), IntroOption("shoes", "Shoes", "shoe.fill"),
                IntroOption("home", "Home", "lamp.desk.fill"), IntroOption("gifts", "Gifts", "gift.fill")
            ], selection: .multiple(), layout: .grid)
        ] + permission("alerts", "shippingbox.fill", "Back in stock", "A notification when something on your list returns or costs less.")
    }

    /// Peach, rings that gather, and a name that becomes the shape.
    public static let community = IntroPreset(
        "community", "Community", "Groups, chat and meeting people", in: [.socialNetworking, .lifestyle], asksFor: .notifications,
        artwork: .symbol("bubble.left.and.bubble.right.fill"),
        theme: .preset(
            IntroPalette(0xFFE6D6, ink: 0x3B0F33, accent: 0xC9235B, particles: 0xC9235B, 0x3B0F33, 0xFF9A3D),
            .family(.rounded, .bold), IntroParticles(shape: .ring, count: 660, size: 1.25, motion: .swirl, touch: .pull),
            backdrop: .bubbles([Color(hex: 0xFFD8C1), Color(hex: 0xFFDDE0), Color(hex: 0xFFEBC9)]), alignment: .center
        )
    ) { permission in
        [
            .page("people", "person.3.fill", "Find your people", "Groups for whatever you're into, however small."),
            .page("talk", "bubble.left.and.bubble.right.fill", "Talk, don't broadcast", "Conversations stay with the group they started in.")
                .mood(IntroPalette(0xC9235B, ink: 0xFFFFFF, accent: 0xFFFFFF, onAccent: 0xA81648, particles: 0xFFFFFF, 0xFFC48A),
                      backdrop: .bubbles([Color(hex: 0xBE1D52), Color(hex: 0xB51A60)])),
            .choice("interests", artwork: .symbol("sparkles"), title: "What are you into?", options: [
                IntroOption("outdoors", "Outdoors", "tree.fill"), IntroOption("music", "Music", "guitars.fill"),
                IntroOption("games", "Games", "gamecontroller.fill"), IntroOption("making", "Making", "paintbrush.fill")
            ], selection: .multiple(), layout: .grid),
            .text("name", artwork: .symbol("person.fill"), title: "What should we call you?", placeholder: "Your name")
        ] + permission("messages", "hand.wave.fill", "When someone says hello", "A notification for messages and replies.")
    }
}
