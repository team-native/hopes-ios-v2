import XCTest
@testable import Hopes

@MainActor
final class CommunitySyncFailureTests: CommunityStoreTestCase {
    private func makeController(comments: Int = 0, likes: Int = 12) -> CommunityPostDetailViewController {
        let post = CommunityPost(grade: "10기", title: "실패 처리 테스트", body: "본문", time: "방금",
            comments: comments, likes: likes, category: "질문")
        let controller = CommunityPostDetailViewController(post: post)
        CommunityPostStore.shared.posts.append(post)
        controller.loadViewIfNeeded()
        return controller
    }

    func testSignedOutSyncDoesNothing() {
        let task = CommunityPostStore.shared.syncWithServer { XCTFail("로그인 전에는 서버에 보내지 않아야 함") }
        XCTAssertNil(task)
    }

    func testFailedCommentSendSwitchesToFigmaFailedState() throws {
        let controller = makeController()
        controller.commentStack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        controller.visibleCommentCount = 0

        controller.postMyComment("내일 가도 될까요?")
        XCTAssertEqual(controller.visibleCommentCount, 1)
        XCTAssertEqual(controller.post.comments, 1)

        controller.markCommentSendFailed(text: "내일 가도 될까요?", card: controller.commentStack.arrangedSubviews.last)
        XCTAssertEqual(controller.visibleCommentCount, 0)
        XCTAssertEqual(controller.post.comments, 0)
        XCTAssertEqual(controller.commentStack.arrangedSubviews.count, 1)
        XCTAssertNotNil(findView("community-comment-retry", in: controller.commentStack))
    }

    func testRetryingFailedCommentSendsItAgain() throws {
        let controller = makeController()
        controller.commentStack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        controller.visibleCommentCount = 0
        let failed = controller.addFailedComment(text: "다시 보낼 댓글")

        controller.retryFailedComment(text: "다시 보낼 댓글", card: failed)
        XCTAssertNil(findView("community-comment-retry", in: controller.commentStack))
        XCTAssertEqual(controller.visibleCommentCount, 1)
    }

    func testLikeFailureRevertsOnlyTheAttemptedState() {
        let controller = makeController(likes: 12)
        controller.toggleLike()
        XCTAssertTrue(controller.liked)
        XCTAssertEqual(controller.likes, 13)

        controller.revertLike(attempted: true)
        XCTAssertFalse(controller.liked)
        XCTAssertEqual(controller.likes, 12)

        controller.revertLike(attempted: true)
        XCTAssertFalse(controller.liked)
        XCTAssertEqual(controller.likes, 12)
    }

    func testSignedOutPreviewKeepsFigmaCommentAuthor() {
        XCTAssertEqual(makeController().myCommentAuthor, "10기 (나)")
    }

    private func findView(_ identifier: String, in view: UIView) -> UIView? {
        if view.accessibilityIdentifier == identifier { return view }
        return view.subviews.lazy.compactMap { self.findView(identifier, in: $0) }.first
    }
}
