import UIKit

@MainActor
final class AnnouncementDetailViewController: AppPageViewController {
    struct Content: Equatable {
        let category: String
        let title: String
        let date: String
        let body: String
    }

    static let sample = Content(
        category: "시스템 공지",
        title: "답변 데이터 업데이트 완료",
        date: "2026.11.12",
        body: "선배 답변 데이터가 업데이트됐어요. 학과·전공별 추천 질문이 더 정확해지고, "
            + "기숙사·입학 관련 답변이 최신 내용으로 바뀌었어요.\n\n"
            + "이용 중 불편한 점은 마이페이지 > 문의하기로 알려 주세요."
    )

    let announcementID: Int64?
    private let headerSubtitle = AppStyle.label("시스템 공지", size: 12, color: AppStyle.muted)

    init(announcementID: Int64? = nil) {
        self.announcementID = announcementID
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    static func content(from announcement: AnnouncementDTO) -> Content {
        Content(
            category: NotificationAPI.announcementCategoryName(announcement.category),
            title: announcement.title,
            date: NotificationAPI.displayDate(announcement.publishedAt),
            body: announcement.body
        )
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = nil
        hidesBottomBarWhenPushed = true
        navigationController?.setNavigationBarHidden(true, animated: false)
        contentStack.spacing = 16
        if let topConstraint = scrollView.constraints.first(where: {
            $0.firstItem === contentStack && $0.firstAttribute == .top
        }) {
            topConstraint.constant = 8
        }
        addHeader()
        if let announcementID, AccessTokenStore.shared.hasToken {
            loadAnnouncement(id: announcementID)
        } else {
            addAnnouncementCard(Self.sample)
        }
    }

    private func loadAnnouncement(id: Int64) {
        contentStack.arrangedSubviews.dropFirst().forEach { $0.removeFromSuperview() }
        let skeleton = AppSkeleton.card(cornerRadius: 24)
        AppSkeleton.markLoading(skeleton, label: "공지를 불러오는 중", identifier: "announcement-skeleton")
        contentStack.addArrangedSubview(skeleton)
        Task { [weak self] in
            do {
                let announcement = try await NotificationAPI.announcement(id: id)
                guard let self else { return }
                AppSkeleton.reveal(in: self.contentStack) {
                    skeleton.removeFromSuperview()
                    self.addAnnouncementCard(Self.content(from: announcement))
                }
            } catch {
                guard let self else { return }
                skeleton.removeFromSuperview()
                self.addLoadFailure(id: id)
            }
        }
    }

    private func addLoadFailure(id: Int64) {
        let message = AppStyle.label("공지를 불러오지 못했어요", size: 14, color: AppStyle.muted)
        let retry = UIButton(type: .system)
        retry.setTitle("다시 시도", for: .normal)
        retry.tintColor = AppStyle.blue
        retry.accessibilityIdentifier = "announcement-retry"
        retry.addAction(UIAction { [weak self] _ in self?.loadAnnouncement(id: id) }, for: .touchUpInside)
        let failure = UIStackView(arrangedSubviews: [message, retry])
        failure.axis = .vertical
        failure.alignment = .center
        failure.spacing = 8
        contentStack.addArrangedSubview(failure)
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        navigationController?.setNavigationBarHidden(false, animated: animated)
    }

    private func addHeader() {
        let backButton = UIButton(type: .system)
        backButton.setImage(UIImage(named: "NotificationsDetailBack")?.withRenderingMode(.alwaysOriginal), for: .normal)
        backButton.widthAnchor.constraint(equalToConstant: 44).isActive = true
        backButton.heightAnchor.constraint(equalToConstant: 44).isActive = true
        backButton.addAction(UIAction { [weak self] _ in
            self?.navigationController?.popViewController(animated: true)
        }, for: .touchUpInside)

        let title = AppStyle.label("공지", size: 18, weight: .medium)
        let labels = UIStackView(arrangedSubviews: [title, headerSubtitle])
        labels.axis = .vertical

        let header = UIStackView(arrangedSubviews: [backButton, labels])
        header.axis = .horizontal
        header.alignment = .center
        header.spacing = 12
        contentStack.addArrangedSubview(header)
    }

    private func addAnnouncementCard(_ announcement: Content) {
        headerSubtitle.text = announcement.category
        let card = AppStyle.card()
        card.layer.cornerRadius = 24

        let badgeLabel = AppStyle.label(announcement.category, size: 12, color: AppStyle.blue)
        let badge = UIView()
        badge.backgroundColor = AppStyle.paleBlue
        badge.layer.cornerRadius = 14
        badge.addSubview(badgeLabel)
        badgeLabel.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            badgeLabel.topAnchor.constraint(equalTo: badge.topAnchor, constant: 4),
            badgeLabel.bottomAnchor.constraint(equalTo: badge.bottomAnchor, constant: -4),
            badgeLabel.leadingAnchor.constraint(equalTo: badge.leadingAnchor, constant: 10),
            badgeLabel.trailingAnchor.constraint(equalTo: badge.trailingAnchor, constant: -10)
        ])
        badge.widthAnchor.constraint(greaterThanOrEqualToConstant: 78).isActive = true

        let title = AppStyle.label(announcement.title, size: 22, weight: .bold)
        title.numberOfLines = 0
        title.attributedText = NSAttributedString(string: announcement.title, attributes: [
            .font: UIFont.systemFont(ofSize: 22, weight: .bold), .foregroundColor: AppStyle.ink, .kern: -0.3,
            .paragraphStyle: Self.lineStyle(30)
        ])
        let date = AppStyle.label(announcement.date, size: 12,
            color: UIColor(red: 152 / 255, green: 163 / 255, blue: 184 / 255, alpha: 1))

        let divider = UIView()
        divider.backgroundColor = AppStyle.line
        divider.heightAnchor.constraint(equalToConstant: 1).isActive = true

        let body = UILabel()
        body.numberOfLines = 0
        body.attributedText = Self.announcementBody(announcement.body)

        let content = UIStackView(arrangedSubviews: [badge, title, date, divider, body])
        content.axis = .vertical
        content.alignment = .leading
        content.spacing = 10
        content.translatesAutoresizingMaskIntoConstraints = false
        card.addSubview(content)
        NSLayoutConstraint.activate([
            content.topAnchor.constraint(equalTo: card.topAnchor, constant: 16),
            content.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 16),
            content.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -16),
            content.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -16),
            divider.widthAnchor.constraint(equalTo: content.widthAnchor)
        ])
        contentStack.addArrangedSubview(card)
    }

    private static func announcementBody(_ text: String) -> NSAttributedString {
        return NSAttributedString(
            string: text,
            attributes: [
                .font: UIFont.systemFont(ofSize: 15),
                .foregroundColor: AppStyle.ink,
                .kern: -0.1,
                .paragraphStyle: Self.lineStyle(24)
            ]
        )
    }

    private static func lineStyle(_ height: CGFloat) -> NSParagraphStyle {
        let style = NSMutableParagraphStyle()
        style.minimumLineHeight = height
        style.maximumLineHeight = height
        return style
    }
}
