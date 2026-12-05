import Foundation

/// 서버 목록 API의 `hasNext`를 따라 마지막 페이지까지 이어 받는 공용 헬퍼.
enum Pagination {
    /// 서버가 계속 `hasNext: true`를 돌려줘도 요청이 끝없이 이어지지 않도록 두는 상한.
    static let maxPages = 20

    static func collectAll<Item>(
        maxPages: Int = Pagination.maxPages,
        fetch: (_ page: Int) async throws -> (items: [Item], hasNext: Bool)
    ) async throws -> [Item] {
        var collected: [Item] = []
        for page in 0..<max(maxPages, 1) {
            let result = try await fetch(page)
            collected += result.items
            if !result.hasNext || result.items.isEmpty { break }
        }
        return collected
    }
}
