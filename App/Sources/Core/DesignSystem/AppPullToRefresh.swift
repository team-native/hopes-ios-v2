import UIKit

@MainActor
extension AppPageViewController {
    /// 로그인 상태의 서버 목록 화면에 당겨서 새로고침을 붙인다. 비로그인 미리보기에는 붙이지 않는다.
    /// `refresh`가 끝나면 새로고침 표시를 닫는다.
    @discardableResult
    func installPullToRefresh(
        enabled: Bool = AccessTokenStore.shared.hasToken,
        _ refresh: @escaping @MainActor () async -> Void
    ) -> UIRefreshControl? {
        guard enabled else { return nil }
        let control = UIRefreshControl()
        control.tintColor = AppStyle.blue
        control.accessibilityIdentifier = "pull-to-refresh"
        control.addAction(UIAction { [weak control] _ in
            Task { @MainActor in
                await refresh()
                control?.endRefreshing()
            }
        }, for: .valueChanged)
        scrollView.alwaysBounceVertical = true
        scrollView.refreshControl = control
        return control
    }
}
