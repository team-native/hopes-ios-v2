import XCTest
@testable import Hopes

@MainActor
final class ChatVoiceInputTests: XCTestCase {
    func testTranscriptIsAppendedAfterTypedText() {
        XCTAssertEqual(ChatVoiceInput.composedText(prefix: "기숙사 ", transcript: "점호 시간 알려줘"), "기숙사 점호 시간 알려줘")
    }

    func testTranscriptAloneWhenFieldWasEmpty() {
        XCTAssertEqual(ChatVoiceInput.composedText(prefix: "", transcript: " 급식 메뉴 "), "급식 메뉴")
        XCTAssertEqual(ChatVoiceInput.composedText(prefix: "급식", transcript: ""), "급식")
    }

    func testMicButtonsUseVoiceInputInsteadOfNotice() {
        let home = ChatHomeViewController()
        home.loadViewIfNeeded()
        let homeMic = find("chat-voice-input", in: home.view) as? UIButton
        XCTAssertEqual(homeMic?.accessibilityLabel, "음성 입력")
        XCTAssertFalse(home.voiceInput.isListening)

        let conversation = ChatConversationViewController(question: nil)
        conversation.loadViewIfNeeded()
        XCTAssertNotNil(find("chat-voice-input", in: conversation.view))
    }

    func testStopWhenIdleKeepsButtonIdle() {
        let home = ChatHomeViewController()
        home.loadViewIfNeeded()
        home.voiceInput.stop()
        let mic = find("chat-voice-input", in: home.view) as? UIButton
        XCTAssertEqual(mic?.accessibilityLabel, "음성 입력")
        XCTAssertNil(mic?.accessibilityValue)
    }

    private func find(_ identifier: String, in view: UIView) -> UIView? {
        if view.accessibilityIdentifier == identifier { return view }
        return view.subviews.lazy.compactMap { self.find(identifier, in: $0) }.first
    }
}
