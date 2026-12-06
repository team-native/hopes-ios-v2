import XCTest
@testable import Hopes

@MainActor
final class HistoryLoadFailureTests: XCTestCase {
    private func makeController() -> HistoryViewController {
        let controller = HistoryViewController()
        controller.conversations = []
        controller.hasLoadedConversations = true
        controller.loadViewIfNeeded()
        return controller
    }

    private func summary(_ id: Int64, _ title: String) -> ChatSummaryDTO {
        let json = #"{"id":\#(id),"title":"\#(title)","updatedAt":"2026-12-01T08:00:00Z"}"#
        // swiftlint:disable:next force_try
        return try! JSONDecoder().decode(ChatSummaryDTO.self, from: Data(json.utf8))
    }

    func testFirstLoadFailureShowsRetryInsteadOfEmptyHistory() {
        let controller = makeController()
        controller.hasLoadedConversations = false
        controller.applyLoadedConversations(nil)
        controller.buildContent()

        XCTAssertTrue(controller.conversationsLoadFailed)
        XCTAssertNotNil(find("history-load-error-retry", in: controller.view))
        XCTAssertNil(findLabel("아직 대화가 없어요", in: controller.view))
    }

    func testSuccessfulLoadClearsFailure() {
        let controller = makeController()
        controller.applyLoadedConversations(nil)
        controller.applyLoadedConversations([summary(1, "기숙사 질문")])

        XCTAssertFalse(controller.conversationsLoadFailed)
        XCTAssertEqual(controller.conversations.map(\.title), ["기숙사 질문"])
        XCTAssertNil(find("history-load-error-retry", in: controller.view))
    }

    func testRefreshFailureKeepsVisibleConversations() {
        let controller = makeController()
        controller.applyLoadedConversations([summary(1, "기숙사 질문")])
        controller.applyLoadedConversations(nil)

        XCTAssertFalse(controller.conversationsLoadFailed)
        XCTAssertEqual(controller.conversations.count, 1)
    }

    func testEmptyServerListStillShowsEmptyState() {
        let controller = makeController()
        controller.applyLoadedConversations([])
        XCTAssertFalse(controller.conversationsLoadFailed)
        XCTAssertNotNil(findLabel("아직 대화가 없어요", in: controller.view))
    }

    private func find(_ identifier: String, in view: UIView) -> UIView? {
        if view.accessibilityIdentifier == identifier { return view }
        return view.subviews.lazy.compactMap { self.find(identifier, in: $0) }.first
    }

    private func findLabel(_ text: String, in view: UIView) -> UILabel? {
        if let label = view as? UILabel, label.text == text { return label }
        return view.subviews.lazy.compactMap { self.findLabel(text, in: $0) }.first
    }
}
