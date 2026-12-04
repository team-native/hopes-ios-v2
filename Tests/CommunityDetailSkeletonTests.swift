import XCTest
@testable import Hopes

@MainActor
final class CommunityDetailSkeletonTests: CommunityStoreTestCase {
    private func makeController() -> CommunityPostDetailViewController {
        let post = CommunityPost(grade: "10기", title: "스켈레톤 테스트", body: "본문", time: "방금", comments: 0,
            likes: 0, category: "질문")
        CommunityPostStore.shared.posts.append(post)
        let controller = CommunityPostDetailViewController(post: post)
        controller.loadViewIfNeeded()
        return controller
    }

    func testBodySkeletonReplacesBodyWhileLoading() throws {
        let controller = makeController()
        controller.showBodySkeleton()
        let skeleton = try XCTUnwrap(controller.bodySkeleton)
        XCTAssertEqual(skeleton.accessibilityLabel, "게시글을 불러오는 중")
        XCTAssertEqual(controller.bodyLabel?.isHidden, true)

        controller.hideBodySkeleton()
        XCTAssertNil(controller.bodySkeleton)
        XCTAssertEqual(controller.bodyLabel?.isHidden, false)
    }

    func testCommentSkeletonIsClearedBeforeRealComments() {
        let controller = makeController()
        controller.commentStack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        controller.showCommentsSkeleton()
        XCTAssertEqual(controller.commentStack.arrangedSubviews.count, 2)
        XCTAssertEqual(controller.commentStack.accessibilityLabel, "댓글을 불러오는 중")

        controller.clearCommentsSkeleton()
        XCTAssertTrue(controller.commentStack.arrangedSubviews.isEmpty)
        XCTAssertFalse(controller.commentStack.isAccessibilityElement)
    }
}
