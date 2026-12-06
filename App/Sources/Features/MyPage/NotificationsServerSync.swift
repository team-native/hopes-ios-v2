import UIKit

/// 알림 화면을 서버 알림 API와 연결한다(목록, 읽음, 모두 읽음).
@MainActor
extension NotificationsViewController {
    func loadServerNotifications() {
        clearNotificationsBody()
        let skeleton = addLoadingSkeleton()
        Task { [weak self] in
            do {
                let notifications = try await NotificationAPI.allNotifications()
                guard let self else { return }
                self.items = notifications.map(Self.item(from:))
                AppSkeleton.reveal(in: self.contentStack) {
                    skeleton.removeFromSuperview()
                    self.buildNotificationsBody()
                }
            } catch {
                guard let self else { return }
                skeleton.removeFromSuperview()
                self.addLoadFailure()
            }
        }
    }

    /// 당겨서 새로고침: 목록을 다시 받아 바꾼다. 실패하면 지금 목록을 그대로 둔다.
    func reloadServerNotifications() async {
        guard let notifications = try? await NotificationAPI.allNotifications() else { return }
        items = notifications.map(Self.item(from:))
        clearNotificationsBody()
        buildNotificationsBody()
    }

    static func item(from notification: NotificationDTO) -> NotificationItem {
        NotificationItem(
            title: notification.title,
            detail: notification.body,
            category: NotificationAPI.categoryName(forType: notification.type),
            question: nil,
            isRead: notification.read,
            id: notification.id,
            chatID: notification.chatId,
            announcementID: notification.announcementId
        )
    }

    func markServerRead(_ item: NotificationItem) {
        guard isServerBacked, !item.isRead, let id = item.id else { return }
        Task { try? await NotificationAPI.markRead(id: id) }
    }

    /// 모두 읽음은 화면에 먼저 반영하고, 서버 저장이 실패하면 목록을 다시 불러와 실제 상태로 맞춘다.
    func markAllServerRead() {
        guard isServerBacked else { return }
        Task { [weak self] in
            do {
                try await NotificationAPI.markAllRead()
            } catch {
                self?.loadServerNotifications()
            }
        }
    }

    private func clearNotificationsBody() {
        contentStack.arrangedSubviews.dropFirst().forEach { view in
            contentStack.removeArrangedSubview(view)
            view.removeFromSuperview()
        }
    }

    private func addLoadFailure() {
        let message = AppStyle.label("알림을 불러오지 못했어요", size: 14, color: AppStyle.muted)
        message.textAlignment = .center
        let retry = UIButton(type: .system)
        var configuration = UIButton.Configuration.plain()
        configuration.title = "다시 시도"
        configuration.baseForegroundColor = AppStyle.blue
        configuration.contentInsets = NSDirectionalEdgeInsets(top: 10, leading: 20, bottom: 10, trailing: 20)
        retry.configuration = configuration
        retry.backgroundColor = .white
        retry.layer.cornerRadius = 12
        retry.layer.borderWidth = 1
        retry.layer.borderColor = AppStyle.line.cgColor
        retry.accessibilityIdentifier = "notifications-retry"
        retry.addAction(UIAction { [weak self] _ in self?.loadServerNotifications() }, for: .touchUpInside)

        let failure = UIStackView(arrangedSubviews: [message, retry])
        failure.axis = .vertical
        failure.alignment = .center
        failure.spacing = 12
        failure.isLayoutMarginsRelativeArrangement = true
        failure.directionalLayoutMargins = NSDirectionalEdgeInsets(top: 40, leading: 0, bottom: 0, trailing: 0)
        failure.accessibilityIdentifier = "notifications-load-failure"
        contentStack.addArrangedSubview(failure)
    }
}
