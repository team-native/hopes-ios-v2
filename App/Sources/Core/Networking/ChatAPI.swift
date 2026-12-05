import Foundation

struct ChatSummaryDTO: Decodable {
    let id: Int64
    let title: String
    let updatedAt: String
}

struct ChatListDTO: Decodable {
    let chatList: [ChatSummaryDTO]
    let hasNext: Bool
}

struct ChatMessageAttachmentDTO: Decodable, Equatable {
    let id: Int64
    let fileName: String
    let mimeType: String
    let previewUrl: String?

    var isImage: Bool { mimeType.lowercased().hasPrefix("image/") }
}

struct ChatMessageDTO: Decodable {
    let id: Int64
    let role: String
    let content: String
    let createdAt: String
    var attachments: [ChatMessageAttachmentDTO] = []
    var likedByMe = false

    var isUser: Bool { role.uppercased() == "USER" }

    private enum CodingKeys: String, CodingKey {
        case id, role, content, createdAt, attachments, likedByMe
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(Int64.self, forKey: .id)
        role = try container.decode(String.self, forKey: .role)
        content = try container.decode(String.self, forKey: .content)
        createdAt = try container.decode(String.self, forKey: .createdAt)
        attachments = try container.decodeIfPresent([ChatMessageAttachmentDTO].self, forKey: .attachments) ?? []
        likedByMe = try container.decodeIfPresent(Bool.self, forKey: .likedByMe) ?? false
    }
}

struct ChatDetailDTO: Decodable {
    let id: Int64
    let title: String
    let messages: [ChatMessageDTO]
    var hasMoreMessages: Bool?

    /// 서버 페이지 단위로 나뉜 메시지를 id 기준 시간순으로 합친다(중복 id는 한 번만).
    static func merging(pages: [ChatDetailDTO]) -> ChatDetailDTO? {
        guard let first = pages.first else { return nil }
        var seen = Set<Int64>()
        let messages = pages.flatMap(\.messages)
            .sorted { $0.id < $1.id }
            .filter { seen.insert($0.id).inserted }
        return ChatDetailDTO(id: first.id, title: first.title, messages: messages, hasMoreMessages: false)
    }
}

struct SendMessagePayload: Encodable {
    let content: String
    let attachmentIds: [Int64]
    let departmentId: Int64?
    let specialtyId: Int64?
    let clientRequestId: String
    var specialtyIds: [Int64]?
}

enum ChatAPI {
    private static var client: APIClient { .shared }

    static func list(searchKeyword: String? = nil, page: Int = 0) async throws -> ChatListDTO {
        var path = "/api/main?page=\(page)&size=50"
        if let searchKeyword, !searchKeyword.isEmpty,
           let encoded = searchKeyword.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) {
            path += "&searchKeyword=\(encoded)"
        }
        return try await client.send("GET", path, authenticated: true)
    }

    /// 지난 대화 목록을 마지막 페이지까지 모두 받는다.
    static func allChats(searchKeyword: String? = nil) async throws -> [ChatSummaryDTO] {
        try await Pagination.collectAll { page in
            let list = try await self.list(searchKeyword: searchKeyword, page: page)
            return (list.chatList, list.hasNext)
        }
    }

    static func create(title: String?) async throws -> ChatDetailDTO {
        let body = ["title": title.map { String($0.prefix(100)) }]
        return try await client.send("POST", "/api/chats", body: body, authenticated: true)
    }

    static let messagePageSize = 100

    static func detail(id: Int64, messagePage: Int = 0) async throws -> ChatDetailDTO {
        let path = "/api/chats/\(id)?messagePage=\(messagePage)&messageSize=\(messagePageSize)"
        return try await client.send("GET", path, authenticated: true)
    }

    /// 서버는 최신 메시지부터 페이지를 나누므로, `hasMoreMessages`가 끝날 때까지 받아 시간순으로 합친다.
    static func fullDetail(id: Int64) async throws -> ChatDetailDTO {
        let pages = try await Pagination.collectAll { page -> (items: [ChatDetailDTO], hasNext: Bool) in
            let detail = try await detail(id: id, messagePage: page)
            return (detail.messages.isEmpty && page > 0 ? [] : [detail], detail.hasMoreMessages ?? false)
        }
        guard let merged = ChatDetailDTO.merging(pages: pages) else { throw APIError.decoding }
        return merged
    }

    static func send(chatID: Int64, payload: SendMessagePayload) async throws -> ChatDetailDTO {
        try await client.send("POST", "/api/chats/\(chatID)/messages", body: payload, authenticated: true)
    }

    static func delete(id: Int64) async throws {
        try await client.send("DELETE", "/api/chats/\(id)", authenticated: true)
    }

    /// 내 대화의 AI 답변 좋아요를 저장하거나 취소한다(같은 요청을 반복해도 결과는 같다).
    static func setLike(chatID: Int64, messageID: Int64, liked: Bool) async throws {
        try await client.send(liked ? "PUT" : "DELETE", "/api/chats/\(chatID)/messages/\(messageID)/like",
            authenticated: true)
    }

    static func date(from value: String) -> Date? {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let date = formatter.date(from: value) { return date }
        formatter.formatOptions = [.withInternetDateTime]
        return formatter.date(from: value)
    }
}

struct AttachmentDTO: Decodable {
    let id: Int64
    let status: String
}

enum AttachmentAPI {
    static func upload(
        data: Data,
        fileName: String,
        mimeType: String,
        clientRequestId: String,
        onProgress: @escaping @Sendable (Int64, Int64) -> Void = { _, _ in }
    ) async throws -> AttachmentDTO {
        try await APIClient.shared.upload(
            "/api/attachments",
            fileData: data,
            fileName: fileName,
            mimeType: mimeType,
            clientRequestId: clientRequestId,
            onProgress: onProgress
        )
    }

    static func delete(id: Int64) async throws {
        try await APIClient.shared.send("DELETE", "/api/attachments/\(id)", authenticated: true)
    }

    /// 지난 대화의 첨부 원본(이미지 썸네일용)을 받는다.
    static func content(id: Int64) async throws -> Data {
        try await APIClient.shared.data("/api/attachments/\(id)/content")
    }
}
