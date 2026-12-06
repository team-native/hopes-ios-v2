import UIKit

extension Notification.Name {
    static let communityStoreDidChange = Notification.Name("kr.hs.gsm.hopes.communityStoreDidChange")
}

@MainActor
extension CommunityPostStore {
    var isServerBacked: Bool { AccessTokenStore.shared.hasToken }

    func refresh() async throws {
        guard isServerBacked else { return }
        async let boardList = CommunityAPI.boards()
        async let postItems = CommunityAPI.allPosts()
        async let mineItems = CommunityAPI.allMyPosts()
        async let commentItems = CommunityAPI.allMyComments()
        boards = try await boardList
        let names = Dictionary(boards.map { ($0.id, Self.boardName($0)) }) { first, _ in first }
        posts = try await postItems.map { Self.post(from: $0, boardNames: names) }
        myPosts = try await mineItems.map { Self.post(from: $0, boardNames: names) }
        let boardPairs = (posts + myPosts).compactMap { post in post.id.map { ($0, post.grade) } }
        let postBoards = Dictionary(boardPairs) { first, _ in first }
        myComments = try await commentItems.map { comment in
            CommunityComment(
                id: comment.id,
                postID: comment.postId,
                board: postBoards[comment.postId] ?? "전체",
                postTitle: comment.postTitle ?? "삭제된 게시글",
                text: comment.content,
                time: CommunityAPI.relativeTime(comment.createdAt)
            )
        }
        markLoadedFromServer()
        NotificationCenter.default.post(name: .communityStoreDidChange, object: nil)
    }

    func boardID(for grade: String) -> Int64? {
        boards.first { Self.boardName($0) == grade }?.id
    }

    func postID(forTitle title: String) -> Int64? {
        (posts + myPosts).first { $0.title == title }?.id
    }

    func commentID(postTitle: String, text: String) -> Int64? {
        myComments.first { $0.postTitle == postTitle && $0.text == text }?.id
    }

    /// 화면에 먼저 반영한 변경을 서버에 저장한다. 실패하면 `onFailure`(없으면 `failureMessage` 안내)를 실행하고,
    /// 어느 경우든 서버 목록을 다시 받아 화면을 실제 상태로 맞춘다.
    @discardableResult
    func syncWithServer(
        failureMessage: String? = nil,
        onFailure: (@MainActor () -> Void)? = nil,
        _ operation: @escaping @MainActor () async throws -> Void
    ) -> Task<Void, Never>? {
        guard isServerBacked else { return nil }
        return Task { @MainActor in
            do {
                try await operation()
            } catch {
                if let onFailure {
                    onFailure()
                } else if let failureMessage {
                    Self.presentSyncFailure(failureMessage)
                }
            }
            try? await self.refresh()
        }
    }

    /// 목록 저장소에서 난 저장 실패를 지금 보이는 화면에 알린다. 테스트에서 바꿔 끼울 수 있다.
    static var presentSyncFailure: @MainActor (String) -> Void = { message in
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        var top = scenes.flatMap(\.windows).first(where: \.isKeyWindow)?.rootViewController
        while let presented = top?.presentedViewController { top = presented }
        guard let top, !(top is UIAlertController) else { return }
        let alert = UIAlertController(title: nil, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "확인", style: .default))
        top.present(alert, animated: true)
    }

    static func boardName(_ board: BoardDTO) -> String {
        board.cohort.map { "\($0)기" } ?? "전체"
    }

    static func post(from dto: PostPreviewDTO, boardNames: [Int64: String]) -> CommunityPost {
        let grade = boardNames[dto.boardId] ?? "전체"
        var post = CommunityPost(
            grade: grade,
            title: dto.title,
            body: dto.preview ?? dto.content ?? "",
            time: CommunityAPI.relativeTime(dto.createdAt),
            comments: dto.commentCount,
            likes: dto.likeCount,
            category: "질문",
            detailBody: dto.content,
            authorCohort: grade
        )
        post.id = dto.id
        post.boardID = dto.boardId
        post.isMine = dto.isMine
        post.likedByMe = dto.likedByMe
        return post
    }
}
