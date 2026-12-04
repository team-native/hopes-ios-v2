import UIKit

@MainActor
extension HistoryViewController {
    /// 첫 목록 응답 전, 검색창·"지난 7일" 구역·대화 카드 자리에 스켈레톤을 보여 준다.
    func addConversationsSkeleton() {
        let search = UIView()
        search.backgroundColor = .white
        search.layer.cornerRadius = 24
        search.layer.borderWidth = 1
        search.layer.borderColor = UIColor(red: 0.92, green: 0.95, blue: 0.98, alpha: 1).cgColor
        search.heightAnchor.constraint(equalToConstant: 50).isActive = true
        let searchBar = AppSkeleton.block(width: 160, height: 14, radius: 7)
        search.addSubview(searchBar)
        NSLayoutConstraint.activate([
            searchBar.leadingAnchor.constraint(equalTo: search.leadingAnchor, constant: 18),
            searchBar.centerYAnchor.constraint(equalTo: search.centerYAnchor)
        ])

        let card = makeSkeletonConversationCard()

        let sectionHeading = UIStackView(arrangedSubviews: [AppSkeleton.block(width: 56, height: 14), UIView()])
        sectionHeading.alignment = .center
        sectionHeading.heightAnchor.constraint(equalToConstant: 20).isActive = true

        let skeleton = UIStackView(arrangedSubviews: [search, sectionHeading, card])
        skeleton.axis = .vertical
        skeleton.spacing = 16
        AppSkeleton.markLoading(skeleton, label: "지난 대화를 불러오는 중", identifier: "history-skeleton")
        contentStack.addArrangedSubview(skeleton)
        let spacer = UIView()
        spacer.setContentHuggingPriority(UILayoutPriority(1), for: .vertical)
        contentStack.addArrangedSubview(spacer)
    }

    private func makeSkeletonConversationCard() -> UIView {
        let rows = UIStackView()
        rows.axis = .vertical
        for (index, width) in [220, 168, 236, 188, 150].enumerated() {
            if index > 0 {
                let divider = UIView()
                divider.backgroundColor = UIColor(red: 0.90, green: 0.93, blue: 0.97, alpha: 1)
                divider.heightAnchor.constraint(equalToConstant: 1).isActive = true
                rows.addArrangedSubview(divider)
            }
            let line = UIStackView(arrangedSubviews: [AppSkeleton.block(width: CGFloat(width), height: 14), UIView()])
            line.alignment = .center
            line.heightAnchor.constraint(equalToConstant: 48).isActive = true
            rows.addArrangedSubview(line)
        }
        let card = UIView()
        card.backgroundColor = .white
        card.layer.cornerRadius = 24
        card.layer.borderWidth = 1
        card.layer.borderColor = UIColor(red: 0.92, green: 0.95, blue: 0.98, alpha: 1).cgColor
        card.layer.shadowColor = AppStyle.blue.withAlphaComponent(0.06).cgColor
        card.layer.shadowOpacity = 1
        card.layer.shadowRadius = 12
        card.layer.shadowOffset = CGSize(width: 0, height: 4)
        rows.translatesAutoresizingMaskIntoConstraints = false
        card.addSubview(rows)
        NSLayoutConstraint.activate([
            rows.topAnchor.constraint(equalTo: card.topAnchor, constant: 15),
            rows.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 18),
            rows.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -18),
            rows.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -15)
        ])
        return card
    }
}
