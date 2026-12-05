import UIKit

@MainActor
enum HomePreviewStateViews {
    static func notificationButton(showsBadge: Bool = true, action: @escaping () -> Void) -> UIButton {
        let button = UIButton(type: .system)
        let assetName = showsBadge ? "home-notification-icon" : "home-notification-icon-plain"
        let imageView = UIImageView(image: UIImage(named: assetName)?.withRenderingMode(.alwaysOriginal))
        imageView.contentMode = .scaleAspectFit
        imageView.translatesAutoresizingMaskIntoConstraints = false
        button.addSubview(imageView)
        NSLayoutConstraint.activate([
            imageView.topAnchor.constraint(equalTo: button.topAnchor, constant: -12),
            imageView.leadingAnchor.constraint(equalTo: button.leadingAnchor, constant: -16),
            imageView.trailingAnchor.constraint(equalTo: button.trailingAnchor, constant: 16),
            imageView.bottomAnchor.constraint(equalTo: button.bottomAnchor, constant: 20)
        ])
        button.addAction(UIAction { _ in action() }, for: .touchUpInside)
        button.widthAnchor.constraint(equalToConstant: 44).isActive = true
        button.heightAnchor.constraint(equalToConstant: 44).isActive = true
        return button
    }

    /// 홈 알림 아이콘의 안 읽은 표시(빨간 점)를 켜고 끈다. Figma의 두 아이콘 상태를 그대로 쓴다.
    static func setNotificationBadge(_ button: UIButton, visible: Bool) {
        let assetName = visible ? "home-notification-icon" : "home-notification-icon-plain"
        let imageView = button.subviews.compactMap { $0 as? UIImageView }.first { $0.superview === button }
        imageView?.image = UIImage(named: assetName)?.withRenderingMode(.alwaysOriginal)
        button.accessibilityValue = visible ? "읽지 않은 알림 있음" : nil
    }

    static func skeletonCard(height: CGFloat) -> UIView {
        let stack = AppSkeleton.markLoading(skeletonStack(), label: "불러오는 중")
        stack.heightAnchor.constraint(equalToConstant: height).isActive = true
        return stack
    }

    static func popularSkeleton() -> UIView {
        AppSkeleton.markLoading(skeletonStack(), label: "커뮤니티 인기글을 불러오는 중",
            identifier: "home-popular-skeleton")
    }

    static func tipsCard(borderColor: UIColor) -> UIView {
        let title = label("질문 잘하는 방법", size: 14, weight: .medium, color: AppStyle.muted, lineHeight: 20)
        let header = title
        header.heightAnchor.constraint(equalToConstant: 20).isActive = true

        let card = UIStackView(arrangedSubviews: [skeletonRow(), skeletonRow()])
        AppSkeleton.markLoading(card, label: "질문 잘하는 방법을 불러오는 중")
        card.axis = .vertical
        card.backgroundColor = .white
        card.layer.cornerRadius = 24
        card.layer.borderWidth = 1
        card.layer.borderColor = borderColor.cgColor
        card.layer.shadowColor = UIColor(red: 26 / 255, green: 64 / 255, blue: 128 / 255, alpha: 0.05).cgColor
        card.layer.shadowOpacity = 1
        card.layer.shadowRadius = 8
        card.layer.shadowOffset = CGSize(width: 0, height: 4)
        card.isLayoutMarginsRelativeArrangement = true
        card.directionalLayoutMargins = NSDirectionalEdgeInsets(top: 4, leading: 16, bottom: 4, trailing: 16)

        let section = UIStackView(arrangedSubviews: [header, card])
        section.axis = .vertical
        section.spacing = 16
        return section
    }

    static func popularError(tertiary: UIColor, retry: @escaping () -> Void) -> UIView {
        let icon = UIImageView(image: UIImage(named: "home-alert-icon"))
        icon.contentMode = .scaleAspectFit
        NSLayoutConstraint.activate([
            icon.widthAnchor.constraint(equalToConstant: 20),
            icon.heightAnchor.constraint(equalToConstant: 20)
        ])
        let title = label(
            "인기글을 불러오지 못했어요",
            size: 15,
            weight: .medium,
            color: UIColor(red: 239 / 255, green: 68 / 255, blue: 88 / 255, alpha: 1),
            lineHeight: 24,
            kern: -0.1
        )
        let headline = UIStackView(arrangedSubviews: [icon, title])
        headline.axis = .horizontal
        headline.alignment = .center
        headline.spacing = 8

        let message = label(
            "잠시 후 다시 시도해 주세요. 채팅은 그대로 이용할 수 있어요.",
            size: 14,
            weight: .medium,
            color: AppStyle.muted,
            lineHeight: 20
        )
        let retryButton = UIButton(type: .system)
        let attributes: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 14, weight: .medium),
            .foregroundColor: tertiary,
            .underlineStyle: NSUnderlineStyle.single.rawValue
        ]
        retryButton.setAttributedTitle(NSAttributedString(string: "다시 시도", attributes: attributes), for: .normal)
        retryButton.contentHorizontalAlignment = .leading
        retryButton.addAction(UIAction { _ in retry() }, for: .touchUpInside)

        let card = UIStackView(arrangedSubviews: [headline, message, retryButton])
        card.axis = .vertical
        card.alignment = .leading
        card.spacing = 4
        card.isLayoutMarginsRelativeArrangement = true
        card.directionalLayoutMargins = NSDirectionalEdgeInsets(top: 4, leading: 0, bottom: 4, trailing: 0)
        return card
    }

    private static func skeletonStack() -> UIStackView {
        AppSkeleton.card()
    }

    private static func skeletonRow() -> UIView {
        let row = AppSkeleton.listRow()
        row.isLayoutMarginsRelativeArrangement = true
        row.directionalLayoutMargins = NSDirectionalEdgeInsets(top: 12, leading: 0, bottom: 12, trailing: 0)
        return row
    }

    static func label(
        _ text: String,
        size: CGFloat,
        weight: UIFont.Weight = .regular,
        color: UIColor,
        lineHeight: CGFloat,
        kern: CGFloat = 0
    ) -> UILabel {
        let label = UILabel()
        label.numberOfLines = 0
        let paragraph = NSMutableParagraphStyle()
        paragraph.minimumLineHeight = lineHeight
        paragraph.maximumLineHeight = lineHeight
        label.attributedText = NSAttributedString(string: text, attributes: [
            .font: UIFont.systemFont(ofSize: size, weight: weight),
            .foregroundColor: color,
            .paragraphStyle: paragraph,
            .kern: kern
        ])
        return label
    }
}
