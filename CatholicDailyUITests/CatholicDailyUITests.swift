import XCTest

/// Drives the real app in the simulator and captures a screenshot of each
/// screen, so layout and navigation are checked on device, not just compiled.
final class CatholicDailyUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
        // Launch arguments override UserDefaults, so every test starts in
        // English on the same liturgical day.
        app.launchArguments = ["-appLanguage", "en", "-appDate", "2026-12-02"]
        app.launch()
    }

    func testA_GospelOpensOnLaunch() throws {
        XCTAssertTrue(
            app.staticTexts["Matthew 15:29–37"].waitForExistence(timeout: 20),
            "The Gospel is already open on launch"
        )
        XCTAssertTrue(
            app.staticTexts.containing(NSPredicate(format: "label CONTAINS 'he came nigh the sea of Galilee'")).firstMatch.exists,
            "Gospel verses render without a tap"
        )
        XCTAssertFalse(app.staticTexts["Douay-Rheims"].exists, "The edition label stays out of the daily reading")
        attach("01-gospel")

        // Highlight a verse, then check it in Saved.
        let verse = app.staticTexts.containing(NSPredicate(format: "label CONTAINS 'he came nigh the sea of Galilee'")).firstMatch
        verse.tap()
        attach("02-gospel-highlight")

        app.buttons["Saved"].tap()
        XCTAssertTrue(app.staticTexts["Highlights"].waitForExistence(timeout: 10), "Saved sheet opens")
        XCTAssertTrue(app.staticTexts["Matthew 15:29"].exists, "Highlight is listed")
        attach("03-saved")
        app.buttons["Done"].tap()

        // The highlight must survive a relaunch.
        app.terminate()
        app.launch()
        app.buttons["Saved"].tap()
        XCTAssertTrue(app.staticTexts["Matthew 15:29"].waitForExistence(timeout: 15), "Highlight persists after relaunch")
    }

    func testB_ReadingsTab() throws {
        XCTAssertTrue(app.staticTexts["Matthew 15:29–37"].waitForExistence(timeout: 20))
        app.tabBars.buttons["Readings"].tap()

        XCTAssertTrue(app.staticTexts["First reading"].waitForExistence(timeout: 10), "Readings tab lists the readings")
        XCTAssertTrue(app.staticTexts["Responsorial psalm"].exists)
        attach("04-readings")

        // The Gospel row returns to the Gospel tab.
        app.staticTexts["Gospel"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Matthew 15:29–37"].waitForExistence(timeout: 10), "Gospel row jumps to the Gospel tab")
    }

    func testC_BibleAndChapterReader() throws {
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

    func testD_LanguageSwitch() throws {
        XCTAssertTrue(app.staticTexts["Matthew 15:29–37"].waitForExistence(timeout: 20))
        app.buttons["Settings"].tap()
        XCTAssertTrue(app.staticTexts["Language"].waitForExistence(timeout: 5), "Settings sheet opens")
        attach("08-settings")

        app.buttons.containing(.staticText, identifier: "Polski").firstMatch.tap()
        app.buttons["Gotowe"].tap()

        XCTAssertTrue(app.staticTexts["Mateusza 15:29–37"].waitForExistence(timeout: 15), "Gospel heading switches to Polish")
        attach("09-polish")

        app.tabBars.buttons["Czytania"].tap()
        XCTAssertTrue(app.staticTexts["Czytanie I"].waitForExistence(timeout: 10), "Readings tab switches to Polish")
        attach("10-polish-readings")
    }

    func testE_DeuterocanonicalFallsBack() throws {
        app.terminate()
        app.launchArguments = ["-appLanguage", "pl", "-appDate", "2026-12-02"]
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

    func testF_ColourPalette() throws {
        XCTAssertTrue(app.staticTexts["Matthew 15:29–37"].waitForExistence(timeout: 20))
        let verse = app.staticTexts.containing(NSPredicate(format: "label CONTAINS 'he came nigh the sea of Galilee'")).firstMatch
        verse.press(forDuration: 0.7)

        XCTAssertTrue(app.buttons["Sage"].waitForExistence(timeout: 5), "Long press opens the colour palette")
        XCTAssertTrue(app.buttons["Amber"].exists, "Every colour is named")
        attach("12-palette")

        app.buttons["Sage"].tap()
        app.buttons["Saved"].tap()
        XCTAssertTrue(app.staticTexts["Matthew 15:29"].waitForExistence(timeout: 10), "The coloured highlight is saved")
        attach("13-saved-sage")
    }

    func testG_SwipeDays() throws {
        XCTAssertTrue(app.staticTexts["Matthew 15:29–37"].waitForExistence(timeout: 20))

        app.swipeLeft()
        XCTAssertTrue(app.staticTexts["Mark 16:15–20"].waitForExistence(timeout: 10), "Swipe left shows the next day")
        attach("14-next-day")

        app.buttons["Today"].tap()
        XCTAssertTrue(app.staticTexts["Matthew 15:29–37"].waitForExistence(timeout: 10), "Today returns to the current day")
    }

    func testH_ScrollAndFullChapter() throws {
        XCTAssertTrue(app.staticTexts["Matthew 15:29–37"].waitForExistence(timeout: 20))

        for _ in 0..<4 {
            app.swipeUp()
        }
        XCTAssertTrue(app.buttons["Read full chapter"].waitForExistence(timeout: 5), "The passage scrolls and offers the full chapter")
        attach("15-full-chapter")

        app.buttons["Read full chapter"].tap()
        XCTAssertTrue(app.staticTexts["Chapter 15"].waitForExistence(timeout: 10), "The full chapter opens")
        attach("16-chapter-15")
    }

    func testI_WeekdayBeatsEmptyVigil() throws {
        XCTAssertTrue(app.staticTexts["Matthew 15:29–37"].waitForExistence(timeout: 20))

        app.swipeLeft()
        XCTAssertTrue(app.staticTexts["Mark 16:15–20"].waitForExistence(timeout: 10))
        app.swipeLeft()
        XCTAssertTrue(app.staticTexts["Matthew 9:27–31"].waitForExistence(timeout: 10))
        app.swipeLeft()

        XCTAssertTrue(
            app.staticTexts.containing(NSPredicate(format: "label CONTAINS 'And Jesus went about all the cities'")).firstMatch.waitForExistence(timeout: 10),
            "The weekday Gospel wins over the empty vigil entry"
        )
        XCTAssertFalse(app.staticTexts["No readings for this day."].exists)
        attach("17-saturday")
    }

    func testJ_PolishVigilDayUsesWeekday() throws {
        app.terminate()
        app.launchArguments = ["-appLanguage", "pl", "-appDate", "2026-12-05"]
        app.launch()

        XCTAssertTrue(
            app.staticTexts.containing(NSPredicate(format: "label CONTAINS 'Mateusza 9:35–38'")).firstMatch.waitForExistence(timeout: 20),
            "The Polish Gospel resolves on the Advent vigil day"
        )
        XCTAssertTrue(
            app.staticTexts.containing(NSPredicate(format: "label CONTAINS 'I obchodził Jezus wszystkie miasta'")).firstMatch.exists,
            "The weekday Gospel text renders"
        )
        XCTAssertFalse(app.staticTexts["Ta księga nie występuje w tym wydaniu."].exists)
        XCTAssertFalse(app.staticTexts["Second Sunday of Advent Vigil Mass"].exists)

        for _ in 0..<6 {
            app.swipeUp()
        }
        XCTAssertTrue(
            app.staticTexts["Sobota I tygodnia Adwentu"].waitForExistence(timeout: 5),
            "The celebration name is Polish"
        )
        attach("18-polish-vigil-day")
    }

    func testK_SundayReadingsFallback() throws {
        app.terminate()
        app.launchArguments = ["-appLanguage", "en", "-appDate", "2026-12-06"]
        app.launch()

        XCTAssertTrue(app.staticTexts["Mark 1:1–8"].waitForExistence(timeout: 20), "Sunday Gospel resolves")
        XCTAssertTrue(
            app.staticTexts.containing(NSPredicate(format: "label CONTAINS 'The beginning of the Gospel'")).firstMatch.exists,
            "Sunday Gospel text renders"
        )

        for _ in 0..<6 {
            app.swipeUp()
        }
        XCTAssertTrue(app.staticTexts["2nd Sunday of Advent"].waitForExistence(timeout: 5), "Sunday celebration shows")
        attach("19-sunday")
    }

    private func attach(_ name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }
}
