import InboxExperimentSupport
import RivetPRInbox
import Testing

@testable import InboxDraftBadgeVerification

@MainActor
struct InboxDraftBadgeVerificationTests {
  @Test func distinguishesReadyDraftAndUnknownFromDetailResponses() async {
    let rest = InboxDraftBadgeFixtureREST(fixture: .candidates)
    for sample in SamplePullRequest.allCases {
      let item = InboxItem(
        owner: "sample", repository: sample.rawValue, number: sample.number, title: sample.title)
      let expected: InboxDraftStatus
      switch sample {
      case .core: expected = .ready
      case .sidebar: expected = .draft
      default: expected = .unknown
      }
      #expect(await readDraftStatus(for: item, using: rest) == expected)
    }
    #expect(await rest.detailPaths == SamplePullRequest.allCases.map(\.detailPath))
  }

  @Test func keepsSameNumberRowsSeparateAndReadable() async {
    let session = InboxExperimentSession()
    let rest = await refresh(session, .candidates)
    #expect(await rest.detailPaths == SamplePullRequest.allCases.map(\.detailPath))
    #expect(session.snapshot.rows.count == SamplePullRequest.allCases.count)
    #expect(session.snapshot.rows.first?.id == "sample/core#42")
    #expect(
      session.snapshot.rows.filter { $0.contextLabel == "Draft" }.map(\.id) == ["sample/ui#42"])
    session.select("sample/wrongRepo#23")
    #expect(session.snapshot.selection == "sample/wrongRepo#23")
  }

  @Test(arguments: [InboxDraftFixture.readyAfterRefresh, .unknownAfterRefresh])
  func refreshRemovesOldBadgeAndKeepsSelectedIdentity(fixture: InboxDraftFixture) async {
    let session = InboxExperimentSession()
    await refresh(session, .candidates)
    session.select("sample/ui#42")
    #expect(session.snapshot.rows.first { $0.id == "sample/ui#42" }?.contextLabel == "Draft")

    let rest = await refresh(session, fixture)
    #expect(
      await rest.detailPaths == [SamplePullRequest.missing, .core, .sidebar].map(\.detailPath))
    #expect(
      session.snapshot.rows.map(\.id) == ["sample/missing#17", "sample/core#42", "sample/ui#42"])
    #expect(session.snapshot.selection == "sample/ui#42")
    #expect(session.snapshot.rows.last?.contextLabel == nil)
  }

  @Test func candidateFailureLeavesPreviousSnapshotAndMakesNoDetailRequests() async {
    let session = InboxExperimentSession()
    let firstFailure = await refresh(session, .searchFailure)
    #expect(session.snapshot.status == .unavailable)
    #expect(await firstFailure.detailPaths.isEmpty)

    await refresh(session, .candidates)
    session.select("sample/ui#42")
    let previous = session.snapshot
    let refreshFailure = await refresh(session, .searchFailure)
    #expect(await refreshFailure.detailPaths.isEmpty)
    #expect(session.snapshot.status == .stale)
    #expect(session.snapshot.rows == previous.rows)
    #expect(session.snapshot.selection == previous.selection)
  }

  @discardableResult
  private func refresh(
    _ session: InboxExperimentSession, _ fixture: InboxDraftFixture
  ) async -> InboxDraftBadgeFixtureREST {
    let rest = InboxDraftBadgeFixtureREST(fixture: fixture)
    await session.refresh { await loadInboxDraftBadges(using: rest) }
    return rest
  }
}
