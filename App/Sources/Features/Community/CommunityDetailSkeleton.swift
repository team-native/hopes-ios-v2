import UIKit

@MainActor
extension CommunityPostDetailViewController {
    /// 본문 응답 전, 본문 자리에 세 줄짜리 스켈레톤을 보여 준다.
    func showBodySkeleton() {
        guard bodySkeleton == nil, let bodyLabel, let stack = bodyLabel.superview as? UIStackView,
              let index = stack.arrangedSubviews.firstIndex(of: bodyLabel) else { return }
        let lines = UIStackView(arrangedSubviews: [
            AppSkeleton.block(width: 300, height: 14, radius: 7),
            AppSkeleton.block(width: 280, height: 14, radius: 7),
            AppSkeleton.block(width: 180, height: 14, radius: 7)
        ])
        lines.axis = .vertical
        lines.alignment = .leading
        lines.spacing = 10
        lines.isLayoutMarginsRelativeArrangement = true
        lines.directionalLayoutMargins = NSDirectionalEdgeInsets(top: 5, leading: 0, bottom: 5, trailing: 0)
        AppSkeleton.markLoading(lines, label: "게시글을 불러오는 중", identifier: "community-detail-body-skeleton")
        bodyLabel.isHidden = true
        stack.insertArrangedSubview(lines, at: index + 1)
        bodySkeleton = lines
    }

    func hideBodySkeleton() {
        guard let skeleton = bodySkeleton else { return }
        AppSkeleton.reveal(in: skeleton.superview) {
            skeleton.removeFromSuperview()
            self.bodyLabel?.isHidden = false
        }
        bodySkeleton = nil
    }

    /// 댓글 응답 전, 댓글 카드 안에 댓글 행 모양의 스켈레톤을 보여 준다.
    func showCommentsSkeleton() {
        guard commentStack.arrangedSubviews.isEmpty else { return }
        for (index, width) in [240, 200].enumerated() {
            let row = UIStackView()
            if index > 0 {
                let divider = UIView()
                divider.backgroundColor = AppStyle.line
                divider.heightAnchor.constraint(equalToConstant: 1).isActive = true
                row.addArrangedSubview(divider)
            }
            let header = UIStackView(arrangedSubviews: [
                AppSkeleton.block(width: 40, height: 14, radius: 7),
                AppSkeleton.block(width: 36, height: 10, radius: 5),
                UIView()
            ])
            header.alignment = .center
            header.spacing = 8
            header.heightAnchor.constraint(equalToConstant: 20).isActive = true
            let text = UIStackView(arrangedSubviews: [AppSkeleton.block(width: CGFloat(width), height: 14, radius: 7),
                UIView()])
            text.alignment = .center
            text.heightAnchor.constraint(equalToConstant: 20).isActive = true
            [header, text].forEach(row.addArrangedSubview)
            row.axis = .vertical
            row.alignment = .leading
            row.spacing = 4
            row.isLayoutMarginsRelativeArrangement = true
            row.directionalLayoutMargins = NSDirectionalEdgeInsets(top: 12, leading: 0, bottom: 12, trailing: 0)
            if index > 0, let divider = row.arrangedSubviews.first {
                divider.widthAnchor.constraint(equalTo: row.widthAnchor).isActive = true
            }
            row.accessibilityIdentifier = "community-detail-comment-skeleton"
            commentStack.addArrangedSubview(row)
        }
        AppSkeleton.markLoading(commentStack, label: "댓글을 불러오는 중")
    }

    func clearCommentsSkeleton() {
        guard commentStack.isAccessibilityElement else { return }
        commentStack.arrangedSubviews.forEach {
            commentStack.removeArrangedSubview($0)
            $0.removeFromSuperview()
        }
        commentStack.isAccessibilityElement = false
        commentStack.accessibilityLabel = nil
        commentStack.accessibilityTraits = []
    }
}
