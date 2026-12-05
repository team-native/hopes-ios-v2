import Foundation

struct NotificationDTO: Decodable {
    let id: Int64
    let type: String
    let title: String
    let body: String
    let read: Bool
    let createdAt: String
    let chatId: Int64?
    let announcementId: Int64?
}

struct AnnouncementDTO: Decodable {
    let id: Int64
    let category: String
    let title: String
    let body: String
    let publishedAt: String
}

enum NotificationAPI {
    private static var client: APIClient { .shared }
    static let pageSize = 50

    static func notifications(page: Int = 0) async throws -> PageDTO<NotificationDTO> {
        try await client.send("GET", "/api/notifications?page=\(page)&size=\(pageSize)", authenticated: true)
    }

    /// 내 알림을 최신순으로 마지막 페이지까지 받는다.
    static func allNotifications() async throws -> [NotificationDTO] {
        try await Pagination.collectAll { try await notifications(page: $0).pageResult }
    }

    static func unreadCount() async throws -> Int {
        struct Response: Decodable { let unreadCount: Int }
        let response: Response = try await client.send("GET", "/api/notifications/unread-count",
            authenticated: true)
        return response.unreadCount
    }

    static func markRead(id: Int64) async throws {
        try await client.send("PATCH", "/api/notifications/\(id)/read", authenticated: true)
    }

    static func markAllRead() async throws {
        try await client.send("PATCH", "/api/notifications/read-all", authenticated: true)
    }

    static func announcement(id: Int64) async throws -> AnnouncementDTO {
        try await client.send("GET", "/api/announcements/\(id)", authenticated: true)
    }

    /// 서버 알림 종류를 앱 화면의 분류 이름으로 바꾼다.
    static func categoryName(forType type: String) -> String {
        switch type.uppercased() {
        case "ANSWER": "답변"
        case "PROFILE": "프로필"
        case "ADMISSION": "입학"
        default: "공지"
        }
    }

    /// 공지 분류를 상세 화면 배지 문구로 바꾼다.
    static func announcementCategoryName(_ category: String) -> String {
        category.uppercased() == "ADMISSION" ? "입학 안내" : "시스템 공지"
    }

    /// 서버 ISO-8601 시각을 `2026.11.12` 형식으로 바꾼다.
    static func displayDate(_ value: String) -> String {
        guard let date = ChatAPI.date(from: value) else { return "" }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ko_KR")
        formatter.dateFormat = "yyyy.MM.dd"
        return formatter.string(from: date)
    }
}
