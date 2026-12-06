import XCTest
@testable import Hopes

@MainActor
final class PasswordResetButtonPlacementTests: XCTestCase {
    func testNewPasswordStepKeepsButtonBelowFieldsWhileTyping() {
        XCTAssertTrue(PasswordResetViewController.placesActionButtonInline(step: .newPassword, keyboardVisible: true))
        XCTAssertTrue(PasswordResetViewController.placesActionButtonInline(step: .email, keyboardVisible: true))
        XCTAssertTrue(PasswordResetViewController.placesActionButtonInline(step: .verification, keyboardVisible: true))
    }

    func testButtonStaysAtBottomWithoutKeyboard() {
        XCTAssertFalse(PasswordResetViewController.placesActionButtonInline(step: .newPassword, keyboardVisible: false))
        XCTAssertFalse(PasswordResetViewController.placesActionButtonInline(step: .complete, keyboardVisible: true))
    }
}
