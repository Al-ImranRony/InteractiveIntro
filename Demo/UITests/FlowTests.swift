import XCTest

/// Plays each brand the way a person would and saves a screenshot of every step.
@MainActor
final class FlowTests: XCTestCase {
    private let app = XCUIApplication()

    override func setUp() async throws { continueAfterFailure = false }

    private func launch(_ brand: String?, _ arguments: [String] = []) {
        app.launchArguments = (brand.map { ["-brand", $0] } ?? []) + arguments
        app.launch()
    }

    private func snapshot(_ name: String, after delay: TimeInterval = 1.5) {
        Thread.sleep(forTimeInterval: delay)
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    private var next: XCUIElement { app.buttons["intro.continue"] }

    private func expectStep(_ id: String, file: StaticString = #filePath, line: UInt = #line) {
        let title = app.staticTexts["intro.title.\(id)"]
        XCTAssertTrue(title.waitForExistence(timeout: 12), "step \(id) did not appear", file: file, line: line)
        let onScreen = expectation(for: NSPredicate { _, _ in MainActor.assumeIsolated { title.isHittable } }, evaluatedWith: nil)
        wait(for: [onScreen], timeout: 5)
    }

    private func expectResult(_ lines: [String]) {
        XCTAssertTrue(app.staticTexts["result.title"].waitForExistence(timeout: 6))
        for line in lines { XCTAssertTrue(app.staticTexts[line].waitForExistence(timeout: 2), "missing “\(line)”") }
    }

    func testTideWithPermission() {
        launch("tide")
        snapshot("tide-0-gathering", after: 0.4)
        snapshot("tide-1-splash", after: 0.7)
        expectStep("breathe")
        snapshot("tide-2-breathe")
        app.swipeLeft()
        expectStep("sleep")
        snapshot("tide-3-sleep")
        next.tap()
        expectStep("goal")
        snapshot("tide-4-goal")
        XCTAssertFalse(next.isEnabled, "a required question must be answered first")
        app.swipeLeft()
        expectStep("goal")
        app.buttons["intro.option.calm"].tap()
        XCTAssertTrue(next.isEnabled)
        snapshot("tide-5-calm")
        next.tap()
        expectStep("reminder")
        snapshot("tide-6-reminder")
        next.tap()
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let allow = springboard.buttons["Allow"]
        if allow.waitForExistence(timeout: 5) { allow.tap() }
        expectResult(["goal: calm", "reminder: granted", "viewed 0 breathe", "viewed 1 sleep", "viewed 2 goal", "viewed 3 reminder", "finished"])
        snapshot("tide-7-result")
        XCTAssertEqual(app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'viewed'")).count, 4, "each step is reported once")
        app.buttons["result.replay"].tap()
        expectStep("breathe")
    }

    func testMarginaliaWithTyping() {
        launch("marginalia")
        snapshot("marginalia-1-splash", after: 2)
        expectStep("quote")
        snapshot("marginalia-2-quote")
        next.tap()
        expectStep("books")
        snapshot("marginalia-3-books")
        next.tap()
        expectStep("genres")
        for id in ["fiction", "history", "science", "poetry"] { app.buttons["intro.option.\(id)"].tap() }
        snapshot("marginalia-4-genres")
        next.tap()
        expectStep("name")
        let field = app.textFields["intro.field.name"]
        field.tap()
        field.typeText("Rony")
        snapshot("marginalia-5-name")
        app.buttons["intro.back"].tap()
        expectStep("genres")
        next.tap()
        expectStep("name")
        next.tap()
        expectResult(["genres: fiction, history, science", "name: Rony"])
    }

    func testPaceWithCustomStep() {
        launch("pace")
        snapshot("pace-1-splash", after: 1.6)
        expectStep("coach")
        snapshot("pace-2-coach")
        next.tap()
        snapshot("pace-3-morph", after: 0.05)
        expectStep("heart")
        snapshot("pace-4-heart")
        // Skipping stops at the first question that has to be answered.
        app.buttons["intro.skip"].tap()
        expectStep("race")
        app.buttons["intro.option.half"].tap()
        snapshot("pace-5-race")
        next.tap()
        let slider = app.sliders.firstMatch
        XCTAssertTrue(slider.waitForExistence(timeout: 4))
        // A drag while the page is still arriving is a swipe, not a slider change.
        Thread.sleep(forTimeInterval: 1.2)
        slider.adjust(toNormalizedSliderPosition: 0.66)
        XCTAssertNotEqual(slider.value as? String, "3", "the slider must win over the pager and the particle touches")
        snapshot("pace-6-days")
        app.buttons["intro.back"].tap()
        expectStep("race")
        next.tap()
        XCTAssertTrue(slider.waitForExistence(timeout: 4))
        next.tap()
        expectResult(["race: half"])
    }

    func testReelSkips() {
        launch("reel")
        expectStep("templates")
        snapshot("reel-1", after: 2.5)
        next.tap()
        expectStep("looks")
        snapshot("reel-2", after: 2.5)
        app.buttons["intro.skip"].tap()
        expectResult(["Skipped", "skipped at looks"])
    }

    func testGalleryAfterSplash() {
        launch(nil)
        snapshot("gallery-0-splash", after: 2.2)
        XCTAssertTrue(app.buttons["brand.tide"].waitForExistence(timeout: 8))
        snapshot("gallery-1", after: 2.5)
        app.buttons["brand.pace"].tap()
        expectStep("coach")
    }

    func testTouchPushesParticles() {
        launch("tide")
        expectStep("breathe")
        // Holding still must not turn into a swipe.
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.32)).press(forDuration: 1.2)
        expectStep("breathe")
    }

    func testTappingContinueWhileTheSplashIsStillLanding() {
        launch("pace")
        XCTAssertTrue(next.waitForExistence(timeout: 12))
        next.tap()
        expectStep("heart")
        // The artwork must have caught up with the step.
        snapshot("early-tap", after: 2)
    }

    func testLargeText() {
        launch("tide", ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXL"])
        expectStep("breathe")
        snapshot("large-1")
        next.tap()
        next.tap()
        expectStep("goal")
        snapshot("large-2")
    }

    func testRightToLeft() {
        launch("marginalia", ["-AppleTextDirection", "YES", "-NSForceRightToLeftWritingDirection", "YES"])
        expectStep("quote")
        snapshot("rtl-1")
        app.swipeRight()
        expectStep("books")
        snapshot("rtl-2")
        next.tap()
        expectStep("genres")
        snapshot("rtl-3")
    }

    func testLandscape() {
        XCUIDevice.shared.orientation = .landscapeLeft
        defer { XCUIDevice.shared.orientation = .portrait }
        launch("pace")
        expectStep("coach")
        snapshot("landscape-1")
        app.buttons["intro.skip"].tap()
        expectStep("race")
        snapshot("landscape-2")
    }
}
