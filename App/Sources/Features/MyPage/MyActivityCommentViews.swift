import UIKit

@MainActor
extension MyActivityViewController {
    func addCommentCard(_ comment: CommunityComment) {
        let card = UIControl()
        card.backgroundColor = .white
        card.layer.cornerRadius = 24
        card.layer.borderWidth = 1
        card.layer.borderColor = subtleLine.cgColor
        card.layer.shadowColor = UIColor(red: 0.10, green: 0.25, blue: 0.50, alpha: 1).cgColor
        card.layer.shadowOpacity = 0.05
        card.layer.shadowOffset = CGSize(width: 0, height: 4)
        card.layer.shadowRadius = 16

        let boardBadge = makeBadge(comment.board)
        boardBadge.setContentHuggingPriority(.required, for: .horizontal)
        let postTitle = makeCommentPostTitle(comment.postTitle)
        let header = UIStackView(arrangedSubviews: [boardBadge, postTitle])
        header.axis = .horizontal
        header.alignment = .center
        header.spacing = 8

        let body = makeCommentBody(comment.text)
        let time = makeCommentTime(comment.time)
        let content = UIStackView(arrangedSubviews: [header, body, time])
        content.axis = .vertical
        content.spacing = 6
        content.translatesAutoresizingMaskIntoConstraints = false
        card.addPassthroughSubview(content)

        NSLayoutConstraint.activate([
            content.topAnchor.constraint(equalTo: card.topAnchor, constant: 14),
            content.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 16),
            content.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -16),
            content.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -14)
        ])

        card.addAction(UIAction { [weak self] _ in self?.openOriginalPost(of: comment) }, for: .touchUpInside)
        card.accessibilityLabel = "\(comment.board), \(comment.postTitle), \(comment.text), \(comment.time)"
        itemsStack.addArrangedSubview(card)
    }

    /// 원글은 게시글 ID로 찾는다(같은 제목의 글과 헷갈리지 않게). ID가 없는 비로그인 샘플만 제목으로 찾는다.
    static func originalPost(of comment: CommunityComment, in posts: [CommunityPost]) -> CommunityPost? {
        if let postID = comment.postID { return posts.first { $0.id == postID } }
        return posts.first { $0.title == comment.postTitle }
    }

    /// 불러온 목록에 원글이 없으면 서버에서 받아 연다. 서버에도 없으면(삭제 등) 안내한다.
    func openOriginalPost(of comment: CommunityComment) {
        let store = CommunityPostStore.shared
        if let post = Self.originalPost(of: comment, in: store.posts + store.myPosts) {
            push(CommunityPostDetailViewController(post: post, isMine: post.isMine))
            return
        }
        guard let postID = comment.postID, store.isServerBacked else {
            showMessage("원 게시글을 찾을 수 없어요")
            return
        }
        Task { [weak self] in
            do {
                let dto = try await CommunityAPI.post(id: postID)
                let names = Dictionary(store.boards.map { ($0.id, CommunityPostStore.boardName($0)) }) { first, _ in
                    first
                }
                let post = CommunityPostStore.post(from: dto, boardNames: names)
                self?.push(CommunityPostDetailViewController(post: post, isMine: post.isMine))
            } catch {
                self?.showMessage("원 게시글을 찾을 수 없어요. 삭제되었을 수 있어요.")
            }
        }
    }

    private func makeCommentPostTitle(_ text: String) -> UILabel {
        let label = AppStyle.label(text, size: 12, color: secondary)
        label.numberOfLines = 1
        label.attributedText = NSAttributedString(string: text, attributes: [
            .font: UIFont.systemFont(ofSize: 12),
            .foregroundColor: secondary,
            .paragraphStyle: lineStyle(height: 16)
        ])
        return label
    }

    private func makeCommentBody(_ text: String) -> UILabel {
        let label = AppStyle.label(text, size: 15, color: ink)
        label.attributedText = NSAttributedString(string: text, attributes: [
            .font: UIFont.systemFont(ofSize: 15),
            .foregroundColor: ink,
            .kern: -0.1,
            .paragraphStyle: lineStyle(height: 24)
        ])
        return label
    }

    private func makeCommentTime(_ text: String) -> UILabel {
        let label = AppStyle.label(text, size: 12, color: tertiary)
        label.attributedText = NSAttributedString(string: text, attributes: [
            .font: UIFont.systemFont(ofSize: 12),
            .foregroundColor: tertiary,
            .paragraphStyle: lineStyle(height: 16)
        ])
        return label
    }

    func lineStyle(height: CGFloat) -> NSMutableParagraphStyle {
        let style = NSMutableParagraphStyle()
        style.minimumLineHeight = height
        style.maximumLineHeight = height
        return style
    }
}
