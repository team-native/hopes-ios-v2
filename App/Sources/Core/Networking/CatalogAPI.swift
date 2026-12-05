import Foundation

struct CategoryDTO: Decodable {
    let id: Int64
    let name: String
    let isActive: Bool
}

struct RecommendationDTO: Decodable {
    let id: Int64
    let content: String
}

struct RecommendationResultDTO: Decodable {
    let items: [RecommendationDTO]
    let fallbackUsed: Bool
    let nextRefreshToken: String
}

struct ChatPreferencesPayload: Encodable {
    let departmentId: Int64?
    let specialtyIds: [Int64]

    var specialtyId: Int64? { specialtyIds.first }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(departmentId, forKey: .departmentId)
        try container.encode(specialtyId, forKey: .specialtyId)
        try container.encode(specialtyIds, forKey: .specialtyIds)
    }

    enum CodingKeys: String, CodingKey { case departmentId, specialtyId, specialtyIds }
}

struct ChatPreferencesDTO: Decodable {
    let departmentId: Int64?
    let specialtyId: Int64?
    var invalidSelection: Bool?
    var specialtyIds: [Int64]?
}

/// 서버에 저장된 채팅 학과·전공 선택(이름 기준).
struct ChatPreferenceSelection: Equatable {
    let department: String?
    let specialties: [String]
}

enum CatalogAPI {
    private static var client: APIClient { .shared }
    private static var departmentIDs: [String: Int64] = ["소프트웨어개발과": 1, "스마트IoT과": 2, "인공지능과": 3]
    private static var specialtyIDs: [String: Int64] = [
        "iOS": 101, "Android": 102, "Frontend": 103, "Backend": 104, "AI": 105,
        "IoT": 106, "DevOps": 107, "Design": 108, "기타": 109
    ]

    static func departmentID(for name: String?) -> Int64? { name.flatMap { departmentIDs[$0] } }
    static func specialtyID(for name: String?) -> Int64? { name.flatMap { specialtyIDs[$0] } }
    static func specialtyIDs(for names: [String]) -> [Int64] {
        var seen = Set<Int64>()
        return Array(names.compactMap { specialtyIDs[$0] }.filter { seen.insert($0).inserted }.prefix(20))
    }

    static func refreshCatalogs() async {
        guard AccessTokenStore.shared.hasToken else { return }
        if let departments: ItemsDTO<CategoryDTO> = try? await client.send("GET", "/api/departments",
            authenticated: true) {
            let pairs = departments.items.filter(\.isActive).map { ($0.name, $0.id) }
            departmentIDs = Dictionary(pairs) { first, _ in first }
        }
        if let specialties: ItemsDTO<CategoryDTO> = try? await client.send("GET", "/api/specialties",
            authenticated: true) {
            let pairs = specialties.items.filter(\.isActive).map { ($0.name, $0.id) }
            specialtyIDs = Dictionary(pairs) { first, _ in first }
        }
    }

    static func savePreferences(department: String?, specialties: [String]) async {
        guard AccessTokenStore.shared.hasToken else { return }
        let payload = ChatPreferencesPayload(
            departmentId: departmentID(for: department),
            specialtyIds: specialtyIDs(for: specialties)
        )
        try? await client.send("PATCH", "/api/chat-preferences", body: payload, authenticated: true)
    }

    /// 서버에 저장된 학과·전공을 불러온다. 저장된 적이 없거나 쓸 수 없는 선택이면 nil.
    /// `refreshCatalogs()` 뒤에 불러야 서버 ID를 이름으로 바꿀 수 있다.
    static func loadPreferences() async -> ChatPreferenceSelection? {
        guard AccessTokenStore.shared.hasToken,
              let dto: ChatPreferencesDTO = try? await client.send("GET", "/api/chat-preferences",
                authenticated: true) else { return nil }
        return selection(from: dto)
    }

    static func selection(from dto: ChatPreferencesDTO) -> ChatPreferenceSelection? {
        guard dto.invalidSelection != true else { return nil }
        let ids = dto.specialtyIds?.isEmpty == false ? dto.specialtyIds ?? [] : [dto.specialtyId].compactMap { $0 }
        guard dto.departmentId != nil || !ids.isEmpty else { return nil }
        let departmentNames = Dictionary(departmentIDs.map { ($1, $0) }) { first, _ in first }
        let specialtyNames = Dictionary(specialtyIDs.map { ($1, $0) }) { first, _ in first }
        let department = dto.departmentId.flatMap { departmentNames[$0] }
        if dto.departmentId != nil, department == nil { return nil }
        let specialties = ids.compactMap { specialtyNames[$0] }
        guard specialties.count == ids.count else { return nil }
        return ChatPreferenceSelection(department: department, specialties: specialties)
    }

    static func recommendations(
        department: String?,
        specialties: [String],
        refreshToken: String?,
        excludeIDs: [Int64]
    ) async throws -> RecommendationResultDTO {
        var items = [URLQueryItem(name: "limit", value: "4")]
        if let id = departmentID(for: department) { items.append(URLQueryItem(name: "departmentId", value: "\(id)")) }
        items += specialtyQueryItems(for: specialties)
        if let refreshToken { items.append(URLQueryItem(name: "refreshToken", value: refreshToken)) }
        if !excludeIDs.isEmpty {
            items.append(URLQueryItem(name: "excludeIds", value: excludeIDs.map(String.init).joined(separator: ",")))
        }
        var components = URLComponents()
        components.path = "/api/question-recommendations"
        components.queryItems = items
        return try await client.send("GET", components.string ?? components.path, authenticated: true)
    }

    static func specialtyQueryItems(for specialties: [String]) -> [URLQueryItem] {
        let ids = specialtyIDs(for: specialties)
        guard let first = ids.first else { return [] }
        return [
            URLQueryItem(name: "specialtyId", value: "\(first)"),
            URLQueryItem(name: "specialtyIds", value: ids.map(String.init).joined(separator: ","))
        ]
    }
}
