import XCTest

/// Plays flows the way a person would, with the detours people take.
@MainActor
final class FlowTests: XCTestCase {
    private let app = XCUIApplication()

    override func setUp() async throws { continueAfterFailure = false }

    private func launch(_ preset: String?, _ arguments: [String] = []) {
        app.launchArguments = (preset.map { ["-preset", $0] } ?? []) + arguments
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

    func testSleepWithPermission() {
        launch("sleep")
        snapshot("sleep-0-gathering", after: 0.4)
        snapshot("sleep-1-splash", after: 0.7)
        expectStep("breathe")
        snapshot("sleep-2-breathe")
        app.swipeLeft()
        expectStep("sleep")
        snapshot("sleep-3-sleep")
        next.tap()
        expectStep("goal")
        snapshot("sleep-4-goal")
        XCTAssertFalse(next.isEnabled, "a required question must be answered first")
        app.swipeLeft()
        expectStep("goal")
        app.buttons["intro.option.calm"].tap()
        XCTAssertTrue(next.isEnabled)
        snapshot("sleep-5-calm")
        next.tap()
        expectStep("reminder")
        snapshot("sleep-6-reminder")
        next.tap()
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let allow = springboard.buttons["Allow"]
        if allow.waitForExistence(timeout: 5) { allow.tap() }
        expectResult(["goal: calm", "reminder: granted", "viewed 0 breathe", "viewed 1 sleep", "viewed 2 goal", "viewed 3 reminder", "finished"])
        snapshot("sleep-7-result")
        XCTAssertEqual(app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'viewed'")).count, 4, "each step is reported once")
        app.buttons["result.replay"].tap()
        expectStep("breathe")
    }

    func testReadingWithTyping() {
        launch("reading")
        snapshot("reading-1-splash", after: 2)
        expectStep("quote")
        snapshot("reading-2-quote")
        next.tap()
        expectStep("books")
        snapshot("reading-3-books")
        next.tap()
        expectStep("genres")
        for id in ["fiction", "history", "science", "poetry"] { app.buttons["intro.option.\(id)"].tap() }
        snapshot("reading-4-genres")
        next.tap()
        expectStep("name")
        let field = app.textFields["intro.field.name"]
        field.tap()
        field.typeText("Rony")
        snapshot("reading-5-name")
        app.buttons["intro.back"].tap()
        expectStep("genres")
        next.tap()
        expectStep("name")
        next.tap()
        expectResult(["genres: fiction, history, science", "name: Rony"])
    }

    func testRunningWithNumber() {
        launch("running", ["-prompts", "off"])
        snapshot("running-1-splash", after: 1.6)
        expectStep("coach")
        snapshot("running-2-coach")
        next.tap()
        snapshot("running-3-morph", after: 0.05)
        expectStep("heart")
        snapshot("running-4-heart")
        // Skipping stops at the first question that has to be answered.
        app.buttons["intro.skip"].tap()
        expectStep("race")
        app.buttons["intro.option.half"].tap()
        snapshot("running-5-race")
        next.tap()
        expectStep("days")
        let slider = app.sliders["intro.slider.days"]
        // A drag while the page is still arriving is a swipe, not a slider change.
        Thread.sleep(forTimeInterval: 1.2)
        slider.adjust(toNormalizedSliderPosition: 0.66)
        XCTAssertEqual(slider.value as? String, "5", "the slider must win over the pager and the particle touches")
        snapshot("running-6-days")
        app.buttons["intro.back"].tap()
        expectStep("race")
        next.tap()
        expectStep("days")
        next.tap()
        expectStep("reminder")
        next.tap()
        expectResult(["race: half", "days: 5", "reminder: granted"])
    }

    func testShortVideoSkips() {
        launch("short-video")
        expectStep("watch")
        snapshot("short-video-1", after: 2.5)
        next.tap()
        expectStep("make")
        app.buttons["intro.skip"].tap()
        // A feed cannot start without topics, so skipping stops there.
        expectStep("topics")
        app.buttons["intro.option.music"].tap()
        next.tap()
        expectStep("handle")
        let field = app.textFields["intro.field.handle"]
        field.tap()
        field.typeText("no spaces allowed")
        XCTAssertFalse(next.isEnabled, "a handle with spaces must not pass")
    }

    func testHome() {
        launch(nil)
        snapshot("home-0-splash", after: 2.2)
        XCTAssertTrue(app.staticTexts["home.name.short-video"].waitForExistence(timeout: 8))
        snapshot("home-1", after: 2)
        app.swipeStage()
        XCTAssertTrue(app.staticTexts["home.name.invoicing"].waitForExistence(timeout: 3), "a swipe shows the next flow")
        snapshot("home-2-swiped", after: 1.5)
        app.buttons["home.next"].tap()
        XCTAssertTrue(app.staticTexts["home.name.sleep"].waitForExistence(timeout: 3))
        snapshot("home-3-next", after: 1.5)

        app.pickCategory("Graphics & Design")
        app.buttons["home.all"].tap()
        XCTAssertTrue(app.buttons["flow.carousel"].waitForExistence(timeout: 3))
        snapshot("home-4-graphics", after: 1.5)
        app.buttons["flow.carousel"].tap()
        XCTAssertTrue(app.staticTexts["home.name.carousel"].waitForExistence(timeout: 3), "picking a flow brings it to the stage")
        snapshot("home-5-carousel", after: 1.8)
        app.buttons["home.play"].tap()
        expectStep("grid")
    }

    func testHomeInOtherColors() {
        launch(nil)
        XCTAssertTrue(app.staticTexts["home.name.short-video"].waitForExistence(timeout: 12))
        app.pickCategory("Finance")
        app.buttons["home.colors"].tap()
        XCTAssertTrue(app.buttons["look.orange-black"].waitForExistence(timeout: 3))
        app.buttons["look.orange-black"].tap()
        snapshot("home-6-colors", after: 1.2)
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.81))
            .press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.99)))
        XCTAssertTrue(app.buttons["look.orange-black"].waitForNonExistence(timeout: 3))
        app.buttons["home.next"].tap()
        XCTAssertTrue(app.staticTexts["home.name.invoicing"].waitForExistence(timeout: 3))
        XCTAssertFalse(app.buttons["home.next"].isEnabled, "Finance has two flows")
        app.buttons["home.play"].tap()
        expectStep("send")
    }

    func testHomeWithLargeTextAndLandscape() {
        launch(nil, ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL"])
        XCTAssertTrue(app.buttons["home.play"].waitForExistence(timeout: 12))
        snapshot("home-7-large", after: 2)
        XCTAssertTrue(app.buttons["home.play"].isHittable)
        XCUIDevice.shared.orientation = .landscapeLeft
        snapshot("home-8-landscape", after: 2)
        XCTAssertTrue(app.buttons["home.play"].isHittable)
        XCUIDevice.shared.orientation = .portrait
    }

    func testTouchPushesParticles() {
        launch("sleep")
        expectStep("breathe")
        // Holding still must not turn into a swipe.
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.32)).press(forDuration: 1.2)
        expectStep("breathe")
    }

    func testTappingContinueWhileTheSplashIsStillLanding() {
        launch("running")
        XCTAssertTrue(next.waitForExistence(timeout: 12))
        next.tap()
        expectStep("heart")
        // The artwork must have caught up with the step.
        snapshot("early-tap", after: 2)
    }

    func testLargeText() {
        launch("sleep", ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXL"])
        expectStep("breathe")
        snapshot("large-1")
        next.tap()
        next.tap()
        expectStep("goal")
        snapshot("large-2")
    }

    func testRightToLeft() {
        launch("reading", ["-AppleTextDirection", "YES", "-NSForceRightToLeftWritingDirection", "YES"])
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
        launch("running")
        expectStep("coach")
        snapshot("landscape-1")
        app.buttons["intro.skip"].tap()
        expectStep("race")
        snapshot("landscape-2")
    }
}

private extension XCUIApplication {
    /// Scrolls the row of categories until one is on screen, then taps it.
    func swipeStage() {
        let stage = descendants(matching: .any)["home.stage"].firstMatch
        stage.coordinate(withNormalizedOffset: CGVector(dx: 0.85, dy: 0.5))
            .press(forDuration: 0.05, thenDragTo: stage.coordinate(withNormalizedOffset: CGVector(dx: 0.15, dy: 0.5)))
    }

    func pickCategory(_ name: String) {
        let chip = buttons["category.\(name)"]
        for _ in 0..<8 where !(chip.exists && frame.contains(chip.frame)) {
            let height = buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'category.'")).firstMatch.frame.midY / frame.height
            coordinate(withNormalizedOffset: CGVector(dx: 0.85, dy: height))
                .press(forDuration: 0.05, thenDragTo: coordinate(withNormalizedOffset: CGVector(dx: 0.25, dy: height)))
        }
        chip.tap()
    }
}
