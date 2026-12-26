import SwiftUI

extension IntroPreset {
    /// A moving wall of clips, then everything a video feed needs before its first scroll.
    public static let shortVideo = IntroPreset(
        "short-video", "Short video", "Reels, clips and video feeds", in: [.photoAndVideo, .socialNetworking, .entertainment], asksFor: .camera,
        artwork: .symbol("play.fill", weight: .black),
        theme: .preset(
            IntroPalette(0x0B0710, ink: 0xFFFFFF, accent: 0xFF6A45, particles: 0xFFFFFF, 0xFF6A45, 0xF3C64B),
            .family(.default, .black, width: .condensed),
            IntroParticles(shape: .square, count: 1300, motion: .burst, touch: .ripple),
            progress: .bar, controls: .rounded(18)
        )
    ) { permission in
        [
            .page("watch", artwork: nil, title: "Your next favorite is one swipe away", message: "Watch what you like to the end and skip the rest. Your feed takes the hint.")
                .backdrop(.wall([Color(hex: 0xFF6A45), Color(hex: 0x7B3CFF), Color(hex: 0xF3C64B), Color(hex: 0x17B8A6), Color(hex: 0xE83A7A)])),
            .page("make", "video.fill", "Shoot, trim, post", "Record in takes, cut to the beat and add your words, all in one place.")
                .mood(IntroPalette(0xFF6A45, ink: 0x1F0710, accent: 0x1F0710, onAccent: 0xFFB8A4, particles: 0x1F0710, 0xFFF1E8)),
            .page("remix", artwork: nil, title: "Answer a video with a video", message: "Remix a clip or reply with your own. The maker always gets the credit.")
                .backdrop(.wall([Color(hex: 0x7B3CFF), Color(hex: 0x2E7BFF), Color(hex: 0xE83A7A), Color(hex: 0xF3C64B)])),
            .choice("topics", artwork: .symbol("sparkles"), title: "What should play first?", message: "Pick as many as you like.", options: [
                IntroOption("comedy", "Comedy", "party.popper.fill"), IntroOption("music", "Music", "music.note"),
                IntroOption("food", "Food", "fork.knife"), IntroOption("sport", "Sport", "figure.run"),
                IntroOption("travel", "Travel", "airplane"), IntroOption("making", "Making", "hammer.fill")
            ], selection: .multiple(), layout: .grid),
            .text("handle", artwork: .symbol("at"), title: "Claim your handle", message: "Letters, numbers, dots and underscores.", placeholder: "yourname") { handle in
                (2...24).contains(handle.count) && handle.allSatisfy { $0.isLetter || $0.isNumber || $0 == "." || $0 == "_" }
            }
        ] + permission("camera", "camera.fill", "Ready when it happens", "The camera opens straight from your feed. Nothing records until you press the button.")
    }

    /// House lights down: warm white and red over a wall of posters.
    public static let streaming = IntroPreset(
        "streaming", "Streaming", "Films, series and live events", in: [.entertainment], asksFor: .notifications,
        artwork: .symbol("play.tv.fill"),
        theme: .preset(
            IntroPalette(0x16060A, ink: 0xFFF0E2, accent: 0xFF5147, particles: 0xFFF0E2, 0xFF5147, 0xFFB23E),
            .family(.default, .black, width: .compressed),
            IntroParticles(shape: .diamond, count: 1300, motion: .burst, touch: .pull),
            alignment: .center, controls: .rounded(8)
        )
    ) { permission in
        [
            .page("tonight", artwork: nil, title: "Something good is on tonight", message: "Films, series and live events, all in one place.")
                .backdrop(.wall([Color(hex: 0xB3202F), Color(hex: 0xFF5147), Color(hex: 0xFFB23E), Color(hex: 0x6B1D4A)], dimming: 0.1)),
            .page("resume", "popcorn.fill", "Pick up where you left off", "Start on your phone. Finish on the big screen."),
            .choice("mood", artwork: .symbol("film.fill"), title: "What are you in the mood for?", options: [
                IntroOption("comedy", "A laugh", "party.popper.fill"), IntroOption("drama", "A drama", "theatermasks.fill"),
                IntroOption("action", "Some action", "bolt.fill"), IntroOption("mystery", "A mystery", "magnifyingglass")
            ], selection: .multiple(), layout: .grid),
            .choice("company", artwork: .symbol("sofa.fill"), title: "Who's on the sofa?", options: [
                IntroOption("one", "Just me", "person.fill"), IntroOption("two", "The two of us", "person.2.fill"),
                IntroOption("family", "The whole family", "figure.2.and.child.holdinghands")
            ])
        ] + permission("episodes", "play.tv.fill", "New episodes, first", "A notification when something you follow is back.")
    }

    /// Equalizer bars that never stop moving.
    public static let music = IntroPreset(
        "music", "Music", "Players, radio and artists", in: [.music, .entertainment], asksFor: .notifications,
        artwork: .symbol("music.note", weight: .black),
        theme: .preset(
            IntroPalette(0x14061F, ink: 0xFFE8F6, accent: 0xFF5CAB, particles: 0xFFE8F6, 0xFF5CAB, 0x9A6BFF),
            .family(.default, .black, width: .expanded, title: .title),
            IntroParticles(shape: .bar, arrangement: .mosaic, count: 760, size: 0.8, motion: .rise, touch: .ripple),
            backdrop: .waves(Color(hex: 0x3A1550)), progress: .bar
        )
    ) { permission in
        [
            .page("listen", "headphones", "Turn it up", "Your library, new releases and live sets, side by side."),
            .page("follow", "music.mic", "Follow a voice", "New songs and shows from the people you love, as they happen.")
                .mood(IntroPalette(0xFF5CAB, ink: 0x25061B, accent: 0x25061B, onAccent: 0xFFB5D9, particles: 0x25061B, 0xFFF0F8)),
            .choice("genres", artwork: .symbol("waveform"), title: "What's in your headphones?", message: "Pick as many as you like.", options: [
                IntroOption("pop", "Pop", "star.fill"), IntroOption("rock", "Rock", "guitars.fill"),
                IntroOption("electronic", "Electronic", "waveform"), IntroOption("classical", "Classical", "pianokeys"),
                IntroOption("hiphop", "Hip-hop", "music.mic"), IntroOption("jazz", "Jazz", "moon.stars.fill")
            ], selection: .multiple(), layout: .grid)
        ] + permission("releases", "bell.fill", "Release day, delivered", "A notification when someone you follow puts out a song.")
    }

    /// Darkroom charcoal and orange, in fine pixels.
    public static let photoEditing = IntroPreset(
        "photo-editing", "Photo editing", "Cameras, editors and albums", in: [.photoAndVideo, .graphicsAndDesign], asksFor: .photos,
        artwork: .symbol("camera.aperture"),
        theme: .preset(
            IntroPalette(0x161412, ink: 0xF8F2EA, accent: 0xFF8A1F, particles: 0xF8F2EA, 0xFF8A1F),
            .family(.default, .semibold, width: .expanded, title: .title),
            IntroParticles(shape: .square, arrangement: .mosaic, count: 1700, motion: .swirl, touch: .pull),
            backdrop: .aurora([Color(hex: 0x3B230E), Color(hex: 0x2A2521)]), controls: .rounded(12)
        )
    ) { permission in
        [
            .page("find", "camera.aperture", "The photo inside the photo", "Light, color and crop, with every change ready to undo."),
            .page("look", "slider.horizontal.3", "Make a look once", "Save your edits and use them on a whole set.")
                .mood(IntroPalette(0xFF8A1F, ink: 0x1E0F02, accent: 0x1E0F02, onAccent: 0xFFB066, particles: 0x1E0F02)),
            .choice("subject", artwork: .symbol("camera.fill"), title: "What do you shoot?", options: [
                IntroOption("people", "People", "person.crop.square.fill"), IntroOption("places", "Places", "mountain.2.fill"),
                IntroOption("food", "Food", "fork.knife"), IntroOption("streets", "Streets", "building.2.fill")
            ], selection: .multiple(), layout: .grid)
        ] + permission("library", "photo.fill", "Open your library", "Choose the photos you want to work on. The originals stay as they are.")
    }

    /// A white sheet and three primary colors, in print dots.
    public static let drawing = IntroPreset(
        "drawing", "Drawing", "Illustration, layout and lettering", in: [.graphicsAndDesign], asksFor: .photos,
        artwork: .symbol("scribble.variable", weight: .black),
        theme: .preset(
            IntroPalette(0xFBFAF5, ink: 0x131313, accent: 0x1F3BFF, particles: 0x1F3BFF, 0xE8321F, 0xF7B500),
            .family(.default, .black), IntroParticles(arrangement: .halftone, count: 1400, motion: .swirl, touch: .ripple),
            controls: .rectangle
        )
    ) { permission in
        [
            .page("line", artwork: .symbol("scribble.variable", weight: .black), title: "Start with a line", message: "Brushes with weight and grain, on a canvas without edges."),
            .page("color", "paintpalette.fill", "Color that mixes", "Blend, layer and go back as far as you like.")
                .mood(IntroPalette(0xF7B500, ink: 0x131313, accent: 0x131313, onAccent: 0xF7B500, particles: 0x131313, 0xC92412)),
            .choice("work", artwork: .symbol("paintbrush.pointed.fill"), title: "What do you make?", options: [
                IntroOption("pictures", "Pictures", "paintbrush.pointed.fill"), IntroOption("letters", "Lettering", "signature"),
                IntroOption("layouts", "Layouts", "rectangle.3.group.fill"), IntroOption("shapes", "3D shapes", "cube.fill")
            ], selection: .multiple(), layout: .grid)
        ] + permission("reference", "photo.fill", "Bring a reference", "Choose pictures from your library to draw from.")
    }

    /// Chunky pixels in front of a sunburst.
    public static let arcade = IntroPreset(
        "arcade", "Arcade", "Games, solo or with friends", in: [.games], asksFor: .notifications,
        artwork: .symbol("gamecontroller.fill"),
        theme: .preset(
            IntroPalette(0x3413C4, ink: 0xFFFFFF, accent: 0xFFE14A, particles: 0xFFFFFF, 0xFFE14A, 0x5CE4FF),
            .family(.monospaced, .black, title: .title),
            IntroParticles(shape: .square, arrangement: .mosaic, count: 900, motion: .burst),
            backdrop: .rays(Color(hex: 0x3F1ED2)), alignment: .center, progress: .bar, controls: .rectangle
        ),
        titleReveal: .typewriter
    ) { permission in
        [
            .page("start", "gamecontroller.fill", "Press start", "Quick rounds, big grudges. Play alone or pass the phone."),
            .page("climb", "trophy.fill", "Beat your last run", "Then beat your friends'.")
                .mood(IntroPalette(0xFFE14A, ink: 0x1E0B66, accent: 0x1E0B66, onAccent: 0xFFE14A, particles: 0x1E0B66, 0xD5287C), backdrop: .rays(Color(hex: 0xFFE971))),
            .choice("level", artwork: .symbol("flame.fill"), title: "How hard?", options: [
                IntroOption("relaxed", "Relaxed", "tortoise.fill", "Take your time"), IntroOption("fair", "Fair", "hare.fill", "A proper fight"),
                IntroOption("brutal", "Brutal", "bolt.fill", "You asked for it")
            ]),
            .text("player", artwork: .symbol("crown.fill"), title: "Name your player", placeholder: "Player one")
                .buttonLabel("Let's play")
        ] + permission("turns", "bell.fill", "Your turn", "A notification when a friend has made their move.")
    }
}
