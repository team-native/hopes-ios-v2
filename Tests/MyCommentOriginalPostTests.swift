import XCTest
@testable import Hopes

@MainActor
final class MyCommentOriginalPostTests: XCTestCase {
    private func post(_ id: Int64?, title: String, body: String) -> CommunityPost {
        var post = CommunityPost(grade: "10기", title: title, body: body, time: "방금", comments: 1, likes: 0,
            category: "질문")
        post.id = id
        return post
    }

    private func comment(postID: Int64?, title: String) -> CommunityComment {
        CommunityComment(id: 1, postID: postID, board: "10기", postTitle: title, text: "댓글", time: "방금")
    }

    func testFindsOriginalPostByIDWhenTitlesRepeat() {
        let posts = [post(1, title: "기숙사 질문", body: "첫 글"), post(2, title: "기숙사 질문", body: "둘째 글")]
        let found = MyActivityViewController.originalPost(of: comment(postID: 2, title: "기숙사 질문"), in: posts)
        XCTAssertEqual(found?.body, "둘째 글")
    }

    func testDoesNotFallBackToTitleWhenIDIsMissingFromList() {
        let posts = [post(1, title: "기숙사 질문", body: "첫 글")]
        XCTAssertNil(MyActivityViewController.originalPost(of: comment(postID: 9, title: "기숙사 질문"), in: posts))
    }

    func testSampleCommentWithoutIDMatchesByTitle() {
        let posts = [post(nil, title: "샘플 글", body: "본문")]
        let found = MyActivityViewController.originalPost(of: comment(postID: nil, title: "샘플 글"), in: posts)
        XCTAssertEqual(found?.body, "본문")
    }
}
