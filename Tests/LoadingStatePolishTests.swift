import XCTest
@testable import Hopes

@MainActor
final class AIAnswerStyleLoadingTests: XCTestCase {
    private var savedPrompt: String?

    override func setUp() {
        super.setUp()
        savedPrompt = UserDefaults.standard.string(forKey: AIAnswerStyleViewController.promptDefaultsKey)
        UserDefaults.standard.removeObject(forKey: AIAnswerStyleViewController.promptDefaultsKey)
    }

    override func tearDown() {
        UserDefaults.standard.set(savedPrompt, forKey: AIAnswerStyleViewController.promptDefaultsKey)
        super.tearDown()
    }

    func testSkeletonBlocksEditingWhileServerPromptLoads() throws {
        let controller = AIAnswerStyleViewController()
        controller.loadViewIfNeeded()
        controller.setPromptLoading(true)
        let skeleton = try XCTUnwrap(controller.promptSkeleton)
        XCTAssertEqual(skeleton.accessibilityLabel, "AI 답변 스타일을 불러오는 중")
        XCTAssertFalse(controller.promptView.isEditable)
        XCTAssertFalse(controller.saveButton.isEnabled)
        XCTAssertTrue(controller.promptPlaceholder.isHidden)
    }

    func testServerPromptReplacesSkeletonAndHidesPlaceholder() {
        let controller = AIAnswerStyleViewController()
        controller.loadViewIfNeeded()
        controller.setPromptLoading(true)
        controller.applyServerPrompt("답변은 3문장 이내로 해줘.")
        XCTAssertNil(controller.promptSkeleton)
        XCTAssertEqual(controller.promptView.text, "답변은 3문장 이내로 해줘.")
        XCTAssertTrue(controller.promptPlaceholder.isHidden)
        XCTAssertTrue(controller.promptView.isEditable)
        XCTAssertTrue(controller.saveButton.isEnabled)
    }

    func testFailedLoadRestoresEmptyEditorWithPlaceholder() {
        let controller = AIAnswerStyleViewController()
        controller.loadViewIfNeeded()
        controller.setPromptLoading(true)
        controller.applyServerPrompt(nil)
        XCTAssertNil(controller.promptSkeleton)
        XCTAssertFalse(controller.promptPlaceholder.isHidden)
        XCTAssertTrue(controller.promptView.isEditable)
    }
}

@MainActor
final class MyActivityTabTitleTests: XCTestCase {
    func testTabsHideCountsUntilFirstLoad() {
        let controller = MyActivityViewController()
        controller.isAwaitingFirstLoad = true
        XCTAssertEqual(controller.tabTitle("작성글", count: 5), "작성글")
        controller.isAwaitingFirstLoad = false
        XCTAssertEqual(controller.tabTitle("작성글", count: 5), "작성글 5")
    }
}
