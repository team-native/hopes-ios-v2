import XCTest
@testable import Hopes

@MainActor
final class ChatHomeKeyboardTests: XCTestCase {
    func testKeyboardCollapsesContentToHintAndRestoresHiddenStates() {
        let controller = ChatHomeViewController()
        controller.loadViewIfNeeded()
        let stack = controller.contentStack
        let header = stack.arrangedSubviews[0]
        let hiddenBefore = stack.arrangedSubviews.filter(\.isHidden).map(ObjectIdentifier.init)

        controller.setKeyboardCollapsed(true)
        let visible = stack.arrangedSubviews.filter { !$0.isHidden }
        XCTAssertEqual(visible.count, 2)
        XCTAssertTrue(visible.contains { $0 === header })
        XCTAssertTrue(visible.contains { $0 === controller.keyboardHint })
        XCTAssertTrue(controller.questionList.isHidden)
        XCTAssertEqual(controller.keyboardHint.text, "추천 질문은 키보드를 닫으면 보여요")

        controller.setKeyboardCollapsed(false)
        XCTAssertTrue(controller.keyboardHint.isHidden)
        let hiddenAfter = stack.arrangedSubviews.filter { $0 !== controller.keyboardHint && $0.isHidden }
        XCTAssertEqual(hiddenAfter.map(ObjectIdentifier.init), hiddenBefore)
    }

    func testComposerFitsCompactAndLargeDeviceWidths() {
        let sizes = [
            CGSize(width: 320, height: 568),
            CGSize(width: 375, height: 667),
            CGSize(width: 402, height: 874),
            CGSize(width: 430, height: 932)
        ]
        for size in sizes {
            let controller = ChatHomeViewController()
            let window = UIWindow(frame: CGRect(origin: .zero, size: size))
            window.rootViewController = controller
            window.makeKeyAndVisible()
            controller.view.setNeedsLayout()
            controller.view.layoutIfNeeded()

            XCTAssertTrue(controller.view.bounds.contains(controller.composerBar.frame), "size: \(size)")
            XCTAssertGreaterThanOrEqual(controller.messageField.frame.width, 150, "size: \(size)")
            window.isHidden = true
            window.rootViewController = nil
        }
    }

    func testRecommendationCardsExpandForAccessibilityTextSize() throws {
        let controller = ChatHomeViewController()
        controller.traitOverrides.preferredContentSizeCategory = .accessibilityExtraExtraExtraLarge
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 320, height: 568))
        window.rootViewController = controller
        window.makeKeyAndVisible()
        defer {
            window.isHidden = true
            window.rootViewController = nil
        }
        controller.loadViewIfNeeded()
        controller.view.layoutIfNeeded()

        let card = try XCTUnwrap(controller.questionList.arrangedSubviews.first)
        let title = try XCTUnwrap(firstLabel(in: card))
        XCTAssertTrue(title.adjustsFontForContentSizeCategory)
        XCTAssertEqual(title.numberOfLines, 0)
        XCTAssertGreaterThan(card.bounds.height, 62)
        let inputFont = try XCTUnwrap(controller.messageField.font)
        XCTAssertGreaterThanOrEqual(controller.messageField.frame.height, inputFont.lineHeight)
    }
}

@MainActor
private func firstLabel(in view: UIView) -> UILabel? {
    if let label = view as? UILabel { return label }
    for subview in view.subviews {
        if let label = firstLabel(in: subview) { return label }
    }
    return nil
}

final class MajorChipWrapTests: XCTestCase {
    func testWrapsLikeFigmaOnWideScreenAndAddsRowOnNarrowScreen() {
        let widths: [CGFloat] = [54, 84, 91, 89, 44, 51, 84, 77, 56]
        XCTAssertEqual(MajorPickerViewController.wrapRows(widths: widths, available: 362, spacing: 8),
            [[0, 1, 2, 3], [4, 5, 6, 7, 8]])
        XCTAssertEqual(MajorPickerViewController.wrapRows(widths: widths, available: 300, spacing: 8).count, 3)
        XCTAssertEqual(MajorPickerViewController.wrapRows(widths: [], available: 300, spacing: 8), [])
    }
}
