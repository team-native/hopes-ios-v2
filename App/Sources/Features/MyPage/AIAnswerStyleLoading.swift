import UIKit

@MainActor
extension AIAnswerStyleViewController {
    static let promptDefaultsKey = "answerStyle.systemPrompt"

    /// 서버에 저장된 프롬프트를 불러온다. 기기에 저장된 값이 없으면 불러오는 동안
    /// 입력창 안에 스켈레톤을 보여 주고 입력·저장을 막는다.
    func loadServerPrompt() {
        let isLoadingPreview = ProcessInfo.processInfo.arguments.contains("--prompt-loading")
        guard AccessTokenStore.shared.hasToken || isLoadingPreview, !promptView.isFirstResponder else { return }
        if promptView.text.isEmpty { setPromptLoading(true) }
        if isLoadingPreview { return }
        Task { [weak self] in
            let setting = try? await AccountAPI.settingMain()
            self?.applyServerPrompt(setting?.customPrompt)
        }
    }

    func applyServerPrompt(_ prompt: String?) {
        let wasLoading = promptSkeleton != nil
        if let prompt, !prompt.isEmpty, !promptView.isFirstResponder {
            UserDefaults.standard.set(prompt, forKey: Self.promptDefaultsKey)
            if wasLoading {
                AppSkeleton.reveal(in: promptView) { [weak self] in self?.promptView.text = prompt }
            } else {
                promptView.text = prompt
            }
        }
        setPromptLoading(false)
    }

    func setPromptLoading(_ loading: Bool) {
        promptView.isEditable = !loading
        saveButton.isEnabled = !loading
        topSaveButton.isEnabled = !loading
        promptPlaceholder.isHidden = loading || !promptView.text.isEmpty
        guard loading else {
            promptSkeleton?.removeFromSuperview()
            promptSkeleton = nil
            promptView.accessibilityElementsHidden = false
            return
        }
        guard promptSkeleton == nil else { return }
        let lines = UIStackView(arrangedSubviews: [
            AppSkeleton.block(width: 260, height: 14),
            AppSkeleton.block(width: 220, height: 14),
            AppSkeleton.block(width: 140, height: 14)
        ])
        lines.axis = .vertical
        lines.alignment = .leading
        lines.spacing = 10
        lines.translatesAutoresizingMaskIntoConstraints = false
        AppSkeleton.markLoading(lines, label: "AI 답변 스타일을 불러오는 중", identifier: "ai-answer-style-skeleton")
        promptView.addSubview(lines)
        NSLayoutConstraint.activate([
            lines.topAnchor.constraint(equalTo: promptView.topAnchor, constant: 18),
            lines.leadingAnchor.constraint(equalTo: promptView.leadingAnchor, constant: 20),
            lines.trailingAnchor.constraint(lessThanOrEqualTo: promptView.frameLayoutGuide.trailingAnchor,
                constant: -20)
        ])
        promptView.accessibilityElementsHidden = true
        promptSkeleton = lines
    }
}
