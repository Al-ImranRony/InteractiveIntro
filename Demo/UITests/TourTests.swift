import InteractiveIntro
import XCTest

/// Plays every preset from start to finish and saves a screenshot of each step.
///
/// Set `TEST_RUNNER_COLORS=orange-black` to see them all in another pair of colors.
/// The presets are split over several classes so that simulators can share the work.
@MainActor
class Tour: XCTestCase {
    func play(part: Int, of parts: Int) {
        let environment = ProcessInfo.processInfo.environment
        let only = environment["PRESETS"]?.split(separator: ",").map(String.init)
        for (index, preset) in IntroPreset.all.enumerated() where index % parts == part {
            if let only, !only.contains(preset.id) { continue }
            XCTContext.runActivity(named: preset.id) { _ in play(preset, colors: environment["COLORS"] ?? "original") }
        }
    }

    private func play(_ preset: IntroPreset, colors: String) {
        let app = XCUIApplication()
        app.launchArguments = ["-preset", preset.id, "-colors", colors, "-prompts", "off"]
        app.launch()
        let next = app.buttons["intro.continue"]
        let steps = IntroConfiguration.preset(preset, name: "Name") { true }.steps
        snapshot("\(preset.id)_0-splash", after: 1.2)

        for (index, step) in steps.enumerated() {
            let title = app.descendants(matching: .any)["intro.title.\(step.id)"].firstMatch
            XCTAssertTrue(title.waitForExistence(timeout: 12), "\(preset.id) never reached \(step.id)")
            snapshot("\(preset.id)_\(index + 1)-\(step.id)", after: index == 0 ? 2.2 : 1.7)
            if let option = step.options.first {
                app.buttons["intro.option.\(option.id)"].tap()
                snapshot("\(preset.id)_\(index + 1)-\(step.id)-picked", after: 1.2)
            }
            let field = app.textFields["intro.field.\(step.id)"]
            if field.exists {
                field.tap()
                field.typeText("Rony")
                snapshot("\(preset.id)_\(index + 1)-\(step.id)-typed", after: 1.2)
            }
            XCTAssertTrue(next.isEnabled, "\(preset.id) is stuck on \(step.id)")
            next.tap()
        }
        XCTAssertTrue(app.staticTexts["result.title"].waitForExistence(timeout: 6), "\(preset.id) did not finish")
        XCTAssertTrue(app.staticTexts["Completed"].exists)
    }

    private func snapshot(_ name: String, after delay: TimeInterval) {
        Thread.sleep(forTimeInterval: delay)
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}

final class TourPart1: Tour { func testPlaysThrough() { play(part: 0, of: 6) } }
final class TourPart2: Tour { func testPlaysThrough() { play(part: 1, of: 6) } }
final class TourPart3: Tour { func testPlaysThrough() { play(part: 2, of: 6) } }
final class TourPart4: Tour { func testPlaysThrough() { play(part: 3, of: 6) } }
final class TourPart5: Tour { func testPlaysThrough() { play(part: 4, of: 6) } }
final class TourPart6: Tour { func testPlaysThrough() { play(part: 5, of: 6) } }
