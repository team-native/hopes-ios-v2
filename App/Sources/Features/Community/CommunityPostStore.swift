import Foundation

struct CommunityComment {
    var id: Int64?
    var postID: Int64?
    let board: String
    let postTitle: String
    let text: String
    let time: String
}

@MainActor
final class CommunityPostStore {
    static let shared = CommunityPostStore()

    var posts = [
        CommunityPost(grade: "10기", title: "기숙사 와이파이 다들 잘 돼?", body: "3층 끝방인데 저녁만 되면 너무 느려져서… 다른 층은 어떤지 궁금해.",
            time: "10분 전", comments: 5, likes: 12, category: "질문",
                detailBody: "3층 끝방인데 저녁만 되면 와이파이가 너무 느려져서 과제 제출이 힘들어. 다른 층은 어떤지, 해결 방법 아는 사람 있으면 알려줘!"),
        CommunityPost(grade: "전체", title: "전공 동아리 면접 후기 공유", body: "어제 보고 왔는데 생각보다 분위기 편했어. 질문은 주로 지원 동기 위주였음.",
            time: "1시간 전", comments: 9, likes: 34, category: "정보", authorCohort: "10기"),
        CommunityPost(grade: "9기", title: "취업 준비 언제부터 시작했어?", body: "2학년 여름방학부터 포트폴리오 만들기 시작했는데 늦은 건지 모르겠어.",
            time: "3시간 전", comments: 14, likes: 21, category: "질문")
    ]

    var myPosts = [
        CommunityPost(grade: "10기", title: "기숙사 와이파이 다들 잘 돼?", body: "3층 끝방인데 저녁만 되면 너무 느려져서… 다른 층은 어떤지 궁금해.",
            time: "10분 전", comments: 5, likes: 12, category: "질문"),
        CommunityPost(grade: "10기", title: "기숙사 세탁실 이용 시간 아는 사람?", body: "주말에도 밤 10시까지 쓸 수 있는지 궁금해.", time: "어제",
            comments: 2, likes: 4, category: "질문")
    ]

    var myComments = [
        CommunityComment(board: "10기", postTitle: "기숙사 와이파이 다들 잘 돼?", text: "오 고마워, 내일 말씀드려 볼게.", time: "방금"),
        CommunityComment(board: "전체", postTitle: "전공 동아리 면접 후기 공유", text: "혹시 포트폴리오도 봤어?", time: "2시간 전"),
        CommunityComment(board: "9기", postTitle: "취업 준비 언제부터 시작했어?", text: "저는 2학년 겨울부터 했어요!", time: "어제"),
        CommunityComment(board: "전체", postTitle: "시험 기간 공부 장소 추천해줘", text: "도서관 스터디룸이 조용하고 좋아요.", time: "3일 전"),
        CommunityComment(board: "10기", postTitle: "전공 프로젝트 준비 팁", text: "작게라도 먼저 만들어보는 걸 추천해요.", time: "지난주")
    ]
    private var shouldShowPublishedToast = false
    private var publishedBoard: String?
    var reportedPostKeys = Set<String>()
    var reportedCommentIDs = Set<Int64>()
    var boards: [BoardDTO] = []
    private(set) var hasLoadedFromServer = false

    private init() {
        if AccessTokenStore.shared.hasToken { clearSessionData() }
    }

    func resetForNewSession() {
        clearSessionData()
        shouldShowPublishedToast = false
    }

    func markLoadedFromServer() {
        hasLoadedFromServer = true
    }

    private func clearSessionData() {
        posts = []
        myPosts = []
        myComments = []
        boards = []
        reportedPostKeys = []
        reportedCommentIDs = []
        hasLoadedFromServer = false
    }

    func markPostPublished(board: String) {
        shouldShowPublishedToast = true
        publishedBoard = board
    }

    func consumePublishedBoard() -> String? {
        defer {
            shouldShowPublishedToast = false
            publishedBoard = nil
        }
        return shouldShowPublishedToast ? (publishedBoard ?? "전체") : nil
    }

    func hasReported(_ post: CommunityPost) -> Bool {
        reportedPostKeys.contains(reportKey(for: post))
    }

    func markReported(_ post: CommunityPost, reasonCode: String = "OTHER") {
        let key = reportKey(for: post)
        reportedPostKeys.insert(key)
        guard let id = post.id ?? postID(forTitle: post.title) else { return }
        syncWithServer(onFailure: { [weak self] in
            self?.reportedPostKeys.remove(key)
            Self.presentSyncFailure("신고를 접수하지 못했어요. 잠시 후 다시 시도해 주세요.")
        }, { try await CommunityAPI.report(postID: id, reasonCode: reasonCode) })
    }

    func markCommentReported(id: Int64, reasonCode: String) {
        reportedCommentIDs.insert(id)
        syncWithServer(onFailure: { [weak self] in
            self?.reportedCommentIDs.remove(id)
            Self.presentSyncFailure("신고를 접수하지 못했어요. 잠시 후 다시 시도해 주세요.")
        }, { try await CommunityAPI.reportComment(id: id, reasonCode: reasonCode) })
    }

    private func reportKey(for post: CommunityPost) -> String {
        "\(post.grade)\u{0}\(post.title)\u{0}\(post.body)"
    }

    func add(title: String, body: String, category: String, grade: String) {
        let newPost = CommunityPost(
            grade: grade,
            title: title,
            body: body,
            time: "방금 전",
            comments: 0,
            likes: 0,
            category: category,
            authorCohort: UserProfileStore.shared.generation
        )
        posts.insert(newPost, at: 0)
        myPosts.insert(newPost, at: 0)
    }

    func addComment(postTitle: String, text: String, onFailure: (@MainActor () -> Void)? = nil) {
        if let id = postID(forTitle: postTitle) {
            syncWithServer(failureMessage: "댓글을 등록하지 못했어요. 다시 시도해 주세요.", onFailure: onFailure) {
                try await CommunityAPI.addComment(postID: id, content: text)
            }
        }
        let board = posts.first(where: { $0.title == postTitle })?.grade ?? "전체"
        myComments.insert(CommunityComment(board: board, postTitle: postTitle, text: text, time: "방금"), at: 0)
    }

    func update(_ original: CommunityPost, title: String, body: String, grade: String) -> CommunityPost {
        var updated = CommunityPost(
            grade: grade,
            title: title,
            body: body,
            time: original.time,
            comments: original.comments,
            likes: original.likes,
            category: original.category,
            detailBody: body == original.body ? original.detailBody : nil,
            authorCohort: original.authorCohort
        )
        updated.id = original.id
        updated.boardID = original.boardID
        updated.isMine = original.isMine
        updated.likedByMe = original.likedByMe
        if let id = original.id {
            syncWithServer(failureMessage: "게시글을 수정하지 못했어요. 잠시 후 다시 시도해 주세요.") {
                try await CommunityAPI.updatePost(id: id, title: title, content: body)
            }
        }
        posts = posts.map { $0.title == original.title && $0.body == original.body ? updated : $0 }
        myPosts = myPosts.map { $0.title == original.title && $0.body == original.body ? updated : $0 }
        return updated
    }

    func updateComment(postTitle: String, oldText: String, newText: String) {
        if let id = commentID(postTitle: postTitle, text: oldText) {
            syncWithServer(failureMessage: "댓글을 수정하지 못했어요. 잠시 후 다시 시도해 주세요.") {
                try await CommunityAPI.updateComment(id: id, content: newText)
            }
        }
        guard let index = myComments.firstIndex(where: { $0.postTitle == postTitle && $0.text == oldText }) else {
            let board = posts.first(where: { $0.title == postTitle })?.grade ?? "전체"
            myComments.insert(CommunityComment(board: board, postTitle: postTitle, text: newText, time: "방금"), at: 0)
            return
        }
        let comment = myComments[index]
        myComments[index] = CommunityComment(id: comment.id, postID: comment.postID, board: comment.board,
            postTitle: comment.postTitle, text: newText, time: comment.time)
    }

    @discardableResult
    func deleteComment(postTitle: String, text: String) -> Bool {
        if let id = commentID(postTitle: postTitle, text: text) {
            syncWithServer(failureMessage: "댓글을 삭제하지 못했어요. 잠시 후 다시 시도해 주세요.") {
                try await CommunityAPI.deleteComment(id: id)
            }
        }
        guard let index = myComments.firstIndex(where: {
            $0.postTitle == postTitle && $0.text == text
        }) else { return false }
        myComments.remove(at: index)
        posts = posts.map { post in
            guard post.title == postTitle else { return post }
            return post.withCommentCount(max(0, post.comments - 1))
        }
        myPosts = myPosts.map { post in
            guard post.title == postTitle else { return post }
            return post.withCommentCount(max(0, post.comments - 1))
        }
        return true
    }

    func delete(_ post: CommunityPost) {
        if let id = post.id {
            syncWithServer(failureMessage: "게시글을 삭제하지 못했어요. 잠시 후 다시 시도해 주세요.") {
                try await CommunityAPI.deletePost(id: id)
            }
        }
        posts.removeAll { $0.title == post.title && $0.body == post.body }
        myPosts.removeAll { $0.title == post.title && $0.body == post.body }
        myComments.removeAll { $0.postTitle == post.title }
    }
}
