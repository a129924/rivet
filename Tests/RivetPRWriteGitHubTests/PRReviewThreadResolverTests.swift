import Apollo
import ApolloAPI
import Foundation
import GitHubIntegration
import RivetPRWriteGitHub
import Testing

@Suite("GraphQL 將單一 PR 審閱對話標為已解決")
struct PRReviewThreadResolverTests {
  @Test
  func checksOnceAndResolvesTheOriginalThreadID() async throws {
    let id = "thread_e\u{0301}"
    let client = ResolveClient(
      preflight: .body(preflight(thread: id)), mutation: .body(receipt(thread: id)))
    let outcome = await PRReviewThreadResolver(client: client).resolve(
      .init(pullRequestID: prID, threadID: id))

    #expect(outcome == .confirmed(pullRequestID: prID, threadID: id))
    #expect(await client.operations == [queryName, mutationName])
    let requests = await client.session.requests
    try #require(requests.count == 2)
    for (request, operation) in zip(requests, [queryName, mutationName]) {
      #expect(request.url?.absoluteString == "https://api.github.com/graphql")
      #expect(request.httpMethod == "POST")
      let body = try #require(request.httpBody)
      let json = try #require(JSONSerialization.jsonObject(with: body) as? [String: Any])
      #expect(json["operationName"] as? String == operation)
      let variables = try #require(json["variables"] as? [String: String])
      #expect(Set(variables.keys) == ["threadId"])
      #expect(variables["threadId"]?.utf8.elementsEqual(id.utf8) == true)
    }
  }

  @Test
  func invalidInputAndEarlyCancellationMakeNoClientCalls() async {
    let client = ResolveClient()
    let resolver = PRReviewThreadResolver(client: client)
    for (requestPR, requestThread) in [
      ("", threadID), ("PR foo", threadID), ("PR\u{0000}", threadID),
      (prID, ""), (prID, "thread\u{00A0}foo"), (prID, "thread\nfoo"),
    ] {
      let result = await resolver.resolve(.init(pullRequestID: requestPR, threadID: requestThread))
      #expect(result == .notSubmitted(.invalidInput))
    }
    let cancelled = await Task {
      withUnsafeCurrentTask { $0?.cancel() }
      return await resolver.resolve(.init(pullRequestID: prID, threadID: threadID))
    }.value
    #expect(cancelled == .notSubmitted(.cancelledBeforeSubmission))
    #expect(await client.operations.isEmpty)
    #expect(await client.session.requests.isEmpty)
  }

  @Test
  func stopsBeforeSubmissionWhenPreflightDoesNotAuthorizeTheWrite() async {
    for body in [
      preflight(thread: "other"), preflight(pullRequestID: "other"),
      response(field: "node", value: ["__typename": "PullRequest"]),
    ] {
      await expect(.notSubmitted(.targetMismatch), lookup: .body(body))
    }
    await expect(
      .notSubmitted(.targetMismatch), lookup: .body(preflight(thread: "thread_\u{00E9}")),
      requestedThread: "thread_e\u{0301}")
    await expect(.notSubmitted(.permissionDenied), lookup: .body(preflight(canResolve: false)))
    for reply: ResolveClient.Reply in [
      .body(response(field: "node", value: NSNull())),
      .body(preflight(), cached: true), .failure(.httpStatus(500)),
      .failure(.authenticationRequired),
      .network(.timedOut),
    ] {
      await expect(.notSubmitted(.preflightUnavailable), lookup: reply)
    }
  }

  @Test
  func usesOnlyUncontestedPreflightEvidenceAndSkipsCompletedThreads() async {
    let resolved = PRReviewThreadResolver.Outcome.alreadyResolved(
      pullRequestID: prID, threadID: threadID)
    await expect(resolved, lookup: .body(preflight(resolved: true, canResolve: false)))
    await expect(
      resolved,
      lookup: .body(
        preflight(resolved: true, errors: [graphError("FORBIDDEN", ["node", "viewerCanResolve"])])))

    for path: [Any]? in [
      nil, [], ["node", NSNull()], ["unrelated", true], ["node"], ["node", "__typename"],
      ["node", "id"], ["node", "pullRequest"], ["node", "pullRequest", "id", "child"],
      ["node", "isResolved"], ["node", "viewerCanResolve"],
    ] {
      await expect(
        .notSubmitted(.preflightUnavailable),
        lookup: .body(preflight(errors: [graphError("UNAVAILABLE", path)])))
    }

    await expect(
      .confirmed(pullRequestID: prID, threadID: threadID),
      lookup: .body(preflight(errors: [graphError("UNAVAILABLE", ["node", "other"])])),
      submits: true)
  }

  @Test
  func checksEveryReceiptFieldAndHandlesPartialErrors() async {
    let root = "resolveReviewThread"
    let thread = [root, "thread"]
    await expect(
      .confirmed(pullRequestID: prID, threadID: threadID),
      mutation: .body(receipt(errors: [graphError("UNAVAILABLE", thread + ["other"])])),
      submits: true)

    for reply: ResolveClient.Reply in [
      .body(receipt(thread: "different")), .body(receipt(pullRequestID: "different")),
      .body(receipt(resolved: false)), .body(receipt(), cached: true),
      .body(response(field: root, value: NSNull())),
      .body(
        response(
          field: root, value: ["__typename": "ResolveReviewThreadPayload", "thread": NSNull()])),
    ] {
      await expect(.needsVerification, mutation: reply, submits: true)
    }
    for path: [Any]? in [
      nil, [], [root, NSNull()], [root], thread, thread + ["id"],
      thread + ["pullRequest"], thread + ["pullRequest", "id"], thread + ["isResolved", "child"],
    ] {
      await expect(
        .needsVerification, mutation: .body(receipt(errors: [graphError("UNAVAILABLE", path)])),
        submits: true)
    }
  }

  @Test
  func requiresClearRejectionFromTheMutation() async {
    let root = "resolveReviewThread"
    let forbidden = graphError("FORBIDDEN", [root])
    let notFound = graphError("NOT_FOUND", [root])
    let unauthorized: [String: Any] = [
      "message": "Controlled GraphQL error", "extensions": ["type": "UNAUTHORIZED"], "path": [root],
    ]
    for (errors, reason): ([[String: Any]], PRReviewThreadResolver.Rejection) in [
      ([forbidden, forbidden], .forbidden), ([unauthorized], .authenticationRequired),
      ([notFound], .notFound),
    ] {
      await expect(
        .rejected(reason), mutation: .body(response(field: root, value: NSNull(), errors: errors)),
        submits: true)
    }
    var conflicting = forbidden
    conflicting["extensions"] = ["type": "NOT_FOUND"]
    for errors in [
      [forbidden, notFound], [forbidden, graphError("FORBIDDEN", ["other"])], [conflicting],
      [graphError("FORBIDDEN", [root, "thread"])], [graphError("OTHER", [root])],
    ] {
      await expect(
        .needsVerification, mutation: .body(response(field: root, value: NSNull(), errors: errors)),
        submits: true)
    }
    await expect(.needsVerification, mutation: .body(receipt(errors: [forbidden])), submits: true)
    for error: GitHubGraphQLClientError in [
      .authenticationRequired, .invalidAuthorizationToken, .httpStatus(401),
    ] {
      await expect(.rejected(.authenticationRequired), mutation: .failure(error), submits: true)
    }
  }

  @Test
  func stopsWhenCancelledBeforeSubmissionAndKeepsAnyTrustedReceiptAfterIt() async {
    await expect(.notSubmitted(.cancelledBeforeSubmission), lookup: .cancelled)
    await Task {
      await expect(
        .notSubmitted(.cancelledBeforeSubmission),
        lookup: .body(preflight(), cancelAfterResponse: true))
    }.value
    for reply: ResolveClient.Reply in [
      .cancelled, .network(.networkConnectionLost), .network(.timedOut), .failure(.httpStatus(403)),
      .failure(.httpStatus(404)), .failure(.httpStatus(429)), .failure(.httpStatus(500)),
      .failure(.executionFailed),
    ] {
      await expect(.needsVerification, mutation: reply, submits: true)
    }
    await Task {
      await expect(
        .confirmed(pullRequestID: prID, threadID: threadID),
        mutation: .body(receipt(), cancelAfterResponse: true), submits: true)
    }.value
  }

  private func expect(
    _ expected: PRReviewThreadResolver.Outcome,
    lookup: ResolveClient.Reply = .body(preflight()),
    mutation: ResolveClient.Reply = .body(receipt()),
    requestedThread: String = threadID,
    submits: Bool = false,
    sourceLocation: SourceLocation = #_sourceLocation
  ) async {
    let client = ResolveClient(preflight: lookup, mutation: mutation)
    let outcome = await PRReviewThreadResolver(client: client).resolve(
      .init(pullRequestID: prID, threadID: requestedThread))
    #expect(outcome == expected, sourceLocation: sourceLocation)
    #expect(
      await client.operations == (submits ? [queryName, mutationName] : [queryName]),
      sourceLocation: sourceLocation)
  }
}

@Suite("GraphQL 重新開啟單一 PR 審閱對話")
struct PRReviewThreadUnresolveTests {
  private static let query = "PullRequestReviewThreadUnresolvePreflight"
  private static let mutation = "UnresolvePullRequestReviewThread"
  private static let root = "unresolveReviewThread"

  @Test
  func checksAndUnresolvesTheOriginalThreadOnce() async throws {
    let id = "thread_e\u{0301}"
    let client = ResolveClient(
      preflight: .body(Self.lookup(thread: id)), mutation: .body(Self.receipt(thread: id)))
    let result = await PRReviewThreadResolver(client: client).unresolve(
      .init(pullRequestID: prID, threadID: id))

    #expect(result == .confirmed(pullRequestID: prID, threadID: id))
    #expect(await client.operations == [Self.query, Self.mutation])
    let requests = await client.session.requests
    try #require(requests.count == 2)
    for (request, operation) in zip(requests, [Self.query, Self.mutation]) {
      #expect(request.url?.absoluteString == "https://api.github.com/graphql")
      #expect(request.httpMethod == "POST")
      let body = try #require(request.httpBody)
      let json = try #require(JSONSerialization.jsonObject(with: body) as? [String: Any])
      #expect(json["operationName"] as? String == operation)
      let variables = try #require(json["variables"] as? [String: String])
      #expect(Set(variables.keys) == ["threadId"])
      #expect(variables["threadId"]?.utf8.elementsEqual(id.utf8) == true)
    }
  }

  @Test
  func invalidInputAndEarlyCancellationSkipTheLookup() async {
    let client = ResolveClient(preflight: .body(Self.lookup()), mutation: .body(Self.receipt()))
    let resolver = PRReviewThreadResolver(client: client)
    for (requestPR, thread) in [
      ("", threadID), ("PR\u{0000}", threadID), (prID, ""), (prID, "thread\u{00A0}id"),
    ] {
      #expect(
        await resolver.unresolve(.init(pullRequestID: requestPR, threadID: thread))
          == .notSubmitted(.invalidInput))
    }
    let cancelled = await Task {
      withUnsafeCurrentTask { $0?.cancel() }
      return await resolver.unresolve(.init(pullRequestID: prID, threadID: threadID))
    }.value
    #expect(cancelled == .notSubmitted(.cancelledBeforeSubmission))
    #expect(await client.operations.isEmpty)
    #expect(await client.session.requests.isEmpty)
  }

  @Test
  func requiresMatchingIdentityAndTrustedPreflight() async {
    for body in [
      Self.lookup(thread: "other"), Self.lookup(pullRequestID: "other"),
      response(field: "node", value: ["__typename": "PullRequest"]),
    ] {
      await expect(.notSubmitted(.targetMismatch), lookup: .body(body))
    }
    await expect(
      .notSubmitted(.targetMismatch), lookup: .body(Self.lookup(thread: "thread_\u{00E9}")),
      requestedThread: "thread_e\u{0301}")
    for reply: ResolveClient.Reply in [
      .body(response(field: "node", value: NSNull())), .body(Self.lookup(), cached: true),
      .failure(.httpStatus(500)), .failure(.authenticationRequired), .network(.timedOut),
    ] {
      await expect(.notSubmitted(.preflightUnavailable), lookup: reply)
    }
    for path: [Any]? in [
      nil, ["node"], ["node", "__typename"], ["node", "id"], ["node", "pullRequest"],
      ["node", "isResolved"], ["node", "viewerCanUnresolve"],
    ] {
      await expect(
        .notSubmitted(.preflightUnavailable),
        lookup: .body(Self.lookup(errors: [graphError("UNAVAILABLE", path)])))
    }
  }

  @Test
  func checksPermissionOnlyWhenAWriteIsNeeded() async {
    let alreadyUnresolved = PRReviewThreadResolver.UnresolveOutcome.alreadyUnresolved(
      pullRequestID: prID, threadID: threadID)
    await expect(
      alreadyUnresolved, lookup: .body(Self.lookup(resolved: false, canUnresolve: false)))
    await expect(
      alreadyUnresolved,
      lookup: .body(
        Self.lookup(
          resolved: false, errors: [graphError("FORBIDDEN", ["node", "viewerCanUnresolve"])])))
    await expect(.notSubmitted(.permissionDenied), lookup: .body(Self.lookup(canUnresolve: false)))
    await expect(
      .confirmed(pullRequestID: prID, threadID: threadID),
      lookup: .body(Self.lookup(errors: [graphError("UNAVAILABLE", ["node", "other"])])),
      submits: true)
  }

  @Test
  func requiresAnUncontestedReceiptForTheOriginalUnresolvedThread() async {
    let thread = [Self.root, "thread"]
    await expect(
      .confirmed(pullRequestID: prID, threadID: threadID),
      mutation: .body(Self.receipt(errors: [graphError("UNAVAILABLE", thread + ["other"])])),
      submits: true)
    for reply: ResolveClient.Reply in [
      .body(Self.receipt(thread: "other")), .body(Self.receipt(pullRequestID: "other")),
      .body(Self.receipt(resolved: true)), .body(Self.receipt(), cached: true),
      .body(response(field: Self.root, value: NSNull())),
      .body(
        response(
          field: Self.root,
          value: ["__typename": "UnresolveReviewThreadPayload", "thread": NSNull()])
      ),
    ] {
      await expect(.needsVerification, mutation: reply, submits: true)
    }
    for path: [Any]? in [
      nil, [], [Self.root, NSNull()], [Self.root], thread, thread + ["id"],
      thread + ["pullRequest"], thread + ["pullRequest", "id"], thread + ["isResolved", "child"],
    ] {
      await expect(
        .needsVerification,
        mutation: .body(Self.receipt(errors: [graphError("UNAVAILABLE", path)])), submits: true)
    }
  }

  @Test
  func distinguishesStructuredRejectionFromAnUnknownWriteResult() async {
    let forbidden = graphError("FORBIDDEN", [Self.root])
    let notFound = graphError("NOT_FOUND", [Self.root])
    let unauthorized: [String: Any] = [
      "message": "Controlled GraphQL error", "extensions": ["type": "UNAUTHORIZED"],
      "path": [Self.root],
    ]
    for (errors, reason): ([[String: Any]], PRReviewThreadResolver.Rejection) in [
      ([forbidden, forbidden], .forbidden), ([unauthorized], .authenticationRequired),
      ([notFound], .notFound),
    ] {
      await expect(
        .rejected(reason),
        mutation: .body(response(field: Self.root, value: NSNull(), errors: errors)), submits: true)
    }
    var conflicting = forbidden
    conflicting["extensions"] = ["type": "NOT_FOUND"]
    for errors in [
      [forbidden, notFound], [conflicting], [graphError("FORBIDDEN", ["resolveReviewThread"])],
      [graphError("FORBIDDEN", [Self.root, "thread"])],
    ] {
      await expect(
        .needsVerification,
        mutation: .body(response(field: Self.root, value: NSNull(), errors: errors)), submits: true)
    }
    await expect(
      .needsVerification, mutation: .body(Self.receipt(errors: [forbidden])), submits: true)
    for error: GitHubGraphQLClientError in [
      .authenticationRequired, .invalidAuthorizationToken, .httpStatus(401),
    ] {
      await expect(.rejected(.authenticationRequired), mutation: .failure(error), submits: true)
    }
  }

  @Test
  func respectsCancellationAtBothSidesOfSubmission() async {
    await expect(.notSubmitted(.cancelledBeforeSubmission), lookup: .cancelled)
    await Task {
      await expect(
        .notSubmitted(.cancelledBeforeSubmission),
        lookup: .body(Self.lookup(), cancelAfterResponse: true))
    }.value
    for reply: ResolveClient.Reply in [
      .cancelled, .network(.networkConnectionLost), .network(.timedOut),
      .failure(.httpStatus(403)), .failure(.httpStatus(404)),
    ] {
      await expect(.needsVerification, mutation: reply, submits: true)
    }
    await Task {
      await expect(
        .confirmed(pullRequestID: prID, threadID: threadID),
        mutation: .body(Self.receipt(), cancelAfterResponse: true), submits: true)
    }.value
  }

  private func expect(
    _ expected: PRReviewThreadResolver.UnresolveOutcome,
    lookup: ResolveClient.Reply = .body(Self.lookup()),
    mutation: ResolveClient.Reply = .body(Self.receipt()),
    requestedThread: String = threadID,
    submits: Bool = false,
    sourceLocation: SourceLocation = #_sourceLocation
  ) async {
    let client = ResolveClient(preflight: lookup, mutation: mutation)
    let result = await PRReviewThreadResolver(client: client).unresolve(
      .init(pullRequestID: prID, threadID: requestedThread))
    #expect(result == expected, sourceLocation: sourceLocation)
    #expect(
      await client.operations == (submits ? [Self.query, Self.mutation] : [Self.query]),
      sourceLocation: sourceLocation)
  }

  private static func lookup(
    thread: String = threadID,
    pullRequestID: String = prID,
    resolved: Bool = true,
    canUnresolve: Bool = true,
    errors: [[String: Any]] = []
  ) -> String {
    response(
      field: "node",
      value: [
        "__typename": "PullRequestReviewThread", "id": thread, "isResolved": resolved,
        "viewerCanUnresolve": canUnresolve,
        "pullRequest": ["__typename": "PullRequest", "id": pullRequestID],
      ],
      errors: errors)
  }

  private static func receipt(
    thread: String = threadID,
    pullRequestID: String = prID,
    resolved: Bool = false,
    errors: [[String: Any]] = []
  ) -> String {
    response(
      field: root,
      value: [
        "__typename": "UnresolveReviewThreadPayload",
        "thread": [
          "__typename": "PullRequestReviewThread", "id": thread, "isResolved": resolved,
          "pullRequest": ["__typename": "PullRequest", "id": pullRequestID],
        ],
      ],
      errors: errors)
  }
}

private let prID = "pr_fixture"
private let threadID = "thread_fixture"
private let queryName = "PullRequestReviewThreadResolvePreflight"
private let mutationName = "ResolvePullRequestReviewThread"

private func preflight(
  thread: String = threadID,
  pullRequestID: String = prID,
  resolved: Bool = false,
  canResolve: Bool = true,
  errors: [[String: Any]] = []
) -> String {
  response(
    field: "node",
    value: [
      "__typename": "PullRequestReviewThread", "id": thread, "isResolved": resolved,
      "viewerCanResolve": canResolve,
      "pullRequest": ["__typename": "PullRequest", "id": pullRequestID],
    ],
    errors: errors)
}

private func receipt(
  thread: String = threadID,
  pullRequestID: String = prID,
  resolved: Bool = true,
  errors: [[String: Any]] = []
) -> String {
  response(
    field: "resolveReviewThread",
    value: [
      "__typename": "ResolveReviewThreadPayload",
      "thread": [
        "__typename": "PullRequestReviewThread", "id": thread, "isResolved": resolved,
        "pullRequest": ["__typename": "PullRequest", "id": pullRequestID],
      ],
    ],
    errors: errors)
}

private func response(field: String, value: Any, errors: [[String: Any]] = []) -> String {
  var object: [String: Any] = ["data": [field: value]]
  if !errors.isEmpty { object["errors"] = errors }
  guard let data = try? JSONSerialization.data(withJSONObject: object),
    let json = String(data: data, encoding: .utf8)
  else { preconditionFailure("Invalid controlled GraphQL response") }
  return json
}

private func graphError(_ type: String, _ path: [Any]?) -> [String: Any] {
  var error: [String: Any] = ["message": "Controlled GraphQL error", "type": type]
  error["path"] = path
  return error
}

private actor ResolveClient: GitHubGraphQLServing {
  enum Reply: Sendable {
    case body(String, cached: Bool = false, cancelAfterResponse: Bool = false)
    case failure(GitHubGraphQLClientError)
    case network(URLError.Code)
    case cancelled

    fileprivate var body: String? {
      if case .body(let json, _, _) = self { return json }
      return nil
    }
  }

  private let lookupReply: Reply
  private let mutationReply: Reply
  private let apollo: ApolloClient
  let session: ResolveSession
  private(set) var operations: [String] = []

  init(preflight: Reply = .body(preflight()), mutation: Reply = .body(receipt())) {
    lookupReply = preflight
    mutationReply = mutation
    session = ResolveSession(bodies: [preflight.body, mutation.body].compactMap { $0 })
    let store = ApolloStore(cache: InMemoryNormalizedCache())
    apollo = ApolloClient(
      networkTransport: RequestChainNetworkTransport(
        urlSession: session, interceptorProvider: DefaultInterceptorProvider.shared, store: store,
        endpointURL: URL(string: "https://api.github.com/graphql")!,
        apqConfig: .init(autoPersistQueries: false)),
      store: store)
  }

  func fetch<Query: GraphQLQuery>(query: Query) async throws -> GraphQLResponse<Query>
  where Query.ResponseFormat == SingleResponseFormat {
    operations.append(Query.operationName)
    return try await respond(to: lookupReply) {
      try await apollo.fetch(
        query: query, cachePolicy: .networkOnly,
        requestConfiguration: .init(writeResultsToCache: false))
    }
  }

  func perform<Mutation: GraphQLMutation>(mutation: Mutation) async throws -> GraphQLResponse<
    Mutation
  >
  where Mutation.ResponseFormat == SingleResponseFormat {
    operations.append(Mutation.operationName)
    return try await respond(to: mutationReply) {
      try await apollo.perform(
        mutation: mutation, requestConfiguration: .init(writeResultsToCache: false))
    }
  }

  private func respond<Operation: GraphQLOperation>(
    to reply: Reply,
    send: () async throws -> GraphQLResponse<Operation>
  ) async throws -> GraphQLResponse<Operation> {
    switch reply {
    case .body(_, let cached, let cancelAfterResponse):
      let response = try await send()
      if cancelAfterResponse { withUnsafeCurrentTask { $0?.cancel() } }
      if cached {
        return GraphQLResponse(
          data: response.data, extensions: response.extensions, errors: response.errors,
          source: .cache, dependentKeys: nil)
      }
      return response
    case .failure(let error):
      throw error
    case .network(let code):
      throw URLError(code)
    case .cancelled:
      throw CancellationError()
    }
  }
}

private actor ResolveSession: ApolloURLSession {
  var bodies: [String]
  private(set) var requests: [URLRequest] = []

  init(bodies: [String]) {
    self.bodies = bodies
  }

  func chunks(for request: URLRequest) async throws -> (any AsyncChunkSequence, URLResponse) {
    requests.append(request)
    guard !bodies.isEmpty else { throw URLError(.badServerResponse) }
    let response = HTTPURLResponse(
      url: request.url!, statusCode: 200, httpVersion: "HTTP/1.1",
      headerFields: ["Content-Type": "application/json"])!
    return (ResolveChunks(data: Data(bodies.removeFirst().utf8)), response)
  }
}

private struct ResolveChunks: AsyncChunkSequence, AsyncIteratorProtocol {
  var data: Data?
  func makeAsyncIterator() -> Self { self }
  mutating func next() async -> Data? {
    defer { data = nil }
    return data
  }
}
