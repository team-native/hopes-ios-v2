import UIKit

/// 목록을 불러오지 못했을 때의 Figma 실패 화면(경고 아이콘 · 제목 · 안내 · 다시 시도).
/// 커뮤니티 목록과 대화 기록이 같은 모양을 쓴다.
@MainActor
enum AppLoadErrorView {
    static let subtitle = "네트워크 상태를 확인한 뒤 다시 시도해 주세요."

    static func make(title: String, retryIdentifier: String, retry: @escaping () -> Void) -> UIView {
        let content = UIStackView(arrangedSubviews: [
            makeIllustration(),
            makeLabel(title, size: 18, color: AppStyle.ink, lineHeight: 26, kern: -0.2),
            makeLabel(subtitle, size: 14, color: AppStyle.muted, lineHeight: 20, kern: 0),
            makeRetryButton(identifier: retryIdentifier, retry: retry)
        ])
        content.axis = .vertical
        content.alignment = .center
        content.spacing = 12

        let container = UIView()
        container.accessibilityIdentifier = "app-load-error"
        container.addSubview(content)
        content.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            content.centerXAnchor.constraint(equalTo: container.centerXAnchor),
            content.centerYAnchor.constraint(equalTo: container.centerYAnchor),
            content.leadingAnchor.constraint(greaterThanOrEqualTo: container.leadingAnchor),
            content.trailingAnchor.constraint(lessThanOrEqualTo: container.trailingAnchor)
        ])
        return container
    }

    private static func makeIllustration() -> UIView {
        let illustration = UIView()
        illustration.backgroundColor = .white
        illustration.layer.cornerRadius = 44
        illustration.layer.borderWidth = 1
        illustration.layer.borderColor = AppStyle.line.cgColor
        illustration.layer.shadowColor = UIColor(red: 0.10, green: 0.25, blue: 0.50, alpha: 1).cgColor
        illustration.layer.shadowOpacity = 0.09
        illustration.layer.shadowOffset = CGSize(width: 0, height: 8)
        illustration.layer.shadowRadius = 28
        illustration.widthAnchor.constraint(equalToConstant: 88).isActive = true
        illustration.heightAnchor.constraint(equalToConstant: 88).isActive = true

        let icon = UIImageView(image: UIImage(named: "CommunityLoadAlert")?.withRenderingMode(.alwaysOriginal))
        icon.contentMode = .scaleAspectFit
        icon.translatesAutoresizingMaskIntoConstraints = false
        illustration.addSubview(icon)
        NSLayoutConstraint.activate([
            icon.centerXAnchor.constraint(equalTo: illustration.centerXAnchor),
            icon.centerYAnchor.constraint(equalTo: illustration.centerYAnchor),
            icon.widthAnchor.constraint(equalToConstant: 36),
            icon.heightAnchor.constraint(equalToConstant: 36)
        ])
        return illustration
    }

    private static func makeLabel(
        _ text: String, size: CGFloat, color: UIColor, lineHeight: CGFloat, kern: CGFloat
    ) -> UILabel {
        let label = AppStyle.label(text, size: size, weight: .medium, color: color)
        label.textAlignment = .center
        let style = NSMutableParagraphStyle()
        style.minimumLineHeight = lineHeight
        style.maximumLineHeight = lineHeight
        style.alignment = .center
        label.attributedText = NSAttributedString(string: text, attributes: [
            .font: UIFont.systemFont(ofSize: size, weight: .medium),
            .foregroundColor: color,
            .kern: kern,
            .paragraphStyle: style
        ])
        return label
    }

    private static func makeRetryButton(identifier: String, retry: @escaping () -> Void) -> UIButton {
        let button = UIButton(type: .system)
        var configuration = UIButton.Configuration.filled()
        configuration.title = "다시 시도"
        configuration.baseBackgroundColor = AppStyle.blue
        configuration.baseForegroundColor = .white
        configuration.contentInsets = NSDirectionalEdgeInsets(top: 8, leading: 14, bottom: 8, trailing: 14)
        configuration.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { incoming in
            var outgoing = incoming
            outgoing.font = .systemFont(ofSize: 14, weight: .medium)
            return outgoing
        }
        button.configuration = configuration
        button.layer.cornerRadius = 10
        button.clipsToBounds = true
        button.heightAnchor.constraint(equalToConstant: 36).isActive = true
        button.accessibilityIdentifier = identifier
        button.addAction(UIAction { _ in retry() }, for: .touchUpInside)
        return button
    }
}
