import XCTest
@testable import Hopes

@MainActor
final class PullToRefreshTests: XCTestCase {
    func testPullRunsRefreshAndEndsSpinner() async throws {
        let controller = AppPageViewController()
        controller.loadViewIfNeeded()
        let finished = expectation(description: "새로고침 실행")
        let control = try XCTUnwrap(controller.installPullToRefresh(enabled: true) { finished.fulfill() })

        XCTAssertIdentical(controller.scrollView.refreshControl, control)
        XCTAssertTrue(controller.scrollView.alwaysBounceVertical)
        control.beginRefreshing()
        control.sendActions(for: .valueChanged)
        await fulfillment(of: [finished], timeout: 1)
        await Task.yield()
        XCTAssertFalse(control.isRefreshing)
    }

    func testSignedOutPreviewHasNoRefreshControl() {
        let controller = AppPageViewController()
        controller.loadViewIfNeeded()
        XCTAssertNil(controller.installPullToRefresh(enabled: false) {})
        XCTAssertNil(controller.scrollView.refreshControl)
    }

    func testSignedOutListScreensKeepFigmaPreviewWithoutRefresh() {
        let screens: [AppPageViewController] = [
            CommunityViewController(), HistoryViewController(),
            NotificationsViewController(), MyActivityViewController()
        ]
        for screen in screens {
            screen.loadViewIfNeeded()
            XCTAssertNil(screen.scrollView.refreshControl, "\(type(of: screen))")
        }
    }
}
