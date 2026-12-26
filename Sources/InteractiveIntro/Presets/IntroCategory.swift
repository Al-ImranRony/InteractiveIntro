/// The categories an app can choose on the App Store.
///
/// From Apple's list at https://developer.apple.com/app-store/categories/, without Stickers, which have no launch screen.
public enum IntroCategory: String, Sendable, CaseIterable, Identifiable {
    case books = "Books"
    case business = "Business"
    case developerTools = "Developer Tools"
    case education = "Education"
    case entertainment = "Entertainment"
    case finance = "Finance"
    case foodAndDrink = "Food & Drink"
    case games = "Games"
    case graphicsAndDesign = "Graphics & Design"
    case healthAndFitness = "Health & Fitness"
    case kids = "Kids"
    case lifestyle = "Lifestyle"
    case magazinesAndNewspapers = "Magazines & Newspapers"
    case medical = "Medical"
    case music = "Music"
    case navigation = "Navigation"
    case news = "News"
    case photoAndVideo = "Photo & Video"
    case productivity = "Productivity"
    case reference = "Reference"
    case safariExtensions = "Safari Extensions"
    case shopping = "Shopping"
    case socialNetworking = "Social Networking"
    case sports = "Sports"
    case travel = "Travel"
    case utilities = "Utilities"
    case weather = "Weather"

    public var id: String { rawValue }
}
