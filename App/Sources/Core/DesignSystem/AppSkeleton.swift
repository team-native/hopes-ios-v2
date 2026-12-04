import UIKit

/// 서버 응답을 기다리는 동안 실제 레이아웃 자리에 보여 주는 shimmer placeholder 블록.
/// 동작 줄이기(Reduce Motion)가 켜져 있으면 애니메이션 없이 정적인 회색 블록으로 보인다.
@MainActor
final class SkeletonBlockView: UIView {
    static let shimmerKey = "app.skeleton.shimmer"
    static let baseColor = UIColor(red: 237 / 255, green: 241 / 255, blue: 247 / 255, alpha: 1)
    static let highlightColor = UIColor(red: 248 / 255, green: 250 / 255, blue: 253 / 255, alpha: 1)

    private let shimmerLayer = CAGradientLayer()

    var isShimmering: Bool { shimmerLayer.animation(forKey: Self.shimmerKey) != nil }

    init(width: CGFloat?, height: CGFloat, radius: CGFloat? = nil) {
        super.init(frame: .zero)
        translatesAutoresizingMaskIntoConstraints = false
        backgroundColor = Self.baseColor
        layer.cornerRadius = radius ?? height / 2
        clipsToBounds = true
        isAccessibilityElement = false

        shimmerLayer.colors = [Self.baseColor, Self.highlightColor, Self.baseColor].map(\.cgColor)
        shimmerLayer.locations = [0, 0.5, 1]
        shimmerLayer.startPoint = CGPoint(x: 0, y: 0.5)
        shimmerLayer.endPoint = CGPoint(x: 1, y: 0.5)
        layer.addSublayer(shimmerLayer)

        if let width {
            let widthConstraint = widthAnchor.constraint(equalToConstant: width)
            // 작은 화면에서는 카드 폭을 넘지 않도록 줄어들 수 있게 둔다.
            widthConstraint.priority = .required - 1
            widthConstraint.isActive = true
        }
        heightAnchor.constraint(equalToConstant: height).isActive = true

        NotificationCenter.default.addObserver(self, selector: #selector(reduceMotionDidChange),
            name: UIAccessibility.reduceMotionStatusDidChangeNotification, object: nil)
        updateShimmer()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        shimmerLayer.frame = bounds
        CATransaction.commit()
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        if window != nil { updateShimmer() }
    }

    @objc private func reduceMotionDidChange() {
        updateShimmer()
    }

    private func updateShimmer() {
        guard AppLoadingMotion.isEnabled else {
            shimmerLayer.removeAnimation(forKey: Self.shimmerKey)
            shimmerLayer.isHidden = true
            return
        }
        shimmerLayer.isHidden = false
        guard !isShimmering else { return }
        let animation = CABasicAnimation(keyPath: "locations")
        animation.fromValue = [-1.0, -0.5, 0.0]
        animation.toValue = [1.0, 1.5, 2.0]
        animation.duration = 1.4
        animation.repeatCount = .infinity
        animation.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        animation.isRemovedOnCompletion = false
        shimmerLayer.add(animation, forKey: Self.shimmerKey)
    }
}

/// Figma `Skeleton/Card`·`Skeleton/List Row` 컴포넌트를 코드로 옮긴 공용 스켈레톤 모음.
@MainActor
enum AppSkeleton {
    static func block(width: CGFloat?, height: CGFloat, radius: CGFloat? = nil) -> SkeletonBlockView {
        SkeletonBlockView(width: width, height: height, radius: radius)
    }

    /// Figma `Skeleton/List Row` (아이콘 36 + 두 줄, 높이 60).
    static func listRow() -> UIStackView {
        let lines = UIStackView(arrangedSubviews: [
            block(width: 220, height: 12, radius: 6),
            block(width: 140, height: 10, radius: 5)
        ])
        lines.axis = .vertical
        lines.alignment = .leading
        lines.spacing = 8
        let row = UIStackView(arrangedSubviews: [block(width: 36, height: 36, radius: 12), lines])
        row.axis = .horizontal
        row.alignment = .center
        row.spacing = 12
        row.heightAnchor.constraint(equalToConstant: 60).isActive = true
        return row
    }

    /// 아이콘 없는 텍스트 행(제목 한 줄 + 보조 줄). 기록 목록처럼 아이콘이 없는 리스트에 쓴다.
    static func textRow(titleWidth: CGFloat = 220, detailWidth: CGFloat = 96) -> UIStackView {
        let row = UIStackView(arrangedSubviews: [
            block(width: titleWidth, height: 14, radius: 7),
            block(width: detailWidth, height: 10, radius: 5)
        ])
        row.axis = .vertical
        row.alignment = .leading
        row.spacing = 8
        row.isLayoutMarginsRelativeArrangement = true
        row.directionalLayoutMargins = NSDirectionalEdgeInsets(top: 13, leading: 0, bottom: 13, trailing: 0)
        return row
    }

    /// Figma `Skeleton/Card`의 내용(배지 + 제목 + 본문 두 줄, 여백 16).
    static func cardContent() -> UIStackView {
        let stack = UIStackView(arrangedSubviews: [
            block(width: 48, height: 20, radius: 10),
            block(width: 240, height: 14, radius: 7),
            block(width: 300, height: 12, radius: 6),
            block(width: 200, height: 12, radius: 6)
        ])
        stack.axis = .vertical
        stack.alignment = .leading
        stack.spacing = 10
        stack.isLayoutMarginsRelativeArrangement = true
        stack.directionalLayoutMargins = NSDirectionalEdgeInsets(top: 16, leading: 16, bottom: 16, trailing: 16)
        return stack
    }

    /// 흰 배경 카드에 `cardContent()`를 담은 Figma `Skeleton/Card` (높이 120).
    static func card(cornerRadius: CGFloat = 22) -> UIStackView {
        let stack = cardContent()
        stack.backgroundColor = .white
        stack.layer.cornerRadius = cornerRadius
        return stack
    }

    /// 스켈레톤 묶음을 VoiceOver에서 하나의 "불러오는 중" 요소로 읽히게 한다.
    @discardableResult
    static func markLoading<View: UIView>(_ view: View, label: String, identifier: String? = nil) -> View {
        view.isAccessibilityElement = true
        view.accessibilityLabel = label
        view.accessibilityTraits = [.staticText, .updatesFrequently]
        if let identifier { view.accessibilityIdentifier = identifier }
        return view
    }

    /// 스켈레톤이 실제 내용으로 바뀔 때 짧게 cross-dissolve 한다.
    static func reveal(in view: UIView?, changes: @escaping () -> Void) {
        guard let view, view.window != nil else { changes(); return }
        UIView.transition(with: view, duration: 0.25, options: [.transitionCrossDissolve, .allowUserInteraction],
            animations: changes)
    }

    /// 뷰 안의 모든 스켈레톤 블록(테스트·검증용).
    static func blocks(in view: UIView) -> [SkeletonBlockView] {
        view.subviews.flatMap { subview -> [SkeletonBlockView] in
            if let block = subview as? SkeletonBlockView { return [block] }
            return blocks(in: subview)
        }
    }
}
