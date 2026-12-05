import UIKit

extension CommunityPost {
    func withCommentCount(_ count: Int) -> CommunityPost {
        var updated = CommunityPost(grade: grade, title: title, body: body, time: time,
            comments: count, likes: likes, category: category, detailBody: detailBody, authorCohort: authorCohort)
        updated.id = id
        updated.boardID = boardID
        updated.isMine = isMine
        updated.likedByMe = likedByMe
        return updated
    }
}

@MainActor
extension CommunityPostDetailViewController {
    func loadPostDetail() {
        guard let id = post.id, CommunityPostStore.shared.isServerBacked else { return }
        hasLoadedPostDetail = false
        updateDetailInteractionState()
        showBodySkeleton()
        Task { [weak self] in
            do {
                let dto = try await CommunityAPI.post(id: id)
                guard let self else { return }
                let boards = CommunityPostStore.shared.boards
                let names = Dictionary(boards.map { ($0.id, CommunityPostStore.boardName($0)) }) { first, _ in first }
                self.applyServerPost(CommunityPostStore.post(from: dto, boardNames: names))
            } catch {
                self?.hideBodySkeleton()
                self?.showDetailRetry(message: "게시글을 불러오지 못했어요") { [weak self] in
                    self?.loadPostDetail()
                }
            }
        }
    }

    func applyServerPost(_ updated: CommunityPost) {
        post = updated
        titleLabel?.text = updated.title
        bodyLabel?.text = updated.detailBody ?? updated.body
        gradeBadgeLabel?.text = updated.grade
        boardSubtitleLabel?.text = "\(updated.grade) 게시판"
        likes = updated.likes
        liked = updated.likedByMe
        visibleCommentCount = updated.comments
        applyLikeAppearance()
        updateCommentCount()
        hideBodySkeleton()
        hasLoadedPostDetail = true
        updateDetailInteractionState()
    }

    func loadServerComments(postID: Int64) {
        hasLoadedPostComments = false
        updateDetailInteractionState()
        showCommentsSkeleton()
        Task { [weak self] in
            do {
                let comments = try await CommunityAPI.allComments(postID: postID)
                guard let self else { return }
                self.clearCommentsSkeleton()
                self.commentStack.arrangedSubviews.forEach {
                    self.commentStack.removeArrangedSubview($0)
                    $0.removeFromSuperview()
                }
                for comment in comments {
                    self.addComment(author: comment.isMine ? "익명 (나)" : "익명",
                        time: CommunityAPI.relativeTime(comment.createdAt), text: comment.content,
                        commentID: comment.id)
                }
                self.hasLoadedPostComments = true
                self.updateDetailInteractionState()
            } catch {
                self?.clearCommentsSkeleton()
                self?.showDetailRetry(message: "댓글을 불러오지 못했어요") { [weak self] in
                    self?.loadServerComments(postID: postID)
                }
            }
        }
    }

    var canMutatePost: Bool { hasLoadedPostDetail && hasLoadedPostComments }

    func updateDetailInteractionState() {
        likeButton.isEnabled = canMutatePost
        commentField.isEnabled = canMutatePost
        commentCountButton.isEnabled = canMutatePost
        composerBar.isUserInteractionEnabled = canMutatePost
        commentStack.isUserInteractionEnabled = canMutatePost
        postMoreButton?.isEnabled = canMutatePost
    }

    private func showDetailRetry(message: String, retry: @escaping () -> Void) {
        let button = AppStyle.button("\(message). 다시 시도", primary: false) { retry() }
        button.addAction(UIAction { [weak button] _ in button?.removeFromSuperview() }, for: .touchUpInside)
        contentStack.addArrangedSubview(button)
    }
}
