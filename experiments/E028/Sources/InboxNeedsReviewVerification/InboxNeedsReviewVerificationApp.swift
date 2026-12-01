import SwiftUI

@main
struct InboxNeedsReviewVerificationApp: App {
  var body: some Scene {
    Window("PR Inbox · Needs Review 驗證", id: "inbox-needs-review") {
      InboxNeedsReviewWorkspace()
        .frame(minWidth: 420, minHeight: 390)
    }
    .defaultSize(width: 940, height: 560)
    .windowResizability(.contentMinSize)
  }
}
