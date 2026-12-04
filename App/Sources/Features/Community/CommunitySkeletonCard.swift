import UIKit

@MainActor
extension CommunityViewController {
    static func makeSkeletonCard() -> UIView {
        let card = AppSkeleton.card()
        return AppSkeleton.markLoading(card, label: "게시글을 불러오는 중", identifier: "community-skeleton-card")
    }
}
