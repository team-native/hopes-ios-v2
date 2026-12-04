import XCTest
@testable import Hopes

@MainActor
final class SkeletonLoadingTests: XCTestCase {
    func testListRowMatchesFigmaSkeletonListRow() {
        let row = AppSkeleton.listRow()
        let blocks = AppSkeleton.blocks(in: row)
        XCTAssertEqual(blocks.count, 3)
        row.frame = CGRect(x: 0, y: 0, width: 328, height: 60)
        row.layoutIfNeeded()
        XCTAssertEqual(blocks.map(\.bounds.size), [
            CGSize(width: 36, height: 36), CGSize(width: 220, height: 12), CGSize(width: 140, height: 10)
        ])
    }

    func testCardMatchesFigmaSkeletonCard() {
        let card = AppSkeleton.card()
        let size = card.systemLayoutSizeFitting(CGSize(width: 362, height: 0),
            withHorizontalFittingPriority: .required, verticalFittingPriority: .fittingSizeLevel)
        XCTAssertEqual(size.height, 120)
        XCTAssertEqual(AppSkeleton.blocks(in: card).count, 4)
    }

    func testBlocksShrinkOnNarrowCards() {
        let card = AppSkeleton.card()
        card.frame = CGRect(x: 0, y: 0, width: 280, height: 120)
        card.layoutIfNeeded()
        XCTAssertTrue(AppSkeleton.blocks(in: card).allSatisfy { $0.frame.maxX <= 280 - 16 + 0.5 })
    }

    func testSkeletonIsReadAsLoadingForVoiceOver() {
        let card = CommunityViewController.makeSkeletonCard()
        XCTAssertTrue(card.isAccessibilityElement)
        XCTAssertEqual(card.accessibilityLabel, "게시글을 불러오는 중")
        XCTAssertTrue(AppSkeleton.blocks(in: card).allSatisfy { !$0.isAccessibilityElement })
    }

    func testShimmerFollowsReduceMotionSetting() {
        let block = AppSkeleton.block(width: 100, height: 12)
        XCTAssertEqual(block.isShimmering, AppLoadingMotion.isEnabled)
    }

    func testHistoryShowsSkeletonInsteadOfEmptyStateBeforeFirstLoad() throws {
        let controller = HistoryViewController()
        controller.conversations = []
        controller.hasLoadedConversations = false
        controller.loadViewIfNeeded()
        let skeleton = try XCTUnwrap(find("history-skeleton", in: controller.view))
        XCTAssertEqual(skeleton.accessibilityLabel, "지난 대화를 불러오는 중")
        XCTAssertNil(findLabel("아직 대화가 없어요", in: controller.view))

        controller.hasLoadedConversations = true
        controller.buildContent()
        XCTAssertNil(find("history-skeleton", in: controller.view))
        XCTAssertNotNil(findLabel("아직 대화가 없어요", in: controller.view))
    }

    func testMyActivityShowsCardSkeletonsBeforeFirstLoad() {
        let controller = MyActivityViewController()
        controller.isAwaitingFirstLoad = true
        controller.loadViewIfNeeded()
        XCTAssertEqual(controller.itemsStack.arrangedSubviews.count, 3)
        XCTAssertTrue(controller.itemsStack.arrangedSubviews.allSatisfy {
            $0.accessibilityIdentifier == "my-activity-skeleton"
        })
    }

    private func find(_ identifier: String, in view: UIView) -> UIView? {
        if view.accessibilityIdentifier == identifier { return view }
        return view.subviews.lazy.compactMap { self.find(identifier, in: $0) }.first
    }

    private func findLabel(_ text: String, in view: UIView) -> UILabel? {
        if let label = view as? UILabel, label.text == text || label.attributedText?.string == text { return label }
        return view.subviews.lazy.compactMap { self.findLabel(text, in: $0) }.first
    }
}
