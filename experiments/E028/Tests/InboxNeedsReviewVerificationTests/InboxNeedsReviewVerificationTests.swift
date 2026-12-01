import Foundation
import InboxExperimentSupport
import RivetPresentation
import Testing

@testable import InboxNeedsReviewVerification

@MainActor
struct InboxNeedsReviewVerificationTests {
  private let directIDs = ["alice/core#42", "bob/ui#42", "sample/docs#7"]
  private let selfReviewIDs = ["rivet-viewer/work#8", "sample/self#11"]

  @Test func directQueryShowsOnlyMatchingOpenPullRequests() async {
    let rest = InboxNeedsReviewFixtureREST()
    let session = InboxExperimentSession()
    await session.refresh { await loadInbox(.needsReview, using: rest) }

    let requests = await rest.requests
    #expect(requests.map(\.path) == ["/search/issues"])
    #expect(queryValue(in: requests.first, named: "q") == "is:pr is:open user-review-requested:@me")
    #expect(queryValue(in: requests.first, named: "per_page") == "100")
    #expect(session.snapshot.rows.map(\.id) == directIDs)
    #expect(
      session.snapshot.rows.map(\.repositoryLabel) == ["alice/core", "bob/ui", "sample/docs"])
    #expect(session.snapshot.rows.map(\.numberLabel) == ["#42", "#42", "#7"])
    #expect(session.snapshot.rows.map(\.title) == ["更新查詢索引", "調整原生側欄", "補上驗收說明"])
    #expect(session.snapshot.selection == directIDs.first)
  }

  @Test func selfReviewUsesCurrentAuthorAndIncludesOpenDraft() async {
    let rest = InboxNeedsReviewFixtureREST()
    let session = InboxExperimentSession()
    await session.refresh { await loadInbox(.selfReview, using: rest) }

    let requests = await rest.requests
    #expect(requests.map(\.path) == ["/user", "/search/issues"])
    #expect(queryValue(in: requests.last, named: "q") == "is:pr is:open author:rivet-viewer")
    #expect(session.snapshot.rows.map(\.id) == selfReviewIDs)
  }

  @Test func completePagesPublishTogetherAndWithdrawalFallsBackToFirstRow() async {
    let session = InboxExperimentSession()
    await session.refresh { await loadInbox(.needsReview, using: InboxNeedsReviewFixtureREST()) }
    session.select("bob/ui#42")

    let gate = RefreshGate()
    let rest = InboxNeedsReviewFixtureREST(
      scenario: .reordered, onSecondPage: { await gate.pause() })
    let pending = Task { await session.refresh { await loadInbox(.needsReview, using: rest) } }
    await gate.waitForArrival()
    let requests = await rest.requests
    #expect(requests.count == 2)
    #expect(queryValue(in: requests.last, named: "page") == "2")
    #expect(session.snapshot.rows.map(\.id) == directIDs)
    #expect(session.snapshot.selection == "bob/ui#42")
    #expect(session.snapshot.status == .loading)
    gate.resume()
    await pending.value

    #expect(session.snapshot.rows.map(\.id) == ["sample/docs#7", "alice/core#42", "bob/ui#42"])
    #expect(session.snapshot.selection == "bob/ui#42")
    await session.refresh {
      await loadInbox(.needsReview, using: InboxNeedsReviewFixtureREST(scenario: .withdrawn))
    }
    #expect(session.snapshot.rows.map(\.id) == ["alice/core#42", "sample/docs#7"])
    #expect(session.snapshot.selection == "alice/core#42")
  }

  @Test func successfulEmptyClearsRowsAndSelection() async {
    let session = InboxExperimentSession()
    await session.refresh { await loadInbox(.needsReview, using: InboxNeedsReviewFixtureREST()) }
    await session.refresh {
      await loadInbox(.needsReview, using: InboxNeedsReviewFixtureREST(scenario: .empty))
    }
    #expect(session.snapshot.rows.isEmpty)
    #expect(session.snapshot.selection == nil)
    #expect(session.snapshot.status == .empty)
  }

  @Test(arguments: [NeedsReviewScenario.failure, .pageFailure, .incomplete])
  func failedLoadNeedsItsOwnCompleteSnapshot(scenario: NeedsReviewScenario) async {
    let session = InboxExperimentSession()
    let rest = InboxNeedsReviewFixtureREST(scenario: scenario)
    await session.refresh { await loadInbox(.needsReview, using: rest) }
    #expect(session.snapshot.rows.isEmpty)
    #expect(session.snapshot.selection == nil)
    #expect(session.snapshot.status == .unavailable)

    await session.refresh { await loadInbox(.needsReview, using: InboxNeedsReviewFixtureREST()) }
    session.select("bob/ui#42")
    let previous = session.snapshot
    await session.refresh { await loadInbox(.needsReview, using: rest) }
    #expect(session.snapshot.status == .stale)
    #expect(session.snapshot.rows == previous.rows)
    #expect(session.snapshot.selection == previous.selection)
  }

  @Test(arguments: [NeedsReviewScenario.reordered, .pageFailure])
  func rejectsLateReviewResponse(scenario: NeedsReviewScenario) async {
    let needsReview = InboxExperimentSession()
    let selfReview = InboxExperimentSession()
    let gate = RefreshGate()
    let rest = InboxNeedsReviewFixtureREST(scenario: scenario, onSecondPage: { await gate.pause() })
    let older = Task { await needsReview.refresh { await loadInbox(.needsReview, using: rest) } }
    await gate.waitForArrival()
    #expect(needsReview.snapshot.rows.isEmpty)
    #expect(needsReview.snapshot.status == .loading)

    needsReview.invalidateRefresh()
    await selfReview.refresh { await loadInbox(.selfReview, using: InboxNeedsReviewFixtureREST()) }
    selfReview.select("sample/self#11")
    let selfSnapshot = selfReview.snapshot
    #expect(selfSnapshot.rows.map(\.id) == selfReviewIDs)
    #expect(selfSnapshot.selection == "sample/self#11")

    await needsReview.refresh {
      await loadInbox(.needsReview, using: InboxNeedsReviewFixtureREST(scenario: .withdrawn))
    }
    needsReview.select("sample/docs#7")
    let newSnapshot = needsReview.snapshot
    #expect(newSnapshot.rows.map(\.id) == ["alice/core#42", "sample/docs#7"])
    #expect(newSnapshot.selection == "sample/docs#7")
    #expect(newSnapshot.status == nil)
    gate.resume()
    await older.value

    #expect(needsReview.snapshot == newSnapshot)
    #expect(selfReview.snapshot == selfSnapshot)
  }

  private func queryValue(in url: URL?, named name: String) -> String? {
    guard let url else { return nil }
    return URLComponents(url: url, resolvingAgainstBaseURL: false)?
      .queryItems?.first { $0.name == name }?.value
  }

  @Test func invalidatedRefreshCannotOverwriteANewerRefresh() async {
    let session = InboxExperimentSession()
    let gate = RefreshGate()
    let older = Task {
      await session.refresh {
        await gate.pause()
        return .unavailable
      }
    }
    await gate.waitForArrival()

    session.invalidateRefresh()
    let newRow = PullRequestRowPresentation(
      id: "sample/core#42", title: "新結果", repositoryLabel: "sample/core",
      numberLabel: "#42")
    await session.refresh { .success([newRow]) }
    gate.resume()
    await older.value

    #expect(session.snapshot.rows == [newRow])
    #expect(session.snapshot.selection == newRow.id)
    #expect(session.snapshot.status == nil)
  }
}

@MainActor
private final class RefreshGate {
  private let arrival = AsyncStream<Void>.makeStream()
  private var pending: CheckedContinuation<Void, Never>?

  func pause() async {
    await withCheckedContinuation { continuation in
      pending = continuation
      arrival.continuation.yield(())
      arrival.continuation.finish()
    }
  }

  func waitForArrival() async {
    for await _ in arrival.stream {}
  }

  func resume() {
    pending?.resume()
    pending = nil
  }
}
