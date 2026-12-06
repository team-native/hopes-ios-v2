import AVFoundation
import Speech
import UIKit

/// 채팅 입력창 받아쓰기. 마이크 버튼으로 켜고 끄며, 인식한 문장을 입력창에 실시간으로 채운다.
@MainActor
final class ChatVoiceInput {
    private weak var field: UITextField?
    private weak var host: UIViewController?
    private weak var button: UIButton?
    private let recognizer = SFSpeechRecognizer(locale: Locale(identifier: "ko-KR"))
    private let engine = AVAudioEngine()
    private var request: SFSpeechAudioBufferRecognitionRequest?
    private var task: SFSpeechRecognitionTask?
    private var prefix = ""
    private var silenceTimer: Timer?
    private var originalPlaceholder: NSAttributedString?
    private(set) var isListening = false

    /// 말이 끊긴 뒤 자동으로 멈추기까지의 시간.
    static let silenceTimeout: TimeInterval = 2.5
    /// 시작하고 아무 말도 없을 때 자동으로 멈추기까지의 시간.
    static let initialTimeout: TimeInterval = 8

    init(field: UITextField, host: UIViewController) {
        self.field = field
        self.host = host
    }

    func attach(_ button: UIButton) {
        self.button = button
        button.accessibilityIdentifier = "chat-voice-input"
        updateButton()
    }

    func toggle() {
        if isListening {
            stop()
        } else {
            Task { await start() }
        }
    }

    /// 기존에 입력한 글 뒤에 받아쓴 문장을 붙인다.
    static func composedText(prefix: String, transcript: String) -> String {
        let base = prefix.trimmingCharacters(in: .whitespacesAndNewlines)
        let spoken = transcript.trimmingCharacters(in: .whitespacesAndNewlines)
        if base.isEmpty { return spoken }
        if spoken.isEmpty { return base }
        return base + " " + spoken
    }

    func start() async {
        guard !isListening else { return }
        guard await Self.requestPermissions() else {
            presentPermissionAlert()
            return
        }
        guard let recognizer, recognizer.isAvailable else {
            presentAlert("지금은 음성 인식을 사용할 수 없어요. 잠시 후 다시 시도해 주세요.")
            return
        }
        do {
            try begin(with: recognizer)
        } catch {
            stop()
            presentAlert("음성 입력을 시작하지 못했어요. 잠시 후 다시 시도해 주세요.")
        }
    }

    func stop() {
        silenceTimer?.invalidate()
        silenceTimer = nil
        guard isListening else { return }
        isListening = false
        if engine.isRunning { engine.stop() }
        engine.inputNode.removeTap(onBus: 0)
        request?.endAudio()
        task?.cancel()
        request = nil
        task = nil
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        if let originalPlaceholder { field?.attributedPlaceholder = originalPlaceholder }
        updateButton()
    }

    private func begin(with recognizer: SFSpeechRecognizer) throws {
        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.record, mode: .measurement, options: .duckOthers)
        try session.setActive(true, options: .notifyOthersOnDeactivation)

        let request = SFSpeechAudioBufferRecognitionRequest()
        request.shouldReportPartialResults = true
        request.addsPunctuation = true
        self.request = request
        Self.installTap(on: engine.inputNode, feeding: request)
        engine.prepare()
        try engine.start()

        prefix = field?.text ?? ""
        isListening = true
        originalPlaceholder = field?.attributedPlaceholder
        field?.attributedPlaceholder = NSAttributedString(
            string: "듣고 있어요…",
            attributes: [.foregroundColor: AppStyle.blue]
        )
        updateButton()
        scheduleSilenceStop(after: Self.initialTimeout)
        task = Self.recognize(request, with: recognizer) { [weak self] transcript, isFinal, failed in
            self?.handle(transcript: transcript, isFinal: isFinal, failed: failed)
        }
    }

    private func handle(transcript: String?, isFinal: Bool, failed: Bool) {
        guard isListening else { return }
        if let transcript {
            field?.text = Self.composedText(prefix: prefix, transcript: transcript)
            field?.sendActions(for: .editingChanged)
            scheduleSilenceStop(after: Self.silenceTimeout)
        }
        if isFinal || failed { stop() }
    }

    private func scheduleSilenceStop(after interval: TimeInterval) {
        silenceTimer?.invalidate()
        silenceTimer = Timer.scheduledTimer(withTimeInterval: interval, repeats: false) { [weak self] _ in
            MainActor.assumeIsolated { self?.stop() }
        }
    }

    func updateButton() {
        guard let button else { return }
        button.backgroundColor = isListening ? AppStyle.blue.withAlphaComponent(0.12) : .clear
        button.layer.cornerRadius = 20
        button.accessibilityLabel = isListening ? "음성 입력 중지" : "음성 입력"
        button.accessibilityValue = isListening ? "듣는 중" : nil
    }

    // MARK: - 권한

    private static func requestPermissions() async -> Bool {
        let speech = await withCheckedContinuation { continuation in
            SFSpeechRecognizer.requestAuthorization { continuation.resume(returning: $0) }
        }
        guard speech == .authorized else { return false }
        return await AVAudioApplication.requestRecordPermission()
    }

    private func presentPermissionAlert() {
        let alert = UIAlertController(
            title: "음성 입력 권한이 필요해요",
            message: "설정에서 마이크와 음성 인식 접근을 허용하면 말로 질문할 수 있어요.",
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: "취소", style: .cancel))
        alert.addAction(UIAlertAction(title: "설정 열기", style: .default) { _ in
            guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
            UIApplication.shared.open(url)
        })
        host?.present(alert, animated: true)
    }

    private func presentAlert(_ message: String) {
        let alert = UIAlertController(title: nil, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "확인", style: .default))
        host?.present(alert, animated: true)
    }

    // MARK: - 오디오 스레드 콜백(메인 액터 밖에서 호출된다)

    private nonisolated static func installTap(
        on node: AVAudioInputNode,
        feeding request: SFSpeechAudioBufferRecognitionRequest
    ) {
        let format = node.outputFormat(forBus: 0)
        node.installTap(onBus: 0, bufferSize: 1024, format: format) { buffer, _ in
            request.append(buffer)
        }
    }

    private nonisolated static func recognize(
        _ request: SFSpeechAudioBufferRecognitionRequest,
        with recognizer: SFSpeechRecognizer,
        onUpdate: @escaping @MainActor (String?, Bool, Bool) -> Void
    ) -> SFSpeechRecognitionTask {
        recognizer.recognitionTask(with: request) { result, error in
            let transcript = result?.bestTranscription.formattedString
            let isFinal = result?.isFinal ?? false
            let failed = error != nil
            Task { @MainActor in onUpdate(transcript, isFinal, failed) }
        }
    }
}
