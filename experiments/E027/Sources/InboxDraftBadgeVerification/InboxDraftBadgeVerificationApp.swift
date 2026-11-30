import InboxExperimentSupport
import RivetPresentation
import SwiftUI

@main
struct InboxDraftBadgeVerificationApp: App {
  var body: some Scene {
    Window("PR Inbox · Draft 徽章驗證", id: "inbox-draft-badge") {
      InboxDraftBadgeVerificationView()
        .frame(minWidth: 420, minHeight: 390)
    }
    .defaultSize(width: 940, height: 560)
    .windowResizability(.contentMinSize)
  }
}

@MainActor
private struct InboxDraftBadgeVerificationView: View {
  @State private var session = InboxExperimentSession()
  @State private var fixture: InboxDraftFixture = .candidates

  var body: some View {
    InboxExperimentWorkspace(
      header: InboxHeaderPresentation(
        title: "PR Inbox", subtitle: "挑選你開啟、待自查的 Pull Request"),
      session: session,
      load: load
    ) {
      Picker("受控情境", selection: $fixture) {
        ForEach(InboxDraftFixture.allCases) { scenario in
          Text(scenario.label).tag(scenario)
        }
      }
      .pickerStyle(.menu)
      .disabled(session.snapshot.status == .loading)
      .accessibilityIdentifier("e027-fixture")
    } notice: {
      EmptyView()
    } rows: { items, selection, focus in
      InboxDraftBadgeList(items: items, selection: selection, focus: focus)
    }
  }

  private func load() async -> InboxExperimentSession.LoadResult {
    await loadInboxDraftBadges(using: InboxDraftBadgeFixtureREST(fixture: fixture))
  }
}
