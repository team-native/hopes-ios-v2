import UIKit

@MainActor
extension ChatConversationViewController {
    /// 지난 대화를 열 때, 첨부와 함께 보낸 질문 위에 보낸 첨부를 다시 보여 준다.
    /// 업로드 진행 표시는 없고, 이미지는 서버에서 원본을 받아 썸네일로 채운다.
    func addRestoredAttachments(_ attachments: [ChatMessageAttachmentDTO]) {
        let row = UIStackView()
        row.axis = .horizontal
        row.alignment = .center
        row.spacing = 8
        attachments.forEach { row.addArrangedSubview(makeRestoredAttachmentView($0)) }

        let wrapper = UIView()
        wrapper.accessibilityIdentifier = "chat-restored-attachments"
        wrapper.addSubview(row)
        row.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            row.topAnchor.constraint(equalTo: wrapper.topAnchor),
            row.trailingAnchor.constraint(equalTo: wrapper.trailingAnchor),
            row.bottomAnchor.constraint(equalTo: wrapper.bottomAnchor),
            row.leadingAnchor.constraint(greaterThanOrEqualTo: wrapper.leadingAnchor)
        ])
        messagesStack.addArrangedSubview(wrapper)
    }

    private func makeRestoredAttachmentView(_ attachment: ChatMessageAttachmentDTO) -> UIView {
        guard attachment.isImage else {
            let chip = makeSentPDFChip(attachment.fileName)
            chip.isAccessibilityElement = true
            chip.accessibilityLabel = "첨부 파일 \(attachment.fileName)"
            return chip
        }
        let thumbnail = makeSentImageThumbnail(nil)
        thumbnail.backgroundColor = AppStyle.paleBlue
        thumbnail.isAccessibilityElement = true
        thumbnail.accessibilityLabel = "첨부 이미지 \(attachment.fileName)"
        thumbnail.accessibilityIdentifier = "chat-restored-attachment-\(attachment.id)"
        let placeholder = UIImageView(image: UIImage(systemName: "photo"))
        placeholder.tintColor = AppStyle.blue
        placeholder.contentMode = .scaleAspectFit
        placeholder.translatesAutoresizingMaskIntoConstraints = false
        thumbnail.addSubview(placeholder)
        NSLayoutConstraint.activate([
            placeholder.centerXAnchor.constraint(equalTo: thumbnail.centerXAnchor),
            placeholder.centerYAnchor.constraint(equalTo: thumbnail.centerYAnchor),
            placeholder.widthAnchor.constraint(equalToConstant: 22),
            placeholder.heightAnchor.constraint(equalToConstant: 22)
        ])
        loadRestoredThumbnail(into: thumbnail, placeholder: placeholder, attachment: attachment)
        return thumbnail
    }

    private func loadRestoredThumbnail(
        into thumbnail: UIImageView, placeholder: UIView, attachment: ChatMessageAttachmentDTO
    ) {
        guard attachment.previewUrl != nil, AccessTokenStore.shared.hasToken else { return }
        Task { [weak thumbnail, weak placeholder] in
            guard let data = try? await AttachmentAPI.content(id: attachment.id),
                  let image = UIImage(data: data) else { return }
            placeholder?.removeFromSuperview()
            thumbnail?.image = image
            thumbnail?.backgroundColor = nil
        }
    }
}
