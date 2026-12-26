/// Decides how long the splash stays up.
enum SplashHold {
    /// Returns once `minimum` has passed and `prepare` has ended, or at `maximum` if `prepare` is still
    /// running. `prepare` is never cancelled, because the app still needs its result.
    @MainActor
    static func wait(
        minimum: Duration,
        maximum: Duration,
        prepare: (@MainActor @Sendable () async -> Void)?
    ) async {
        let clock = ContinuousClock()
        let start = clock.now

        if let prepare {
            // A task group would wait for `prepare` even after the limit, so race two loose tasks.
            let (first, finish) = AsyncStream.makeStream(of: Void.self)
            Task { await prepare(); finish.finish() }
            let limit = Task { try? await Task.sleep(for: maximum); finish.finish() }
            for await _ in first {}
            limit.cancel()
        }
        try? await clock.sleep(until: start + minimum)
    }
}
