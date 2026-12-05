import XCTest
@testable import Hopes

@MainActor
final class NotificationsServerTests: XCTestCase {
    private let pageJSON = """
    {"items":[
      {"id":5,"type":"ANSWER","title":"새 답변 도착","body":"기숙사 질문에 답변이 왔어요.","read":false,
       "createdAt":"2026-12-01T08:00:00Z","chatId":3,"announcementId":null},
      {"id":4,"type":"ADMISSION","title":"입학 안내","body":"면접 안내","read":true,
       "createdAt":"2026-11-30T08:00:00Z","chatId":null,"announcementId":9}
    ],"page":0,"size":50,"hasNext":false}
    """

    func testNotificationPageMapsToItems() throws {
        let page = try JSONDecoder().decode(PageDTO<NotificationDTO>.self, from: Data(pageJSON.utf8))
        let items = page.items.map(NotificationsViewController.item(from:))
        XCTAssertEqual(items.map(\.category), ["답변", "입학"])
        XCTAssertEqual(items.map(\.isRead), [false, true])
        XCTAssertEqual(items[0].chatID, 3)
        XCTAssertNil(items[0].announcementID)
        XCTAssertEqual(items[1].announcementID, 9)
        XCTAssertEqual(items[0].id, 5)
        XCTAssertFalse(page.hasNext)
    }

    func testCategoryNames() {
        XCTAssertEqual(NotificationAPI.categoryName(forType: "ANSWER"), "답변")
        XCTAssertEqual(NotificationAPI.categoryName(forType: "PROFILE"), "프로필")
        XCTAssertEqual(NotificationAPI.categoryName(forType: "ADMISSION"), "입학")
        XCTAssertEqual(NotificationAPI.categoryName(forType: "ANNOUNCEMENT"), "공지")
        XCTAssertEqual(NotificationAPI.announcementCategoryName("ADMISSION"), "입학 안내")
        XCTAssertEqual(NotificationAPI.announcementCategoryName("ANNOUNCEMENT"), "시스템 공지")
    }

    func testAnnouncementContentMapping() throws {
        let json = #"{"id":9,"category":"ANNOUNCEMENT","title":"점검 안내","body":"본문","#
            + #""publishedAt":"2026-11-12T03:00:00Z"}"#
        let announcement = try JSONDecoder().decode(AnnouncementDTO.self, from: Data(json.utf8))
        let content = AnnouncementDetailViewController.content(from: announcement)
        XCTAssertEqual(content.category, "시스템 공지")
        XCTAssertEqual(content.title, "점검 안내")
        XCTAssertEqual(content.body, "본문")
        XCTAssertTrue(content.date.hasPrefix("2026.11."))
    }

    func testSignedOutPreviewKeepsSampleNotifications() {
        let controller = NotificationsViewController()
        controller.loadViewIfNeeded()
        XCTAssertFalse(controller.isServerBacked)
        XCTAssertEqual(controller.items.count, 4)
    }
}

@MainActor
final class ChatAnswerLikeTests: XCTestCase {
    private func chat(likedByMe: Bool?) throws -> ChatDetailDTO {
        let liked = likedByMe.map { #","likedByMe":\#($0)"# } ?? ""
        let json = """
        {"id":1,"title":"t","messages":[
          {"id":1,"role":"USER","content":"q","createdAt":"x"},
          {"id":2,"role":"ASSISTANT","content":"a","createdAt":"x"\(liked)}]}
        """
        return try JSONDecoder().decode(ChatDetailDTO.self, from: Data(json.utf8))
    }

    func testLikedByMeDefaultsToFalse() throws {
        XCTAssertFalse(try chat(likedByMe: nil).messages[1].likedByMe)
        XCTAssertTrue(try chat(likedByMe: true).messages[1].likedByMe)
    }

    func testLoadedConversationRestoresLikeState() throws {
        let controller = ChatConversationViewController(question: nil)
        controller.loadViewIfNeeded()
        controller.messagesStack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        controller.finishConversationLoad(with: try chat(likedByMe: true), id: 1)
        XCTAssertEqual(controller.lastAnswerMessageID, 2)
        let like = try XCTUnwrap(findButton("answer-like", in: controller.messagesStack))
        XCTAssertTrue(like.isSelected)
    }

    func testRememberLastAnswerUsesLatestAssistantMessage() throws {
        let controller = ChatConversationViewController(question: nil)
        controller.rememberLastAnswer(in: try chat(likedByMe: false))
        XCTAssertEqual(controller.lastAnswerMessageID, 2)
        XCTAssertFalse(controller.lastAnswerLikedByMe)
    }

    private func findButton(_ identifier: String, in view: UIView) -> UIButton? {
        if let button = view as? UIButton, button.accessibilityIdentifier == identifier { return button }
        return view.subviews.lazy.compactMap { self.findButton(identifier, in: $0) }.first
    }
}

@MainActor
final class HomeNotificationBadgeTests: XCTestCase {
    func testBadgeSwitchesBetweenFigmaIconStates() throws {
        let button = HomePreviewStateViews.notificationButton {}
        let imageView = try XCTUnwrap(button.subviews.compactMap { $0 as? UIImageView }.first)
        HomePreviewStateViews.setNotificationBadge(button, visible: false)
        XCTAssertEqual(imageView.image?.pngData(), UIImage(named: "home-notification-icon-plain")?.pngData())
        XCTAssertNil(button.accessibilityValue)
        HomePreviewStateViews.setNotificationBadge(button, visible: true)
        XCTAssertEqual(imageView.image?.pngData(), UIImage(named: "home-notification-icon")?.pngData())
        XCTAssertEqual(button.accessibilityValue, "읽지 않은 알림 있음")
    }
}
