import Apollo
import ApolloAPI
import Foundation
import GitHubIntegration
import RivetPRWriteGitHub
import Testing

@Suite("GraphQL 直接合併單一 PR")
struct PRMergerTests {
  @Test
  func invalidInputAndEarlyCancellationMakeNoClientCalls() async {
    let client = MergeClient(preflight: .body(lookup()), mutation: .body(receipt()))
    let merger = PRMerger(client: client)
    for (id, oid) in [
      ("", head), ("PR id", head), (prID, ""), (prID, "oid\n"), (prID, "o\u{0000}id"),
    ] {
      let result = await merger.merge(
        .init(pullRequestID: id, expectedHeadOid: oid, mergeMethod: .merge))
      #expect(result == .notSubmitted(.invalidInput))
    }
    let result = await Task {
      withUnsafeCurrentTask { $0?.cancel() }
      return await merger.merge(request())
    }.value
    #expect(result == .notSubmitted(.cancelledBeforeSubmission))
    #expect(await client.operations.isEmpty)
  }

  @Test
  func verifiesIdentityAndStateBeforeSubmitting() async {
    for (fields, outcome): ([String: Any], PRMerger.Outcome) in [
      (["id": "another"], .notSubmitted(.targetMismatch)),
      (["state": "CLOSED"], .notSubmitted(.notOpen)),
      (["isDraft": true], .notSubmitted(.draft)),
      (["headRefOid": "new_head"], .notSubmitted(.headChanged)),
      (["isMergeQueueEnabled": true], .notSubmitted(.requiresMergeQueue)),
      (["isInMergeQueue": true], .notSubmitted(.requiresMergeQueue)),
      (
        ["stack": ["__typename": "PullRequestStack", "id": "stack"]],
        .notSubmitted(.stackedPullRequest)
      ),
      (["merged": true], .notSubmitted(.preflightUnavailable)),
      (["state": "MERGED"], .notSubmitted(.preflightUnavailable)),
      (["state": "FUTURE_STATE"], .notSubmitted(.preflightUnavailable)),
    ] {
      await expect(outcome, preflight: .body(lookup(fields)))
    }
    for status in ["BEHIND", "BLOCKED", "DIRTY", "UNKNOWN", "FUTURE_STATUS"] {
      await expect(
        .notSubmitted(.directMergeUnavailable),
        preflight: .body(lookup(["mergeStateStatus": status])))
    }
    await expect(
      .notSubmitted(.targetMismatch),
      preflight: .body(response("node", ["__typename": "Issue"])))
    await expect(
      .notSubmitted(.targetMismatch), preflight: .body(lookup(["id": "pr_\u{00e9}"])))
  }

  @Test
  func preflightUsesOnlyRequiredServerEvidence() async {
    let merged = ["state": "MERGED", "merged": true] as [String: Any]
    await expect(
      .alreadyMerged(pullRequestID: prID),
      preflight: .body(lookup(merged, errors: [graphError(path: ["node", "repository"])])))
    for reply: MergeClient.Reply in [
      .body(lookup(), cached: true), .body(response("node", NSNull())),
      .failure(.httpStatus(500)), .network(.timedOut),
    ] {
      await expect(.notSubmitted(.preflightUnavailable), preflight: reply)
    }
    for path: [Any]? in [
      nil, [], ["node"], ["node", "__typename"], ["node", "id"], ["node", "state"],
      ["node", "headRefOid"], ["node", "repository", "mergeCommitAllowed"],
      ["node", "stack"], ["unrelated", true],
    ] {
      await expect(
        .notSubmitted(.preflightUnavailable),
        preflight: .body(lookup(errors: [graphError(path: path)])))
    }
    await expect(
      .confirmed(pullRequestID: prID),
      preflight: .body(
        lookup(errors: [graphError(path: ["node", "repository", "squashMergeAllowed"])])),
      submits: true)
  }

  @Test(arguments: [
    MethodCase(method: .merge, name: "MERGE", flag: "mergeCommitAllowed", status: "CLEAN"),
    MethodCase(method: .squash, name: "SQUASH", flag: "squashMergeAllowed", status: "HAS_HOOKS"),
    MethodCase(method: .rebase, name: "REBASE", flag: "rebaseMergeAllowed", status: "UNSTABLE"),
  ])
  fileprivate func requiresAndSerializesTheSelectedMethod(_ choice: MethodCase) async throws {
    var settings = ["__typename": "Repository"] as [String: Any]
    for flag in ["mergeCommitAllowed", "squashMergeAllowed", "rebaseMergeAllowed"] {
      settings[flag] = flag == choice.flag
    }
    let client = MergeClient(
      preflight: .body(lookup(["repository": settings, "mergeStateStatus": choice.status])),
      mutation: .body(receipt()))
    let result = await PRMerger(client: client).merge(request(choice.method))
    #expect(result == .confirmed(pullRequestID: prID))
    #expect(await client.operations == [queryName, mutationName])
    let requests = await client.session.requests
    try #require(requests.count == 2)
    for req in requests {
      #expect(req.url?.absoluteString == "https://api.github.com/graphql")
      #expect(req.httpMethod == "POST")
    }
    let variables = try variables(in: requests[1], for: mutationName)
    #expect(Set(variables.keys) == ["pullRequestId", "expectedHeadOid", "mergeMethod"])
    #expect(variables["pullRequestId"]?.utf8.elementsEqual(prID.utf8) == true)
    #expect(variables["expectedHeadOid"]?.utf8.elementsEqual(head.utf8) == true)
    #expect(variables["mergeMethod"] == choice.name)
    settings["mergeCommitAllowed"] = true
    settings["squashMergeAllowed"] = true
    settings["rebaseMergeAllowed"] = true
    settings[choice.flag] = false
    await expect(
      .notSubmitted(.methodDisabled),
      preflight: .body(lookup(["repository": settings])), method: choice.method)
  }

  @Test
  func confirmsOnlyAnUncontestedServerReceipt() async {
    let path = [root, "pullRequest"]
    await expect(
      .confirmed(pullRequestID: prID),
      mutation: .body(receipt(errors: [graphError(path: path + ["other"])])), submits: true)
    for reply: MergeClient.Reply in [
      .body(receipt(id: "pr_\u{00e9}")), .body(receipt(merged: false)),
      .body(receipt(), cached: true), .body(response(root, NSNull())),
      .body(response(root, ["__typename": "MergePullRequestPayload", "pullRequest": NSNull()])),
    ] {
      await expect(.needsVerification, mutation: reply, submits: true)
    }
    for errorPath: [Any]? in [
      nil, [], [root], path, path + ["id"], path + ["merged"], ["other", true],
    ] {
      await expect(
        .needsVerification,
        mutation: .body(receipt(errors: [graphError(path: errorPath)])), submits: true)
    }
  }

  @Test
  func preservesOriginalOidWhenGitHubRefusesAChangedHead() async throws {
    let error = graphError(message: headMessage, type: "UNPROCESSABLE", path: [root])
    let client = MergeClient(
      preflight: .body(lookup()), mutation: .body(response(root, NSNull(), errors: [error])))
    let result = await PRMerger(client: client).merge(request(.rebase))
    #expect(result == .rejected(.headChanged))
    #expect(await client.operations == [queryName, mutationName])
    let requests = await client.session.requests
    try #require(requests.count == 2)
    let submitted = try variables(in: requests[1], for: mutationName)
    #expect(submitted["expectedHeadOid"]?.utf8.elementsEqual(head.utf8) == true)

    for errors in [
      [graphError(message: headMessage, path: nil)],
      [graphError(message: "Head branch was modified.", path: [root])],
      [
        graphError(
          message: "Base branch was modified. Review and try the merge again.", path: [root])
      ],
      [graphError(type: "UNPROCESSABLE", path: [root])],
      [error, graphError(type: "FORBIDDEN", path: [root])],
    ] {
      await expect(
        .needsVerification,
        mutation: .body(response(root, NSNull(), errors: errors)), submits: true)
    }
  }

  @Test
  func recognizesOnlyConsistentRejectionEvidence() async {
    for (type, rejection): (String, PRMerger.Rejection) in [
      ("UNAUTHORIZED", .authenticationRequired), ("FORBIDDEN", .forbidden),
      ("NOT_FOUND", .notFound),
    ] {
      let error = graphError(type: type, path: [root])
      await expect(
        .rejected(rejection), mutation: .body(response(root, NSNull(), errors: [error])),
        submits: true)
      await expect(.needsVerification, mutation: .body(receipt(errors: [error])), submits: true)
    }
    var conflict = graphError(type: "FORBIDDEN", path: [root])
    conflict["extensions"] = ["type": "NOT_FOUND"]
    await expect(
      .needsVerification,
      mutation: .body(response(root, NSNull(), errors: [conflict])), submits: true)
    for failure: GitHubGraphQLClientError in [
      .authenticationRequired, .invalidAuthorizationToken, .httpStatus(401),
    ] {
      await expect(.rejected(.authenticationRequired), mutation: .failure(failure), submits: true)
    }
  }

  @Test
  func distinguishesCancellationBeforeAndAfterSubmission() async {
    await expect(.notSubmitted(.cancelledBeforeSubmission), preflight: .cancelled)
    await Task {
      await expect(
        .notSubmitted(.cancelledBeforeSubmission),
        preflight: .body(lookup(), cancelAfterResponse: true))
    }.value
    for reply: MergeClient.Reply in [
      .cancelled, .network(.networkConnectionLost), .network(.timedOut),
      .failure(.httpStatus(403)), .failure(.httpStatus(409)), .failure(.httpStatus(422)),
      .failure(.executionFailed),
    ] {
      await expect(.needsVerification, mutation: reply, submits: true)
    }
    await Task {
      await expect(
        .confirmed(pullRequestID: prID), mutation: .body(receipt(), cancelAfterResponse: true),
        submits: true)
    }.value
  }

  private func expect(
    _ expected: PRMerger.Outcome,
    preflight: MergeClient.Reply = .body(lookup()),
    mutation: MergeClient.Reply = .body(receipt()),
    method: PRMerger.MergeMethod = .merge,
    submits: Bool = false,
    sourceLocation: SourceLocation = #_sourceLocation
  ) async {
    let client = MergeClient(preflight: preflight, mutation: mutation)
    let result = await PRMerger(client: client).merge(request(method))
    #expect(result == expected, sourceLocation: sourceLocation)
    #expect(
      await client.operations == (submits ? [queryName, mutationName] : [queryName]),
      sourceLocation: sourceLocation)
  }
}

private struct MethodCase: Sendable {
  let method: PRMerger.MergeMethod
  let name: String
  let flag: String
  let status: String
}

private let prID = "pr_e\u{0301}"
private let head = "6dcb09b5b57875f334f61aebed695e2e4193db5e"
private let root = "mergePullRequest"
private let queryName = "PullRequestMergePreflight"
private let mutationName = "MergePullRequest"
private let headMessage = "Head branch was modified. Review and try the merge again."

private func request(_ method: PRMerger.MergeMethod = .merge) -> PRMerger.Request {
  .init(pullRequestID: prID, expectedHeadOid: head, mergeMethod: method)
}

private func lookup(_ overrides: [String: Any] = [:], errors: [[String: Any]] = []) -> String {
  let fields: [String: Any] = [
    "__typename": "PullRequest", "id": prID, "state": "OPEN", "merged": false, "isDraft": false,
    "headRefOid": head, "isMergeQueueEnabled": false, "isInMergeQueue": false, "stack": NSNull(),
    "mergeStateStatus": "CLEAN",
    "repository": [
      "__typename": "Repository", "mergeCommitAllowed": true, "squashMergeAllowed": true,
      "rebaseMergeAllowed": true,
    ],
  ]
  return response("node", fields.merging(overrides) { _, override in override }, errors: errors)
}

private func receipt(
  id: String = prID, merged: Bool = true, errors: [[String: Any]] = []
) -> String {
  response(
    root,
    [
      "__typename": "MergePullRequestPayload",
      "pullRequest": ["__typename": "PullRequest", "id": id, "merged": merged],
    ],
    errors: errors)
}

private func response(_ field: String, _ value: Any, errors: [[String: Any]] = []) -> String {
  var object: [String: Any] = ["data": [field: value]]
  if !errors.isEmpty { object["errors"] = errors }
  guard let data = try? JSONSerialization.data(withJSONObject: object),
    let json = String(data: data, encoding: .utf8)
  else { preconditionFailure("Invalid controlled GraphQL response") }
  return json
}

private func graphError(
  message: String = "Controlled GraphQL error", type: String? = nil, path: [Any]?
) -> [String: Any] {
  var error: [String: Any] = ["message": message]
  error["path"] = path
  error["type"] = type
  return error
}

private func variables(in request: URLRequest, for operation: String) throws -> [String: String] {
  let body = try #require(request.httpBody)
  let json = try #require(JSONSerialization.jsonObject(with: body) as? [String: Any])
  #expect(json["operationName"] as? String == operation)
  return try #require(json["variables"] as? [String: String])
}

private actor MergeClient: GitHubGraphQLServing {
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
  let session: MergeSession
  private(set) var operations: [String] = []

  init(preflight: Reply, mutation: Reply) {
    lookupReply = preflight
    mutationReply = mutation
    session = MergeSession(bodies: [preflight.body, mutation.body].compactMap { $0 })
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

private actor MergeSession: ApolloURLSession {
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
