import XCTest

final class WorkspaceTests: XCTestCase {
    @MainActor func testWorkspaceLaunches() {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.buttons["Open"].firstMatch.waitForExistence(timeout:10))
        let attachment = XCTAttachment(screenshot:app.windows.firstMatch.screenshot())
        attachment.name = "Workspace"
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
