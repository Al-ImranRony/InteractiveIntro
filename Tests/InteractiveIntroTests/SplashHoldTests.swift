import Testing
@testable import InteractiveIntro

@MainActor
struct SplashHoldTests {
    private func elapsed(_ work: () async -> Void) async -> Duration { await ContinuousClock().measure { await work() } }

    @Test func staysForTheMinimum() async {
        let time = await elapsed { await SplashHold.wait(minimum: .milliseconds(200), maximum: .seconds(5), prepare: {}) }
        #expect(time >= .milliseconds(200))
    }

    @Test func waitsForWork() async {
        var isReady = false
        await SplashHold.wait(minimum: .zero, maximum: .seconds(5)) {
            try? await Task.sleep(for: .milliseconds(200))
            isReady = true
        }
        #expect(isReady)
    }

    @Test func givesUpAtTheMaximumWithoutCancellingTheWork() async {
        // The work ends only when the test says so, which keeps the test independent of machine speed.
        let (gate, open) = AsyncStream.makeStream(of: Void.self)
        let (done, finish) = AsyncStream.makeStream(of: Bool.self)
        await SplashHold.wait(minimum: .zero, maximum: .milliseconds(100)) {
            for await _ in gate {}
            finish.yield(Task.isCancelled)
            finish.finish()
        }
        open.finish()
        var wasCancelled: Bool?
        for await value in done { wasCancelled = value }
        #expect(wasCancelled == false)
    }
}
