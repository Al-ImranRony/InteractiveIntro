import SwiftUI

extension IntroPreset {
    /// Night blue, rain that falls, and one page of sun.
    public static let weather = IntroPreset(
        "weather", "Weather", "Forecasts, radar and alerts", in: [.weather], asksFor: .location,
        artwork: .symbol("cloud.sun.fill"),
        theme: .preset(
            IntroPalette(0x0F2350, ink: 0xECF4FF, accent: 0xFFCB47, particles: 0xECF4FF, 0x8FC0FF, 0xFFCB47),
            .family(.default, .light, glyph: .semibold), IntroParticles(shape: .streak, count: 1400, motion: .fall, touch: .ripple),
            backdrop: .aurora([Color(hex: 0x1E4688), Color(hex: 0x2B3A86)]), alignment: .center
        )
    ) { permission in
        [
            .page("rain", "cloud.rain.fill", "Know before you go out", "Rain, wind and sun, for this hour and the week ahead."),
            .page("sun", "sun.max.fill", "Plan around the good bits", "See when it clears, not only whether it will.")
                .mood(IntroPalette(0xFFCB47, ink: 0x2A1B02, accent: 0x2A1B02, onAccent: 0xFFCB47, particles: 0x2A1B02, 0xC8540A), backdrop: .rays(Color(hex: 0xFFD564))),
            .choice("matters", artwork: .symbol("cloud.fill"), title: "What matters to you?", options: [
                IntroOption("rain", "Rain", "umbrella.fill"), IntroOption("wind", "Wind", "wind"),
                IntroOption("heat", "Heat", "thermometer.sun.fill"), IntroOption("snow", "Snow", "snowflake")
            ], selection: .multiple(), layout: .grid)
        ] + permission("location", "location.fill", "The sky above you", "Your location brings up the forecast where you are.")
    }

    /// A contour map and a red route that turns corners.
    public static let navigation = IntroPreset(
        "navigation", "Navigation", "Maps, transport and trails", in: [.navigation, .travel], asksFor: .location,
        artwork: .symbol("location.north.fill"),
        theme: .preset(
            IntroPalette(0xE4EFF0, ink: 0x0E2B33, accent: 0xC43A12, particles: 0x0E2B33, 0xC43A12, 0x2A8C9E),
            .family(.default, .bold), IntroParticles(shape: .streak, count: 1300, motion: .grid),
            backdrop: .contours(Color(hex: 0xC4DADD)), progress: .bar, controls: .capsule
        )
    ) { permission in
        [
            .page("ways", "map.fill", "Every way there", "Drive, ride, walk or take the train. Compare them at a glance."),
            .page("offline", "signpost.right.fill", "Further than the signal", "Save a map before you go and it goes with you.")
                .mood(IntroPalette(0x0E2B33, ink: 0xEAF6F7, accent: 0xFF7A4D, particles: 0xEAF6F7, 0xFF7A4D), backdrop: .contours(Color(hex: 0x1C4650))),
            .choice("modes", artwork: .symbol("arrow.triangle.turn.up.right.diamond.fill"), title: "How do you get around?", options: [
                IntroOption("car", "Car", "car.fill"), IntroOption("bike", "Bike", "bicycle"),
                IntroOption("walk", "On foot", "figure.walk"), IntroOption("train", "Train", "tram.fill")
            ], selection: .multiple(), layout: .grid)
        ] + permission("location", "location.fill", "Start from where you are", "Your location draws the route and turns the map to face the right way.")
    }

    /// Sunset glow and slow grains.
    public static let trips = IntroPreset(
        "trips", "Trips", "Flights, stays and itineraries", in: [.travel], asksFor: .notifications,
        artwork: .symbol("airplane"),
        theme: .preset(
            IntroPalette(0xFF9458, ink: 0x2A0E3C, accent: 0x2A0E3C, onAccent: 0xFFC49B, particles: 0x2A0E3C, 0xFFF0D0),
            .family(.default, .heavy), IntroParticles(count: 1600, touch: .swirl),
            backdrop: .aurora([Color(hex: 0xFFB95E), Color(hex: 0xFF8A86)]), alignment: .center
        )
    ) { permission in
        [
            .page("away", "airplane.departure", "Somewhere else, soon", "Flights, stays and plans for the whole trip on one page."),
            .page("pocket", "suitcase.rolling.fill", "Tickets in your pocket", "Bookings stay with you, even in the air.")
                .mood(IntroPalette(0x2A0E3C, ink: 0xFFEBDD, accent: 0xFF9458, particles: 0xFFEBDD, 0xFF9458), backdrop: .aurora([Color(hex: 0x4A1650), Color(hex: 0x2C2060)])),
            .choice("kind", artwork: .symbol("globe.americas.fill"), title: "What kind of trip?", options: [
                IntroOption("beach", "Beach", "beach.umbrella.fill"), IntroOption("city", "City", "building.2.fill"),
                IntroOption("nature", "Nature", "mountain.2.fill"), IntroOption("friends", "Visiting", "person.2.fill")
            ], layout: .grid),
            .number("days", title: "How many days away?", message: "A rough idea is enough.", in: 1...21, initial: 7).buttonLabel("Start planning")
        ] + permission("changes", "bell.fill", "When plans change", "A notification if a flight moves or a gate changes.")
    }

    /// Pitch green, floodlights and streaks.
    public static let liveScores = IntroPreset(
        "live-scores", "Live scores", "Scores, teams and fixtures", in: [.sports, .news], asksFor: .notifications,
        artwork: .symbol("soccerball"),
        theme: .preset(
            IntroPalette(0x0A5F33, ink: 0xFFFFFF, accent: 0xF4FF5E, particles: 0xFFFFFF, 0xF4FF5E),
            .family(.default, .black, width: .expanded, title: .title, italic: true), IntroParticles(shape: .streak, count: 1400, motion: .burst, touch: .swirl),
            backdrop: .rays(Color(hex: 0x0C6939)), progress: .counter, controls: .rounded(14)
        )
    ) { permission in
        [
            .page("live", "sportscourt.fill", "Follow every minute", "Live scores, line-ups and tables for the teams you choose."),
            .page("stats", "trophy.fill", "Settle the argument", "Every player, every match, side by side.")
                .mood(IntroPalette(0xF4FF5E, ink: 0x0B2415, accent: 0x0B2415, onAccent: 0xF4FF5E, particles: 0x0B2415, 0x0A7A40)),
            .choice("sports", artwork: .symbol("flag.fill"), title: "What do you watch?", options: [
                IntroOption("football", "Football", "soccerball"), IntroOption("basketball", "Basketball", "basketball.fill"),
                IntroOption("tennis", "Tennis", "tennis.racket"), IntroOption("cricket", "Cricket", "cricket.ball.fill")
            ], selection: .multiple(), layout: .grid),
            .text("team", artwork: .symbol("tshirt.fill"), title: "Who do you support?", placeholder: "Your team")
        ] + permission("goals", "megaphone.fill", "Hear it first", "A notification when your team scores. Mute it whenever you like.")
    }
}
