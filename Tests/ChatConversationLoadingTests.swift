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

@MainActor
final class ChatConversationHistoryRestoreTests: XCTestCase {
    private func decode(_ json: String) throws -> ChatDetailDTO {
        try JSONDecoder().decode(ChatDetailDTO.self, from: Data(json.utf8))
    }

    func testDecodesAttachmentsAndMoreMessagesFlag() throws {
        let chat = try decode("""
        {"id": 1, "title": "t", "hasMoreMessages": true, "messages": [
          {"id": 1, "role": "USER", "content": "이 사진 봐 줘", "createdAt": "2026-12-01T08:00:00Z",
           "attachments": [{"id": 9, "type": "IMAGE", "fileName": "a.png", "mimeType": "image/png",
             "sizeBytes": 10, "status": "READY", "previewUrl": "/api/attachments/9/content",
             "expiresAt": "2026-12-08T00:00:00Z"}]}
        ]}
        """)
        XCTAssertEqual(chat.hasMoreMessages, true)
        XCTAssertEqual(chat.messages[0].attachments.map(\.id), [9])
        XCTAssertTrue(chat.messages[0].attachments[0].isImage)
    }

    func testMissingAttachmentsDecodeAsEmpty() throws {
        let chat = try decode("""
        {"id": 1, "title": "t", "messages": [
          {"id": 1, "role": "USER", "content": "q", "createdAt": "2026-12-01T08:00:00Z"}]}
        """)
        XCTAssertTrue(chat.messages[0].attachments.isEmpty)
        XCTAssertNil(chat.hasMoreMessages)
    }

    func testMergingPagesKeepsChronologicalOrderWithoutDuplicates() throws {
        // 서버는 최신 페이지(0)부터 준다.
        let newest = try decode("""
        {"id": 1, "title": "t", "hasMoreMessages": true, "messages": [
          {"id": 3, "role": "USER", "content": "c", "createdAt": "x"},
          {"id": 4, "role": "ASSISTANT", "content": "d", "createdAt": "x"}]}
        """)
        let older = try decode("""
        {"id": 1, "title": "t", "hasMoreMessages": false, "messages": [
          {"id": 1, "role": "USER", "content": "a", "createdAt": "x"},
          {"id": 2, "role": "ASSISTANT", "content": "b", "createdAt": "x"},
          {"id": 3, "role": "USER", "content": "c", "createdAt": "x"}]}
        """)
        let merged = try XCTUnwrap(ChatDetailDTO.merging(pages: [newest, older]))
        XCTAssertEqual(merged.messages.map(\.id), [1, 2, 3, 4])
        XCTAssertEqual(merged.title, "t")
        XCTAssertNil(ChatDetailDTO.merging(pages: []))
    }

    func testRestoredAttachmentsAppearAboveQuestion() throws {
        let controller = ChatConversationViewController(question: nil)
        controller.loadViewIfNeeded()
        controller.messagesStack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        let chat = try decode("""
        {"id": 1, "title": "t", "messages": [
          {"id": 1, "role": "USER", "content": "자료 요약해 줘", "createdAt": "x",
           "attachments": [
             {"id": 7, "fileName": "규정.pdf", "mimeType": "application/pdf", "previewUrl": null},
             {"id": 8, "fileName": "a.png", "mimeType": "image/png", "previewUrl": null}]},
          {"id": 2, "role": "ASSISTANT", "content": "요약이에요.", "createdAt": "x"}]}
        """)
        controller.finishConversationLoad(with: chat, id: 1)
        let views = controller.messagesStack.arrangedSubviews
        XCTAssertEqual(views.first?.accessibilityIdentifier, "chat-restored-attachments")
        let labels = accessibilityLabels(in: views[0])
        XCTAssertTrue(labels.contains("첨부 파일 규정.pdf"))
        XCTAssertTrue(labels.contains("첨부 이미지 a.png"))
    }

    private func accessibilityLabels(in view: UIView) -> [String] {
        let own = view.isAccessibilityElement ? [view.accessibilityLabel ?? ""] : []
        return own + view.subviews.flatMap(accessibilityLabels(in:))
    }
}
