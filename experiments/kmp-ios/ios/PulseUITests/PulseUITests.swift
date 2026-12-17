import XCTest

final class PulseUITests: XCTestCase {
    func testKotlinSignalChangesWhenSampled() {
        let app = XCUIApplication()
        app.launch()

        let signal = app.staticTexts["signal-caption"]
        XCTAssertTrue(signal.waitForExistence(timeout: 15))
        XCTAssertEqual(signal.label, "Kotlin/Native signal: 0")

        app.buttons["sample-signal"].tap()
        XCTAssertEqual(signal.label, "Kotlin/Native signal: 21")
    }
}
