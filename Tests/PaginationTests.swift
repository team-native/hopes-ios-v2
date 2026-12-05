import XCTest
@testable import Hopes

final class PaginationTests: XCTestCase {
    private struct StubError: Error {}

    func testCollectsPagesUntilHasNextIsFalse() async throws {
        var requested: [Int] = []
        let items = try await Pagination.collectAll { page -> (items: [Int], hasNext: Bool) in
            requested.append(page)
            return ([page * 10, page * 10 + 1], page < 2)
        }
        XCTAssertEqual(requested, [0, 1, 2])
        XCTAssertEqual(items, [0, 1, 10, 11, 20, 21])
    }

    func testStopsAfterSinglePageWithoutNext() async throws {
        var calls = 0
        let items = try await Pagination.collectAll { _ -> (items: [String], hasNext: Bool) in
            calls += 1
            return (["a"], false)
        }
        XCTAssertEqual(calls, 1)
        XCTAssertEqual(items, ["a"])
    }

    func testStopsOnEmptyPageEvenIfServerSaysHasNext() async throws {
        var calls = 0
        let items = try await Pagination.collectAll { page -> (items: [Int], hasNext: Bool) in
            calls += 1
            return (page == 0 ? [1] : [], true)
        }
        XCTAssertEqual(calls, 2)
        XCTAssertEqual(items, [1])
    }

    func testRespectsPageLimit() async throws {
        var calls = 0
        let items = try await Pagination.collectAll(maxPages: 3) { page -> (items: [Int], hasNext: Bool) in
            calls += 1
            return ([page], true)
        }
        XCTAssertEqual(calls, 3)
        XCTAssertEqual(items, [0, 1, 2])
    }

    func testPropagatesFetchError() async {
        do {
            _ = try await Pagination.collectAll { page -> (items: [Int], hasNext: Bool) in
                if page == 1 { throw StubError() }
                return ([page], true)
            }
            XCTFail("오류가 전달되어야 한다")
        } catch {
            XCTAssertTrue(error is StubError)
        }
    }

    func testPageDTOExposesPageResult() throws {
        let json = #"{"items":[{"id":1,"content":"c","createdAt":"2026-01-01","isMine":false}],"hasNext":true}"#
        let page = try JSONDecoder().decode(PageDTO<CommentDTO>.self, from: Data(json.utf8))
        XCTAssertEqual(page.pageResult.items.map(\.id), [1])
        XCTAssertTrue(page.pageResult.hasNext)
    }
}
