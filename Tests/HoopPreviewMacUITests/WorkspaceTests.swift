import XCTest

final class WorkspaceTests: XCTestCase {
    @MainActor func testWorkspaceLaunches() {
        let app = XCUIApplication()
        app.launchArguments = ["-ApplePersistenceIgnoreState","YES"]
        app.launch()
        app.activate()
        defer { app.terminate() }
        XCTAssertTrue(app.buttons["openFolder"].waitForExistence(timeout:10))
        let attachment = XCTAttachment(screenshot:app.windows.firstMatch.screenshot())
        attachment.name = "Overview"
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    @MainActor func testLightAppearance() {
        let app = XCUIApplication()
        app.launchArguments = ["-ApplePersistenceIgnoreState","YES"]
        app.launch()
        app.activate()
        defer { app.terminate() }
        app.outlines.firstMatch.staticTexts["Settings"].click()
        let appearance = app.descendants(matching:.any).matching(identifier:"appearancePicker").firstMatch
        XCTAssertTrue(appearance.waitForExistence(timeout:10))
        appearance.click()
        app.menuItems["Light"].click()
        XCTAssertTrue(appearance.waitForExistence(timeout:10))
        let attachment = XCTAttachment(screenshot:app.windows.firstMatch.screenshot())
        attachment.name = "Light settings"
        attachment.lifetime = .keepAlways
        add(attachment)
        appearance.click()
        app.menuItems["Dark"].click()
    }

    @MainActor func testInspectFixture() {
        let app = XCUIApplication()
        app.launchArguments = ["-ApplePersistenceIgnoreState","YES"]
        app.launch()
        app.activate()
        defer { app.terminate() }
        let root = URL(fileURLWithPath:#filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        app.open(root.appendingPathComponent("Fixtures/PES/flora.pes"))
        XCTAssertTrue(app.staticTexts["designTitle"].waitForExistence(timeout:15))
        let attachment = XCTAttachment(screenshot:app.windows.firstMatch.screenshot())
        attachment.name = "Inspector"
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
