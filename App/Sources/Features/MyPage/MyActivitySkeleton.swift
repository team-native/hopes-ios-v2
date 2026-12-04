import UIKit

@MainActor
extension MyActivityViewController {
    /// 첫 서버 응답 전에는 빈 상태 대신 카드 스켈레톤을 보여 준다.
    static var needsInitialSkeleton: Bool {
        ProcessInfo.processInfo.arguments.contains("--my-activity-loading")
            || (CommunityPostStore.shared.isServerBacked && !CommunityPostStore.shared.hasLoadedFromServer)
    }

    func addLoadingSkeletons() {
        for _ in 0..<3 {
            itemsStack.addArrangedSubview(AppSkeleton.markLoading(AppSkeleton.card(cornerRadius: 24),
                label: selectedTab == 0 ? "작성한 글을 불러오는 중" : "작성한 댓글을 불러오는 중",
                identifier: "my-activity-skeleton"))
        }
    }

    func refreshFromServer() {
        guard CommunityPostStore.shared.isServerBacked,
              !ProcessInfo.processInfo.arguments.contains("--my-activity-loading") else { return }
        Task { [weak self] in
            try? await CommunityPostStore.shared.refresh()
            guard let self else { return }
            let wasAwaiting = self.isAwaitingFirstLoad
            self.isAwaitingFirstLoad = false
            if wasAwaiting {
                AppSkeleton.reveal(in: self.itemsStack) { self.renderItems() }
            } else {
                self.renderItems()
            }
        }
    }
}
