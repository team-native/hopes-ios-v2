import XCTest
@testable import Hopes

@MainActor
final class ChatConversationLoadingTests: XCTestCase {
    private func makeController() -> ChatConversationViewController {
        let controller = ChatConversationViewController(question: nil)
        controller.loadViewIfNeeded()
        controller.messagesStack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        return controller
    }

    private func detail() throws -> ChatDetailDTO {
        let json = """
        {"id": 1, "title": "기숙사", "messages": [
          {"id": 2, "role": "ASSISTANT", "content": "기상은 6시 30분이에요.", "createdAt": "2026-12-01T09:00:00"},
          {"id": 1, "role": "USER", "content": "기숙사 하루 일과가 어떻게 돼?", "createdAt": "2026-12-01T08:59:00"}
        ]}
        """
        return try JSONDecoder().decode(ChatDetailDTO.self, from: Data(json.utf8))
    }

    func testSkeletonIsShownAndReadAsLoading() throws {
        let controller = makeController()
        controller.showConversationSkeleton()
        let skeleton = try XCTUnwrap(controller.conversationSkeleton)
        XCTAssertEqual(skeleton.accessibilityLabel, "지난 대화를 불러오는 중")
        XCTAssertFalse(AppSkeleton.blocks(in: skeleton).isEmpty)
    }

    func testLoadedMessagesReplaceSkeletonInOrder() throws {
        let controller = makeController()
        controller.showConversationSkeleton()
        controller.finishConversationLoad(with: try detail(), id: 1)
        XCTAssertNil(controller.conversationSkeleton)
        // 질문 말풍선 → 답변 카드 → (마지막 답변의) 액션 행 순서
        let views = controller.messagesStack.arrangedSubviews
        XCTAssertEqual(views.count, 3)
        XCTAssertTrue(texts(in: views[0]).contains("기숙사 하루 일과가 어떻게 돼?"))
        XCTAssertEqual(controller.lastAnswerText, "기상은 6시 30분이에요.")
        XCTAssertTrue(controller.inputField.isEnabled)
    }

    func testFailureShowsRetryCardAndKeepsComposerDisabled() throws {
        let controller = makeController()
        controller.showConversationSkeleton()
        controller.inputField.isEnabled = false
        controller.finishConversationLoad(with: nil, id: 1)
        XCTAssertNil(controller.conversationSkeleton)
        let card = try XCTUnwrap(controller.conversationLoadFailureCard)
        XCTAssertEqual(card.accessibilityIdentifier, "chat-conversation-load-failure")
        XCTAssertFalse(controller.inputField.isEnabled)
    }

    private func texts(in view: UIView) -> [String] {
        let own = (view as? UILabel).map { [$0.text ?? ""] } ?? []
        return own + view.subviews.flatMap(texts(in:))
    }
}
