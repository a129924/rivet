import Foundation
import GitHubIntegration
import InboxExperimentSupport
import RivetHTTPClient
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

  @Test func emptyCandidateSuccessClearsSelectionWithoutRequestingDetails() async {
    let session = InboxExperimentSession()
    await refresh(session, .candidates)
    session.select("sample/ui#42")
    let rest = DetailVerificationREST(fixture: .candidates) { path in
      guard path == "/search/issues" else { return nil }
      return HTTPResponse(
        statusCode: 200, headers: HTTPHeaders(),
        body: Data(#"{"items":[],"total_count":0,"incomplete_results":false}"#.utf8))
    }

    await session.refresh { await loadInboxDraftBadges(using: rest) }

    #expect(await rest.requestPaths == ["/user", "/search/issues"])
    #expect(session.snapshot.status == .empty)
    #expect(session.snapshot.rows.isEmpty)
    #expect(session.snapshot.selection == nil)
  }

  @Test(arguments: [false, true])
  func cancellingDuringDetailRestoresPreviousSnapshot(previousWasStale: Bool) async {
    let session = InboxExperimentSession()
    await refresh(session, .candidates)
    session.select("sample/ui#42")
    if previousWasStale { await refresh(session, .searchFailure) }
    let previous = session.snapshot
    #expect(previous.status == (previousWasStale ? .stale : nil))
    #expect(previous.rows.first { $0.id == previous.selection }?.contextLabel == "Draft")

    let reached = AsyncStream<Bool>.makeStream()
    let release = AsyncStream<Void>.makeStream()
    let sidebarPath = SamplePullRequest.sidebar.detailPath
    let rest = DetailVerificationREST(fixture: .readyAfterRefresh) { path in
      guard path == sidebarPath else { return nil }
      reached.continuation.yield(true)
      var iterator = release.stream.makeAsyncIterator()
      _ = await iterator.next()
      return nil
    }
    let refreshTask = Task {
      defer { reached.continuation.finish() }
      await session.refresh { await loadInboxDraftBadges(using: rest) }
    }

    var arrival = reached.stream.makeAsyncIterator()
    #expect(await arrival.next() == true)
    let completedBeforeCancellation = [
      "/user", "/search/issues", SamplePullRequest.missing.detailPath,
      SamplePullRequest.core.detailPath,
    ]
    #expect(await rest.responsePaths == completedBeforeCancellation)
    #expect(session.snapshot.status == .loading)
    #expect(session.snapshot.rows == previous.rows)
    #expect(session.snapshot.selection == previous.selection)

    refreshTask.cancel()
    release.continuation.finish()
    await refreshTask.value

    #expect(await rest.responsePaths == completedBeforeCancellation + [sidebarPath])
    #expect(session.snapshot == previous)
  }

  @Test func acceptsMatchingRepositoryIdentityWithDifferentCase() async {
    let session = InboxExperimentSession()
    let sidebarPath = SamplePullRequest.sidebar.detailPath
    let rest = DetailVerificationREST(fixture: .candidates) { path in
      guard path == sidebarPath else { return nil }
      return HTTPResponse(
        statusCode: 200, headers: HTTPHeaders(),
        body: Data(#"{"number":42,"base":{"repo":{"full_name":"SaMpLe/UI"}},"draft":true}"#.utf8))
    }

    await session.refresh { await loadInboxDraftBadges(using: rest) }

    #expect(await rest.requestPaths.contains(sidebarPath))
    #expect(
      session.snapshot.rows.filter { $0.contextLabel == "Draft" }.map(\.id) == ["sample/ui#42"])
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

private actor DetailVerificationREST: GitHubRestClient {
  private let fixture: InboxDraftBadgeFixtureREST
  private let intercept: @Sendable (String) async -> HTTPResponse?
  private(set) var requestPaths: [String] = []
  private(set) var responsePaths: [String] = []

  init(
    fixture: InboxDraftFixture, intercept: @escaping @Sendable (String) async -> HTTPResponse?
  ) {
    self.fixture = InboxDraftBadgeFixtureREST(fixture: fixture)
    self.intercept = intercept
  }

  func executeGet(_ request: HTTPRequest) async throws -> HTTPResponse {
    let path = request.url.value.path
    requestPaths.append(path)
    let response: HTTPResponse
    if let intercepted = await intercept(path) {
      response = intercepted
    } else {
      response = try await fixture.executeGet(request)
    }
    responsePaths.append(path)
    return response
  }

  func executePost(_ request: HTTPRequest) async throws -> HTTPResponse {
    try await fixture.executePost(request)
  }

  func executePut(_ request: HTTPRequest) async throws -> HTTPResponse {
    try await fixture.executePut(request)
  }

  func executePatch(_ request: HTTPRequest) async throws -> HTTPResponse {
    try await fixture.executePatch(request)
  }
}
