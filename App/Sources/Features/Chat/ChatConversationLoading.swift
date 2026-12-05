import UIKit

@MainActor
extension ChatConversationViewController {
    /// 지난 대화를 열 때, 서버 응답 전에는 질문·답변 모양의 스켈레톤을 보여 주고
    /// 실패하면 다시 시도할 수 있는 카드를 보여 준다.
    func loadConversation(id: Int64) {
        conversationLoadFailureCard?.removeFromSuperview()
        conversationLoadFailureCard = nil
        showConversationSkeleton()
        setConversationComposerEnabled(false)
        let arguments = ProcessInfo.processInfo.arguments
        if arguments.contains("--conversation-loading") { return }
        if arguments.contains("--conversation-load-failure") {
            finishConversationLoad(with: nil, id: id)
            return
        }
        Task { [weak self] in
            let chat = try? await ChatAPI.fullDetail(id: id)
            self?.finishConversationLoad(with: chat, id: id)
        }
    }

    func finishConversationLoad(with chat: ChatDetailDTO?, id: Int64) {
        guard let chat else {
            removeConversationSkeleton()
            showConversationLoadFailure(id: id)
            return
        }
        setConversationComposerEnabled(true)
        let messages = chat.messages.sorted { $0.id < $1.id }
        rememberLastAnswer(in: chat)
        AppSkeleton.reveal(in: messagesStack) { [weak self] in
            guard let self else { return }
            self.removeConversationSkeleton()
            for (index, message) in messages.enumerated() {
                if message.isUser {
                    if !message.attachments.isEmpty { self.addRestoredAttachments(message.attachments) }
                    self.addUserMessage(message.content)
                } else {
                    self.addMarkdownAnswer(message.content, showsActions: index == messages.count - 1)
                }
            }
        }
    }

    func showConversationSkeleton() {
        guard conversationSkeleton == nil else { return }
        let skeleton = UIStackView(arrangedSubviews: [
            makeSkeletonQuestion(width: 200),
            makeSkeletonAnswer(lineWidths: [240, 290, 260, 150]),
            makeSkeletonQuestion(width: 150),
            makeSkeletonAnswer(lineWidths: [270, 220, 120])
        ])
        skeleton.axis = .vertical
        skeleton.spacing = 12
        AppSkeleton.markLoading(skeleton, label: "지난 대화를 불러오는 중", identifier: "chat-conversation-skeleton")
        messagesStack.addArrangedSubview(skeleton)
        conversationSkeleton = skeleton
    }

    func removeConversationSkeleton() {
        guard let skeleton = conversationSkeleton else { return }
        messagesStack.removeArrangedSubview(skeleton)
        skeleton.removeFromSuperview()
        conversationSkeleton = nil
    }

    private func showConversationLoadFailure(id: Int64) {
        let card = makeFailureCard(title: "대화를 불러오지 못했어요",
            detail: "일시적인 오류예요. 다시 시도해 주세요.") { [weak self] _ in
            self?.loadConversation(id: id)
        }
        card.accessibilityIdentifier = "chat-conversation-load-failure"
        messagesStack.addArrangedSubview(card)
        conversationLoadFailureCard = card
    }

    private func setConversationComposerEnabled(_ enabled: Bool) {
        let isEnabled = enabled && !isOffline
        inputField.isEnabled = isEnabled
        messageSendButton?.isEnabled = isEnabled
        messageSendButton?.backgroundColor = isEnabled
            ? LocationMapStyle.brand : LocationMapStyle.brand.withAlphaComponent(0.55)
    }

    /// 오른쪽 정렬된 질문 말풍선 자리.
    private func makeSkeletonQuestion(width: CGFloat) -> UIView {
        let bubble = UIView()
        bubble.backgroundColor = AppStyle.paleBlue
        bubble.layer.cornerRadius = 20
        bubble.layer.maskedCorners = [.layerMinXMinYCorner, .layerMaxXMinYCorner, .layerMinXMaxYCorner]
        let line = AppSkeleton.block(width: width - 32, height: 14)
        bubble.addSubview(line)
        bubble.translatesAutoresizingMaskIntoConstraints = false
        let wrapper = UIView()
        wrapper.addSubview(bubble)
        NSLayoutConstraint.activate([
            bubble.topAnchor.constraint(equalTo: wrapper.topAnchor),
            bubble.bottomAnchor.constraint(equalTo: wrapper.bottomAnchor),
            bubble.trailingAnchor.constraint(equalTo: wrapper.trailingAnchor),
            bubble.leadingAnchor.constraint(greaterThanOrEqualTo: wrapper.leadingAnchor),
            bubble.heightAnchor.constraint(equalToConstant: 48),
            line.leadingAnchor.constraint(equalTo: bubble.leadingAnchor, constant: 16),
            line.trailingAnchor.constraint(equalTo: bubble.trailingAnchor, constant: -16),
            line.centerYAnchor.constraint(equalTo: bubble.centerYAnchor)
        ])
        return wrapper
    }

    /// 답변 카드(왼쪽 위 모서리만 각진 흰 카드) 자리.
    private func makeSkeletonAnswer(lineWidths: [CGFloat]) -> UIView {
        let card = AppStyle.card()
        card.layer.cornerRadius = 24
        card.layer.maskedCorners = [.layerMaxXMinYCorner, .layerMinXMaxYCorner, .layerMaxXMaxYCorner]
        card.layer.borderColor = ChatDetailPalette.border.cgColor
        let lines = UIStackView(arrangedSubviews: lineWidths.map { AppSkeleton.block(width: $0, height: 14) })
        lines.axis = .vertical
        lines.alignment = .leading
        lines.spacing = 12
        lines.translatesAutoresizingMaskIntoConstraints = false
        card.addSubview(lines)
        NSLayoutConstraint.activate([
            lines.topAnchor.constraint(equalTo: card.topAnchor, constant: 18),
            lines.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 16),
            lines.trailingAnchor.constraint(lessThanOrEqualTo: card.trailingAnchor, constant: -16),
            lines.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -18)
        ])
        return card
    }
}
