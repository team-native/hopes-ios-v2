import XCTest
@testable import Hopes

@MainActor
final class VerificationCodeTapTests: XCTestCase {
    private func host(_ controller: UIViewController) -> UIWindow {
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 440, height: 956))
        window.rootViewController = controller
        window.makeKeyAndVisible()
        controller.view.layoutIfNeeded()
        return window
    }

    private func assertTapReachesCodeField(_ digits: UIStackView, _ field: UITextField,
                                           file: StaticString = #filePath, line: UInt = #line) {
        digits.layoutIfNeeded()
        XCTAssertEqual(digits.subviews.last, field, file: file, line: line)
        let point = CGPoint(x: digits.bounds.midX, y: digits.bounds.midY)
        XCTAssertTrue(digits.hitTest(point, with: nil) === field, file: file, line: line)
    }

    func testSignupCodeBoxesStillOpenKeyboardAfterRerender() {
        let signup = SignupViewController()
        let window = host(signup)
        signup.step = .verification
        signup.codeError = "인증번호 6자리를 입력해 주세요."
        signup.render(focusField: false)
        signup.render(focusField: false)
        assertTapReachesCodeField(signup.codeDigits, signup.codeField)
        window.isHidden = true
    }

    func testPasswordResetCodeBoxesStillOpenKeyboardAfterRerender() {
        let reset = PasswordResetViewController()
        let window = host(reset)
        reset.step = .verification
        reset.codeError = "인증번호 6자리를 입력해 주세요."
        reset.render()
        reset.render()
        assertTapReachesCodeField(reset.codeDigits, reset.codeField)
        window.isHidden = true
    }
}
