import XCTest

/// Plays the Carousel flow with gestures, with the button alone, and with Skip.
@MainActor
final class CarouselTests: XCTestCase {
    private let app = XCUIApplication()
    private var next: XCUIElement { app.buttons["intro.continue"] }
    private var scene: XCUIElement { app.descendants(matching: .any)["intro.scene"].firstMatch }

    override func setUp() async throws { continueAfterFailure = false }

    private func launch(_ arguments: [String] = []) {
        app.launchArguments = ["-flow", "carousel", "-prompts", "off"] + arguments
        app.launch()
        expectStep("grid")
        Thread.sleep(forTimeInterval: 1)
    }

    private func snapshot(_ name: String, after delay: TimeInterval = 1.2) {
        Thread.sleep(forTimeInterval: delay)
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    private func isOnScreen(_ id: String) -> Bool {
        let title = app.staticTexts["intro.title.\(id)"]
        return title.exists && title.isHittable
    }

    private func expectStep(_ id: String, line: UInt = #line) {
        let shown = expectation(for: NSPredicate { _, _ in MainActor.assumeIsolated { self.isOnScreen(id) } }, evaluatedWith: nil)
        XCTAssertEqual(XCTWaiter().wait(for: [shown], timeout: 12), .completed, "step \(id) did not appear", line: line)
    }

    private func drag(from: (Double, Double), to: (Double, Double), hold: TimeInterval = 0) {
        app.coordinate(withNormalizedOffset: CGVector(dx: from.0, dy: from.1)).press(
            forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: to.0, dy: to.1)),
            withVelocity: .default, thenHoldForDuration: hold
        )
    }

    func testWithGestures() {
        launch()
        snapshot("1-loose", after: 0)
        // Sideways on purpose: while the photos are loose a swipe must gather them, not turn the page.
        drag(from: (0.8, 0.4), to: (0.2, 0.35))
        snapshot("2-gathered")
        XCTAssertTrue(isOnScreen("grid"), "the swipe turned the page instead of gathering the photos")
        scene.tap()
        snapshot("3-second-layout")

        drag(from: (0.9, 0.4), to: (0.1, 0.4))
        expectStep("carousel")
        snapshot("4-first-post")
        drag(from: (0.8, 0.4), to: (0.2, 0.4))
        snapshot("5-second-post")
        XCTAssertTrue(isOnScreen("carousel"), "swiping the posts turned the page")
        // Back to the first post, then past it: the cuts close again.
        drag(from: (0.2, 0.4), to: (0.8, 0.4))
        Thread.sleep(forTimeInterval: 1)
        drag(from: (0.1, 0.4), to: (0.9, 0.4))
        expectStep("grid")
        snapshot("6-joined-again")

        next.tap()
        expectStep("carousel")
        for _ in 0..<3 where isOnScreen("carousel") {
            drag(from: (0.8, 0.4), to: (0.2, 0.4))
            Thread.sleep(forTimeInterval: 1)
        }
        expectStep("kind")
        app.buttons["intro.option.carousels"].tap()
        snapshot("7-question")
        next.tap()
        expectStep("photos")
        snapshot("8-photos")
        next.tap()
        expectStep("preview")
        snapshot("9-yours-carousel", after: 1.8)
        next.tap()
        XCTAssertTrue(app.staticTexts["result.title"].waitForExistence(timeout: 6))
    }

    func testWithTheButtonAlone() {
        launch()
        next.tap()
        snapshot("gathered-by-button")
        XCTAssertTrue(isOnScreen("grid"), "the first tap gathers the photos")
        next.tap()
        expectStep("carousel")
        next.tap()
        expectStep("kind")
        app.buttons["intro.option.reels"].tap()
        next.tap()
        expectStep("photos")
        next.tap()
        expectStep("preview")
        snapshot("yours-tall", after: 1.8)
        next.tap()
        XCTAssertTrue(app.staticTexts["result.title"].waitForExistence(timeout: 6))
    }

    func testSkip() {
        launch()
        app.buttons["intro.skip"].tap()
        XCTAssertTrue(app.staticTexts["result.title"].waitForExistence(timeout: 6))
        XCTAssertTrue(app.staticTexts["Skipped, so the app opens straight away."].exists)
    }

    func testLargeTextAndLandscape() {
        launch(["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL"])
        next.tap()
        snapshot("large-text")
        XCUIDevice.shared.orientation = .landscapeLeft
        snapshot("landscape", after: 2)
        XCTAssertTrue(next.isHittable)
        XCUIDevice.shared.orientation = .portrait
    }

    /// The real library and the real system prompt, answered the way a person would.
    func testAllowingPhotos() {
        answerThePrompt("Allow Full Access")
        expectStep("preview")
        snapshot("real-library", after: 2)
    }

    func testRefusingPhotos() {
        answerThePrompt("Don’t Allow")
        XCTAssertTrue(app.staticTexts["result.title"].waitForExistence(timeout: 6), "a refusal should end the flow")
    }

    private func answerThePrompt(_ answer: String) {
        app.resetAuthorizationStatus(for: .photos)
        launch(["-prompts", "on"])
        next.tap()
        for step in ["carousel", "kind", "photos"] {
            next.tap()
            expectStep(step)
        }
        next.tap()
        let button = XCUIApplication(bundleIdentifier: "com.apple.springboard").buttons[answer]
        XCTAssertTrue(button.waitForExistence(timeout: 30), "the system prompt did not appear")
        button.tap()
    }
}
