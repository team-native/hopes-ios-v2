import UIKit

@MainActor
extension ChatConversationViewController {
    func addAnswerActions() {
        let like = actionChip("좋아요", width: 73) {}
        like.accessibilityIdentifier = "answer-like"
        like.isSelected = lastAnswerLikedByMe
        Self.updateActionSelection(like)
        let chatID = conversationID
        let messageID = lastAnswerMessageID
        like.addAction(UIAction { [weak self, weak like] _ in
            guard let like else { return }
            like.isSelected.toggle()
            Self.updateActionSelection(like)
            self?.saveAnswerLike(like, chatID: chatID, messageID: messageID)
        }, for: .touchUpInside)
        let more = actionChip("더 물어보기", width: 100) { [weak self] in
            self?.inputField.becomeFirstResponder()
        }
        more.accessibilityIdentifier = "answer-follow-up"
        let share = actionChip("공유", width: 60) { [weak self] in self?.shareAnswer() }
        let trailingSpace = UIView()
        trailingSpace.setContentHuggingPriority(.defaultLow, for: .horizontal)
        let row = UIStackView(arrangedSubviews: [like, more, share, trailingSpace])
        row.axis = .horizontal
        row.spacing = 8
        row.alignment = .center
        messagesStack.addArrangedSubview(row)
    }

    /// 서버에 좋아요를 저장하고, 실패하면 버튼을 원래 상태로 되돌린다.
    /// 서버 대화가 아닌 경우(로그인 전 미리보기 등)는 화면에서만 바뀐다.
    func saveAnswerLike(_ button: UIButton, chatID: Int64?, messageID: Int64?) {
        guard let chatID, let messageID, AccessTokenStore.shared.hasToken else { return }
        let liked = button.isSelected
        Task { [weak self, weak button] in
            do {
                try await ChatAPI.setLike(chatID: chatID, messageID: messageID, liked: liked)
                if self?.lastAnswerMessageID == messageID { self?.lastAnswerLikedByMe = liked }
            } catch {
                guard let button, button.isSelected == liked else { return }
                button.isSelected = !liked
                Self.updateActionSelection(button)
                self?.presentMessage("좋아요를 저장하지 못했어요. 다시 시도해 주세요.")
            }
        }
    }

    func rememberLastAnswer(in chat: ChatDetailDTO) {
        let answer = chat.messages.sorted { $0.id < $1.id }.last { !$0.isUser }
        lastAnswerMessageID = answer?.id
        lastAnswerLikedByMe = answer?.likedByMe ?? false
    }

    static func updateActionSelection(_ button: UIButton) {
        let selected = button.isSelected
        var configuration = button.configuration ?? UIButton.Configuration.plain()
        configuration.baseForegroundColor = selected ? .white : ChatDetailPalette.ink
        configuration.background.backgroundColor = selected ? ChatDetailPalette.brand : .white
        configuration.background.strokeColor = selected ? .clear : ChatDetailPalette.border
        configuration.background.strokeWidth = selected ? 0 : 1
        button.configuration = configuration
        button.backgroundColor = selected ? ChatDetailPalette.brand : .white
        button.layer.borderWidth = selected ? 0 : 1
        button.accessibilityTraits = selected ? [.button, .selected] : [.button]
    }

    func actionChip(_ title: String, width: CGFloat, selected: Bool = false, action: @escaping () -> Void) -> UIButton {
        let button = UIButton(type: .system)
        button.setTitle(title, for: .normal)
        button.titleLabel?.font = .systemFont(ofSize: 14, weight: .medium)
        button.setTitleColor(selected ? .white : ChatDetailPalette.ink, for: .normal)
        button.backgroundColor = selected ? ChatDetailPalette.brand : .white
        button.layer.cornerRadius = 20
        button.layer.borderWidth = selected ? 0 : 1
        button.layer.borderColor = ChatDetailPalette.border.cgColor
        var configuration = UIButton.Configuration.plain()
        configuration.contentInsets = NSDirectionalEdgeInsets(top: 0, leading: 8, bottom: 0, trailing: 8)
        configuration.baseForegroundColor = selected ? .white : ChatDetailPalette.ink
        configuration.background.backgroundColor = selected ? ChatDetailPalette.brand : .white
        configuration.background.strokeColor = selected ? .clear : ChatDetailPalette.border
        configuration.background.strokeWidth = selected ? 0 : 1
        configuration.background.cornerRadius = 20
        configuration.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { incoming in
            var outgoing = incoming
            outgoing.font = .systemFont(ofSize: 14, weight: .medium)
            return outgoing
        }
        button.configuration = configuration
        button.widthAnchor.constraint(equalToConstant: width).isActive = true
        button.heightAnchor.constraint(equalToConstant: 40).isActive = true
        button.setContentHuggingPriority(.required, for: .horizontal)
        button.setContentCompressionResistancePriority(.required, for: .horizontal)
        button.addAction(UIAction { _ in action() }, for: .touchUpInside)
        return button
    }

}
