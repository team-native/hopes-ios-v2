import XCTest
@testable import Hopes

@MainActor
final class PrivacyPolicyLinkTests: XCTestCase {
    func testPrivacyPolicyOpensServerDocumentOverHTTPS() {
        let url = SettingsViewController.privacyPolicyURL
        XCTAssertEqual(url.scheme, "https")
        XCTAssertEqual(url.host, APIClient.productionBaseURL.host)
        XCTAssertEqual(url.path, "/api/privacy/policy")
    }
}
