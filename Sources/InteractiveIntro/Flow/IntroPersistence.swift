import Foundation

/// Remembers which version of a flow has been seen.
public struct IntroPersistence: Sendable {
    let seenVersion: @Sendable (_ id: String) -> Int?
    let setSeenVersion: @Sendable (_ id: String, _ version: Int?) -> Void

    /// Supply your own storage, for example to follow an account across devices.
    public init(
        seenVersion: @escaping @Sendable (_ id: String) -> Int?,
        setSeenVersion: @escaping @Sendable (_ id: String, _ version: Int?) -> Void
    ) {
        self.seenVersion = seenVersion
        self.setSeenVersion = setSeenVersion
    }

    /// Stored in `UserDefaults.standard`.
    public static let standard = userDefaults(suiteName: nil)

    /// Never remembers, so the flow always shows. Useful for previews and a "Replay intro" setting.
    public static let none = IntroPersistence(seenVersion: { _ in nil }, setSeenVersion: { _, _ in })

    /// Stored in a named `UserDefaults` suite, such as an app group.
    public static func userDefaults(suiteName: String?) -> IntroPersistence {
        @Sendable func defaults() -> UserDefaults { suiteName.flatMap(UserDefaults.init(suiteName:)) ?? .standard }
        @Sendable func key(_ id: String) -> String { "InteractiveIntro.seen.\(id)" }
        return IntroPersistence(
            seenVersion: { defaults().object(forKey: key($0)) as? Int },
            setSeenVersion: { defaults().set($1, forKey: key($0)) }
        )
    }

    /// Forgets that a flow was seen.
    public func reset(_ id: String) { setSeenVersion(id, nil) }

    func needsToShow(_ id: String, version: Int) -> Bool {
        guard let seen = seenVersion(id) else { return true }
        return seen < version
    }
}
