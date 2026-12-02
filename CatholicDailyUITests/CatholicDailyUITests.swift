import XCTest

/// Drives the real app in the simulator and captures a screenshot of each
/// screen, so layout and navigation are checked on device, not just compiled.
final class CatholicDailyUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
        // Launch arguments override UserDefaults, so every test starts in English.
        app.launchArguments = ["-appLanguage", "en"]
        app.launch()
    }

    func testA_ReadingHighlightAndSaved() throws {
        XCTAssertTrue(app.staticTexts["Readings"].waitForExistence(timeout: 20), "Today tab shows readings")
        attach("01-today")

        app.staticTexts["First reading"].firstMatch.tap()
        XCTAssertTrue(
            app.staticTexts.containing(NSPredicate(format: "label BEGINSWITH 'Isaias'")).firstMatch.waitForExistence(timeout: 10),
            "Reading detail shows the localized reference"
        )
        XCTAssertTrue(app.staticTexts["Douay-Rheims"].exists, "Reading detail names the edition")
        attach("02-reading")

        let verse = app.staticTexts.containing(NSPredicate(format: "label CONTAINS 'Lo, this is our God'")).firstMatch
        XCTAssertTrue(verse.waitForExistence(timeout: 5), "Passage verses render")
        verse.tap()
        attach("03-highlight")

        app.navigationBars.buttons.element(boundBy: 0).tap()
        app.tabBars.buttons["Saved"].tap()
        XCTAssertTrue(app.staticTexts["Highlights"].waitForExistence(timeout: 10), "Saved tab shows highlights")
        XCTAssertTrue(app.staticTexts["Isaias 25:9"].exists, "Highlight is listed")
        attach("04-saved")

        // The highlight must survive a relaunch.
        app.terminate()
        app.launch()
        app.tabBars.buttons["Saved"].tap()
        XCTAssertTrue(app.staticTexts["Isaias 25:9"].waitForExistence(timeout: 15), "Highlight persists after relaunch")
    }

    func testB_BibleAndChapterReader() throws {
        app.tabBars.buttons["Bible"].tap()
        XCTAssertTrue(app.staticTexts["Old Testament"].waitForExistence(timeout: 10), "Bible tab lists the testaments")
        attach("05-bible")

        app.staticTexts["Genesis"].firstMatch.tap()
        let chapter = app.buttons["1"].firstMatch
        XCTAssertTrue(chapter.waitForExistence(timeout: 10), "Chapter grid appears")
        attach("06-chapters")
        chapter.tap()

        XCTAssertTrue(
            app.staticTexts.containing(NSPredicate(format: "label CONTAINS 'In the beginning'")).firstMatch.waitForExistence(timeout: 10),
            "Genesis 1 renders"
        )
        attach("07-reader")
    }

    func testC_LanguageSwitch() throws {
        XCTAssertTrue(app.staticTexts["Readings"].waitForExistence(timeout: 20))
        app.buttons["Settings"].tap()
        XCTAssertTrue(app.staticTexts["Language"].waitForExistence(timeout: 5), "Settings sheet opens")
        attach("08-settings")

        app.buttons.containing(.staticText, identifier: "Polski").firstMatch.tap()
        app.buttons["Gotowe"].tap()

        XCTAssertTrue(app.staticTexts["Czytania"].waitForExistence(timeout: 15), "Today tab switches to Polish")
        XCTAssertTrue(app.staticTexts["Środa I tygodnia Adwentu"].exists, "Celebration is translated")
        attach("09-polish")

        app.tabBars.buttons["Biblia"].tap()
        XCTAssertTrue(app.staticTexts["Stary Testament"].waitForExistence(timeout: 10), "Bible tab switches to Polish")
        attach("10-polish-bible")
    }

    func testD_DeuterocanonicalFallsBack() throws {
        app.terminate()
        app.launchArguments = ["-appLanguage", "pl"]
        app.launch()

        app.tabBars.buttons["Biblia"].tap()
        XCTAssertTrue(app.staticTexts["Stary Testament"].waitForExistence(timeout: 15))

        let wisdom = app.staticTexts["Mądrości"]
        var swipes = 0
        while !wisdom.exists && swipes < 12 {
            app.swipeUp()
            swipes += 1
        }
        XCTAssertTrue(wisdom.exists, "Deuterocanonical book is listed in Polish")
        wisdom.tap()

        let chapter = app.buttons["1"].firstMatch
        XCTAssertTrue(chapter.waitForExistence(timeout: 10))
        chapter.tap()

        XCTAssertTrue(
            app.staticTexts["Douay-Rheims"].waitForExistence(timeout: 10),
            "Polish edition lacks Wisdom, so the reader names the fallback edition"
        )
        attach("11-fallback")
    }

    private func attach(_ name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }
}
