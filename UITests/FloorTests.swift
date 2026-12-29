import XCTest

final class FloorTests: XCTestCase {
  @MainActor func testReport() {
    let app = XCUIApplication()
    app.launchArguments = ["-testReport"]
    app.launch()
    XCTAssertTrue(app.staticTexts["85%"].waitForExistence(timeout: 15))
    XCTAssertTrue(app.staticTexts["Daily trend"].exists)
  }
  @MainActor func testHome() {
    let app = XCUIApplication()
    app.launch()
    XCTAssertTrue(app.textFields["Workstation name"].waitForExistence(timeout: 15))
    XCTAssertFalse(app.buttons["Grade workspace"].isEnabled)
    app.buttons["Settings"].tap()
    XCTAssertTrue(app.navigationBars["Scoring guide"].waitForExistence(timeout: 10))
  }

  @MainActor func testPins() {
    let app = XCUIApplication()
    app.launchArguments = ["-inspect"]
    app.launch()
    let mark = app.otherElements["markPhoto"]
    XCTAssertTrue(mark.waitForExistence(timeout: 12))
    let confirm = app.buttons["Confirm complete count"]
    XCTAssertFalse(confirm.isEnabled)
    mark.coordinate(withNormalizedOffset: CGVector(dx: 0.15, dy: 0.25)).tap()
    XCTAssertTrue(confirm.isEnabled)
    app.buttons["✕ Miss"].tap()
    mark.coordinate(withNormalizedOffset: CGVector(dx: 0.85, dy: 0.75)).tap()
    XCTAssertFalse(confirm.isEnabled)
    app.swipeUp()
    let field = app.descendants(matching: .any)["note-2"].firstMatch
    field.tap()
    field.typeText("Identifier missing")
    XCTAssertTrue(confirm.isEnabled)
    confirm.tap()
    XCTAssertTrue(app.staticTexts["50%"].waitForExistence(timeout: 4))
  }
}
