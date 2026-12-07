import UIKit

@MainActor
extension PasswordResetViewController {
    func render() {
        contentStack.arrangedSubviews.forEach { contentStack.removeArrangedSubview($0); $0.removeFromSuperview() }
        isActionButtonInline = false
        completionContentView?.removeFromSuperview()
        completionContentView = nil
        switch step {
        case .email, .unregistered:
            renderEmailStep()
        case .verification:
            renderVerificationStep()
        case .newPassword:
            renderNewPasswordStep()
        case .complete:
            renderCompleteStep()
        }
        let shouldInlineActionButton = keyboardIsVisible && (step == .email || step == .verification)
        setActionButtonInline(shouldInlineActionButton)
        backButton.isHidden = step == .complete
        titleLabel.isHidden = step == .complete
        updateActionButton()
        scrollView.setContentOffset(.zero, animated: false)
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            switch self.step {
            case .email: self.emailField.becomeFirstResponder()
            case .verification: self.codeField.becomeFirstResponder()
            case .unregistered, .newPassword, .complete: break
            }
        }
    }

    func renderEmailStep() {
        addStepper(current: 0)
        addHeading(lines: ["가입한 학교 이메일을", "입력해 주세요"], accent: "학교 이메일")
        addField(label: "학교 이메일", field: emailField, error: emailError)
        addSpacer(14)
    }

    func renderVerificationStep() {
        addStepper(current: 1)
        addHeading(lines: ["메일로 받은", "인증번호를 입력해 주세요"], accent: "인증번호")
        addEmailSummary()
        addSpacer(14)
        contentStack.addArrangedSubview(makeCodeInputGroup())
        if let codeError {
            addSpacer(6)
            addInlineError(codeError)
        }
        addSpacer(14)

        let timerRow = UIStackView()
        timerRow.axis = .horizontal
        timerRow.alignment = .center
        timerRow.spacing = 6
        timerLabel.text = formattedCountdown
        let timerIcon = UIImageView(image: UIImage(named: "PasswordResetClock")?.withRenderingMode(.alwaysTemplate))
        timerIcon.tintColor = countdown == 0 ? Palette.error : Palette.blue
        timerLabel.textColor = countdown == 0 ? Palette.error : Palette.blue
        timerIcon.translatesAutoresizingMaskIntoConstraints = false
        timerIcon.widthAnchor.constraint(equalToConstant: 14).isActive = true
        timerIcon.heightAnchor.constraint(equalToConstant: 14).isActive = true
        timerRow.addArrangedSubview(timerIcon)
        timerRow.addArrangedSubview(timerLabel)
        timerRow.addArrangedSubview(UIView())
        let resend = UIButton(type: .system)
        resend.setTitle("인증번호 다시 받기", for: .normal)
        resend.setTitleColor(Palette.muted, for: .normal)
        resend.titleLabel?.font = .systemFont(ofSize: 14, weight: .medium)
        resend.addTarget(self, action: #selector(resendCode), for: .touchUpInside)
        timerRow.addArrangedSubview(resend)
        contentStack.addArrangedSubview(timerRow)
        timerRow.translatesAutoresizingMaskIntoConstraints = false
        timerRow.heightAnchor.constraint(equalToConstant: 20).isActive = true
        addSpacer(14)
    }

    func makeCodeInputGroup() -> UIStackView {
        let codeLabel = makeLabel("인증번호 6자리", size: 14, weight: .medium, color: Palette.muted)
        codeLabel.heightAnchor.constraint(equalToConstant: 20).isActive = true
        codeDigits.arrangedSubviews.forEach { codeDigits.removeArrangedSubview($0); $0.removeFromSuperview() }
        for index in 0..<6 {
            let box = UIView()
            box.backgroundColor = .white
            box.layer.cornerRadius = 16
            box.layer.borderWidth = 1
            box.layer.borderColor = codeError == nil ? Palette.fieldLine.cgColor : Palette.error.cgColor
            let digit = makeLabel(character(at: index), size: 22, weight: .bold, color: Palette.ink)
            digit.attributedText = NSAttributedString(string: character(at: index), attributes: [
                .font: UIFont.systemFont(ofSize: 22, weight: .bold),
                .foregroundColor: Palette.ink,
                .kern: -0.3
            ])
            digit.textAlignment = .center
            digit.translatesAutoresizingMaskIntoConstraints = false
            box.addSubview(digit)
            NSLayoutConstraint.activate([
                digit.centerXAnchor.constraint(equalTo: box.centerXAnchor),
                digit.centerYAnchor.constraint(equalTo: box.centerYAnchor)
            ])
            codeDigits.addArrangedSubview(box)
        }
        codeDigits.bringSubviewToFront(codeField) // 새 칸이 숨은 입력창을 덮지 않게
        let codeGroup = UIStackView(arrangedSubviews: [codeLabel, codeDigits])
        codeGroup.axis = .vertical
        codeGroup.spacing = 8
        codeDigits.translatesAutoresizingMaskIntoConstraints = false
        codeDigits.heightAnchor.constraint(equalToConstant: 56).isActive = true
        return codeGroup
    }

    func renderNewPasswordStep() {
        addStepper(current: 2)
        addHeading(lines: ["새 비밀번호를", "만들어 주세요"], accent: "새 비밀번호",
                   subtitle: "이전에 쓰던 비밀번호와 다르게 만들어 주세요.")
        addField(label: "새 비밀번호", field: newPasswordField, error: passwordError)
        addSpacer(14)
        addPasswordRequirements()
        addField(label: "새 비밀번호 확인", field: confirmPasswordField, error: confirmError)
        addSpacer(28)
    }

    func renderCompleteStep() {
        let content = UIStackView()
        content.axis = .vertical
        content.alignment = .center
        content.spacing = 12
        let iconContainer = makeCompletionLockIcon()
        content.addArrangedSubview(iconContainer)
        let title = makeLabel("비밀번호를 바꿨어요", size: 22, weight: .bold, color: Palette.ink, alignment: .center)
        let titleText = NSMutableAttributedString(string: "비밀번호를 바꿨어요", attributes: [
            .font: UIFont.systemFont(ofSize: 22, weight: .bold),
            .foregroundColor: Palette.ink,
            .kern: -0.3
        ])
        titleText.addAttribute(.foregroundColor, value: Palette.blue,
                               range: NSRange(location: 0, length: ("비밀번호" as NSString).length))
        let titleParagraph = NSMutableParagraphStyle()
        titleParagraph.minimumLineHeight = 30
        titleParagraph.maximumLineHeight = 30
        titleText.addAttribute(.paragraphStyle, value: titleParagraph,
                               range: NSRange(location: 0, length: titleText.length))
        title.attributedText = titleText
        content.addArrangedSubview(title)
        content.addArrangedSubview(makeLabel("새 비밀번호로 다시 로그인해 주세요.", size: 14, weight: .medium,
                                              color: Palette.muted, alignment: .center))
        content.translatesAutoresizingMaskIntoConstraints = false
        scrollView.addSubview(content)
        completionContentView = content
        let centerGuide = UILayoutGuide()
        view.addLayoutGuide(centerGuide)
        NSLayoutConstraint.activate([
            centerGuide.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            centerGuide.bottomAnchor.constraint(equalTo: actionButton.topAnchor),
            content.centerXAnchor.constraint(equalTo: scrollView.frameLayoutGuide.centerXAnchor),
            content.centerYAnchor.constraint(equalTo: centerGuide.centerYAnchor)
        ])
    }

    private func makeCompletionLockIcon() -> UIView {
        let iconContainer = UIView()
        iconContainer.backgroundColor = .white
        iconContainer.layer.cornerRadius = 44
        iconContainer.layer.borderWidth = 1
        iconContainer.layer.borderColor = Palette.fieldLine.cgColor
        iconContainer.layer.shadowColor = UIColor(red: 26 / 255, green: 64 / 255, blue: 128 / 255, alpha: 1).cgColor
        iconContainer.layer.shadowOpacity = 0.13
        iconContainer.layer.shadowOffset = CGSize(width: 0, height: 8)
        iconContainer.layer.shadowRadius = 14
        let lock = UIImageView(image: UIImage(named: "PasswordResetLock"))
        lock.contentMode = .center
        lock.translatesAutoresizingMaskIntoConstraints = false
        iconContainer.addSubview(lock)
        NSLayoutConstraint.activate([
            iconContainer.widthAnchor.constraint(equalToConstant: 88),
            iconContainer.heightAnchor.constraint(equalToConstant: 88),
            lock.centerXAnchor.constraint(equalTo: iconContainer.centerXAnchor),
            lock.centerYAnchor.constraint(equalTo: iconContainer.centerYAnchor),
            lock.widthAnchor.constraint(equalToConstant: 38),
            lock.heightAnchor.constraint(equalToConstant: 38)
        ])
        return iconContainer
    }

    func addStepper(current: Int) {
        let wrapper = UIStackView()
        wrapper.axis = .vertical
        wrapper.spacing = 8
        let bars = UIStackView()
        bars.axis = .horizontal
        bars.spacing = 6
        bars.distribution = .fillEqually
        for index in 0..<3 {
            let bar = UIView()
            bar.backgroundColor = index <= current ? Palette.blue : Palette.fieldLine
            bar.layer.cornerRadius = 2
            bar.heightAnchor.constraint(equalToConstant: 4).isActive = true
            bars.addArrangedSubview(bar)
        }
        wrapper.addArrangedSubview(bars)
        let stepTitle = ["1 / 3 · 이메일 인증", "2 / 3 · 인증번호 확인", "3 / 3 · 새 비밀번호"][current]
        wrapper.addArrangedSubview(makeLabel(stepTitle, size: 12, color: Palette.blue))
        addSpacer(8)
        contentStack.addArrangedSubview(wrapper)
        wrapper.translatesAutoresizingMaskIntoConstraints = false
        wrapper.heightAnchor.constraint(equalToConstant: 28).isActive = true
        addSpacer(14)
    }

    func addHeading(lines: [String], accent: String? = nil, subtitle: String? = nil) {
        let stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = subtitle == nil ? 6 : 14
        let heading = makeLabel(lines.joined(separator: "\n"), size: 22, weight: .bold, color: Palette.ink)
        let attributed = NSMutableAttributedString(string: lines.joined(separator: "\n"), attributes: [
            .font: UIFont.systemFont(ofSize: 22, weight: .bold),
            .foregroundColor: Palette.ink,
            .kern: -0.3
        ])
        let paragraph = NSMutableParagraphStyle()
        paragraph.minimumLineHeight = 30
        paragraph.maximumLineHeight = 30
        attributed.addAttribute(.paragraphStyle, value: paragraph,
                                range: NSRange(location: 0, length: attributed.length))
        if let accent, let accentRange = attributed.string.range(of: accent) {
            attributed.addAttribute(.foregroundColor, value: Palette.blue,
                                    range: NSRange(accentRange, in: attributed.string))
        }
        heading.attributedText = attributed
        stack.addArrangedSubview(heading)
        if let subtitle {
            let subtitleLabel = makeLabel(subtitle, size: 14, weight: .medium, color: Palette.muted)
            subtitleLabel.heightAnchor.constraint(equalToConstant: 20).isActive = true
            stack.addArrangedSubview(subtitleLabel)
        }
        contentStack.addArrangedSubview(stack)
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSpacer(14)
    }

    func addField(label: String, field: UITextField, error: String? = nil, visibility: Bool = false) {
        let group = UIStackView()
        group.axis = .vertical
        group.spacing = 6
        let fieldLabel = makeLabel(label, size: 14, weight: .medium, color: Palette.muted)
        fieldLabel.heightAnchor.constraint(equalToConstant: 20).isActive = true
        group.addArrangedSubview(fieldLabel)
        field.layer.borderWidth = error == nil ? 1 : 1.5
        field.layer.borderColor = (error == nil ? Palette.fieldLine : Palette.error).cgColor
        if visibility {
            var eyeConfig = UIButton.Configuration.plain()
            eyeConfig.contentInsets = NSDirectionalEdgeInsets(top: 0, leading: 8, bottom: 0, trailing: 16)
            let eye = UIButton(configuration: eyeConfig)
            let eyeImage = field.isSecureTextEntry
                ? UIImage(named: "SignupPasswordEye")
                : UIImage(systemName: "eye.slash")
            eye.setImage(eyeImage, for: .normal)
            eye.tintColor = Palette.muted
            eye.frame = CGRect(x: 0, y: 0, width: 42, height: 44)
            eye.addAction(UIAction { [weak field] _ in
                field?.isSecureTextEntry.toggle()
                (field?.rightView as? UIButton)?.setImage(
                    field?.isSecureTextEntry == true
                        ? UIImage(named: "SignupPasswordEye")
                        : UIImage(systemName: "eye.slash"),
                    for: .normal
                )
            }, for: .touchUpInside)
            field.rightView = eye
            field.rightViewMode = .always
        }
        group.addArrangedSubview(field)
        fieldErrorRows[ObjectIdentifier(field)] = nil
        if let error {
            let errorRow = makeInlineError(error)
            group.addArrangedSubview(errorRow)
            fieldErrorRows[ObjectIdentifier(field)] = errorRow
        }
        contentStack.addArrangedSubview(group)
        group.translatesAutoresizingMaskIntoConstraints = false
    }

    func addPasswordRequirements() {
        let stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = 6
        for _ in 0..<3 {
            let row = UIStackView()
            row.axis = .horizontal
            row.alignment = .center
            row.spacing = 6
            let icon = UIImageView()
            icon.widthAnchor.constraint(equalToConstant: 14).isActive = true
            icon.heightAnchor.constraint(equalToConstant: 14).isActive = true
            row.addArrangedSubview(icon)
            row.addArrangedSubview(makeLabel("", size: 12, color: Palette.muted))
            stack.addArrangedSubview(row)
        }
        passwordRequirementsStack = stack
        updatePasswordRequirementRows()
        contentStack.addArrangedSubview(stack)
        stack.translatesAutoresizingMaskIntoConstraints = false
        stack.heightAnchor.constraint(equalToConstant: 60).isActive = true
        addSpacer(14)
    }

    func addEmailSummary() {
        let section = UIStackView()
        section.axis = .vertical
        section.spacing = 6
        let emailLabel = makeLabel("학교 이메일", size: 14, weight: .medium, color: Palette.muted)
        emailLabel.heightAnchor.constraint(equalToConstant: 20).isActive = true
        section.addArrangedSubview(emailLabel)

        let row = UIStackView()
        row.axis = .horizontal
        row.alignment = .center
        row.spacing = 8
        row.backgroundColor = Palette.softSurface
        row.layer.cornerRadius = 16
        row.layer.borderWidth = 1
        row.layer.borderColor = Palette.fieldLine.cgColor
        row.isLayoutMarginsRelativeArrangement = true
        row.directionalLayoutMargins = NSDirectionalEdgeInsets(top: 0, leading: 16, bottom: 0, trailing: 16)
        row.addArrangedSubview(makeLabel(email, size: 15, color: Palette.ink))
        row.addArrangedSubview(UIView())
        let change = UIButton(type: .system)
        change.setTitle("변경", for: .normal)
        change.setTitleColor(Palette.blue, for: .normal)
        change.titleLabel?.font = .systemFont(ofSize: 14, weight: .medium)
        change.addTarget(self, action: #selector(changeEmail), for: .touchUpInside)
        row.addArrangedSubview(change)
        section.addArrangedSubview(row)
        row.heightAnchor.constraint(equalToConstant: 54).isActive = true
        section.translatesAutoresizingMaskIntoConstraints = false
        row.translatesAutoresizingMaskIntoConstraints = false
        contentStack.addArrangedSubview(section)
    }

    func makeInlineError(_ text: String) -> UIStackView {
        let row = UIStackView()
        row.axis = .horizontal
        row.alignment = .center
        row.spacing = 4
        let icon = UIImageView(image: UIImage(named: "SignupInlineAlert"))
        icon.widthAnchor.constraint(equalToConstant: 14).isActive = true
        icon.heightAnchor.constraint(equalToConstant: 14).isActive = true
        row.addArrangedSubview(icon)
        row.addArrangedSubview(makeLabel(text, size: 12, color: Palette.error))
        row.heightAnchor.constraint(greaterThanOrEqualToConstant: 16).isActive = true
        return row
    }

    func addInlineError(_ text: String) {
        let row = makeInlineError(text)
        contentStack.addArrangedSubview(row)
    }

    func makeLabel(
        _ text: String,
        size: CGFloat,
        weight: UIFont.Weight = .regular,
        color: UIColor,
        alignment: NSTextAlignment = .left
    ) -> UILabel {
        let label = UILabel()
        label.text = text
        label.font = .systemFont(ofSize: size, weight: weight)
        label.textColor = color
        label.textAlignment = alignment
        label.numberOfLines = 0
        return label
    }

    func addSpacer(_ height: CGFloat) {
        let spacer = UIView()
        spacer.heightAnchor.constraint(equalToConstant: height).isActive = true
        contentStack.addArrangedSubview(spacer)
    }

    var formattedCountdown: String {
        String(format: "%02d:%02d", countdown / 60, countdown % 60)
    }

    func character(at index: Int) -> String {
        let digits = Array(codeField.text ?? "")
        return digits.indices.contains(index) ? String(digits[index]) : ""
    }

    var passwordRequirementsMet: Bool {
        let value = newPasswordField.text ?? ""
        return value.count >= 8
            && value.rangeOfCharacter(from: .letters) != nil
            && value.rangeOfCharacter(from: .decimalDigits) != nil
            && value.rangeOfCharacter(from: CharacterSet.punctuationCharacters.union(.symbols)) != nil
    }
}
