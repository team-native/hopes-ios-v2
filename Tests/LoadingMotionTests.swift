import XCTest
@testable import Hopes

@MainActor
final class LoadingMotionTests: XCTestCase {
    func testSkeletonBarsShimmerWhileLoading() {
        let card = CommunityViewController.makeSkeletonCard()
        let bars = AppSkeleton.blocks(in: card)
        XCTAssertEqual(bars.count, 4)
        // 동작 줄이기가 켜져 있으면 정적 placeholder, 아니면 shimmer
        XCTAssertTrue(bars.allSatisfy { $0.isShimmering == AppLoadingMotion.isEnabled })
    }

    func testDotsBounceInSequence() throws {
        try XCTSkipIf(!AppLoadingMotion.isEnabled)
        let dots = (0..<3).map { _ in UIView() }
        AppLoadingMotion.bounce(dots)
        let begins = dots.compactMap { $0.layer.animation(forKey: AppLoadingMotion.bounceKey)?.beginTime }
        XCTAssertEqual(begins.count, 3)
        XCTAssertLessThan(begins[0], begins[1])
        XCTAssertLessThan(begins[1], begins[2])
    }
}

@MainActor
final class AnswerLoadingDotsTests: XCTestCase {
    func testLoadingDotsHaveThreeAnimatedDots() throws {
        try XCTSkipIf(!AppLoadingMotion.isEnabled)
        let container = AppLoadingMotion.makeLoadingDots()
        let row = try XCTUnwrap(container.subviews.first as? UIStackView)
        XCTAssertEqual(row.arrangedSubviews.count, 3)
        XCTAssertTrue(row.arrangedSubviews.allSatisfy { $0.layer.animation(forKey: AppLoadingMotion.bounceKey) != nil })
    }
}
