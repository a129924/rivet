import Apollo
import ApolloAPI
import CoreFoundation
import Foundation
import GitHubIntegration

package struct PRMerger: Sendable {
  package enum MergeMethod: Sendable {
    case merge
    case squash
    case rebase
  }

  package struct Request: Sendable {
    package let pullRequestID: String
    package let expectedHeadOid: String
    package let mergeMethod: MergeMethod

    package init(pullRequestID: String, expectedHeadOid: String, mergeMethod: MergeMethod) {
      self.pullRequestID = pullRequestID
      self.expectedHeadOid = expectedHeadOid
      self.mergeMethod = mergeMethod
    }
  }

  package enum Outcome: Sendable, Equatable {
    case confirmed(pullRequestID: String)
    case alreadyMerged(pullRequestID: String)
    case notSubmitted(NotSubmitted)
    case rejected(Rejection)
    case needsVerification
  }

  package enum NotSubmitted: Sendable, Equatable {
    case invalidInput
    case cancelledBeforeSubmission
    case targetMismatch
    case preflightUnavailable
    case notOpen
    case draft
    case headChanged
    case requiresMergeQueue
    case stackedPullRequest
    case directMergeUnavailable
    case methodDisabled
  }

  package enum Rejection: Sendable, Equatable {
    case authenticationRequired
    case forbidden
    case notFound
    case headChanged
  }

  private let client: any GitHubGraphQLServing

  package init(client: any GitHubGraphQLServing) {
    self.client = client
  }

  private typealias PreflightQuery = PRWriteGitHubGraphQL.PullRequestMergePreflightQuery
  private typealias PreflightPullRequest = PreflightQuery.Data.Node.AsPullRequest
  private typealias MergeMutation = PRWriteGitHubGraphQL.MergePullRequestMutation

  private static let invalidIdentifierCharacters = CharacterSet.whitespacesAndNewlines.union(
    .controlCharacters)
  private static let mutationField = "mergePullRequest"
  private static let headChangedMessage =
    "Head branch was modified. Review and try the merge again."

  package func merge(_ request: Request) async -> Outcome {
    guard Self.isValidIdentifier(request.pullRequestID),
      Self.isValidIdentifier(request.expectedHeadOid)
    else { return .notSubmitted(.invalidInput) }
    guard !Task.isCancelled else { return .notSubmitted(.cancelledBeforeSubmission) }

    let response: GraphQLResponse<PreflightQuery>
    do {
      response = try await client.fetch(query: PreflightQuery(pullRequestId: request.pullRequestID))
    } catch {
      let cancelled = error is CancellationError || (error as? URLError)?.code == .cancelled
      return .notSubmitted(
        Task.isCancelled || cancelled ? .cancelledBeforeSubmission : .preflightUnavailable)
    }

    guard !Task.isCancelled else { return .notSubmitted(.cancelledBeforeSubmission) }
    if let outcome = Self.preflightOutcome(response, for: request) { return outcome }
    guard !Task.isCancelled else { return .notSubmitted(.cancelledBeforeSubmission) }
    return await submit(request)
  }

  private static func preflightOutcome(
    _ response: GraphQLResponse<PreflightQuery>, for request: Request
  ) -> Outcome? {
    let errors = response.errors ?? []
    guard response.source == .server, let node = response.data?.node,
      uncontested([["node", "__typename"]], in: errors)
    else { return .notSubmitted(.preflightUnavailable) }
    guard let pullRequest = node.asPullRequest else { return .notSubmitted(.targetMismatch) }
    guard uncontested([["node", "id"], ["node", "state"], ["node", "merged"]], in: errors)
    else { return .notSubmitted(.preflightUnavailable) }
    guard pullRequest.id.utf8.elementsEqual(request.pullRequestID.utf8)
    else { return .notSubmitted(.targetMismatch) }

    switch (pullRequest.state, pullRequest.merged) {
    case (.case(.merged), true):
      return .alreadyMerged(pullRequestID: pullRequest.id)
    case (.case(.closed), false):
      return .notSubmitted(.notOpen)
    case (.case(.open), false):
      break
    default:
      return .notSubmitted(.preflightUnavailable)
    }

    return eligibilityOutcome(pullRequest, for: request, errors: errors)
  }

  private static func eligibilityOutcome(
    _ pullRequest: PreflightPullRequest, for request: Request, errors: [GraphQLError]
  ) -> Outcome? {
    guard uncontested([["node", "isDraft"], ["node", "headRefOid"]], in: errors),
      isValidIdentifier(pullRequest.headRefOid)
    else { return .notSubmitted(.preflightUnavailable) }
    guard !pullRequest.isDraft else { return .notSubmitted(.draft) }
    guard pullRequest.headRefOid.utf8.elementsEqual(request.expectedHeadOid.utf8)
    else { return .notSubmitted(.headChanged) }

    let directMergeFields = ["isMergeQueueEnabled", "isInMergeQueue", "stack", "mergeStateStatus"]
    guard uncontested(directMergeFields.map { ["node", $0] }, in: errors)
    else { return .notSubmitted(.preflightUnavailable) }
    guard !pullRequest.isMergeQueueEnabled, !pullRequest.isInMergeQueue
    else { return .notSubmitted(.requiresMergeQueue) }
    guard pullRequest.stack == nil else { return .notSubmitted(.stackedPullRequest) }
    switch pullRequest.mergeStateStatus {
    case .case(.clean), .case(.hasHooks), .case(.unstable):
      break
    default:
      return .notSubmitted(.directMergeUnavailable)
    }

    return methodOutcome(for: request.mergeMethod, in: pullRequest.repository, errors: errors)
  }

  private static func methodOutcome(
    for method: MergeMethod, in repository: PreflightPullRequest.Repository, errors: [GraphQLError]
  ) -> Outcome? {
    let (flag, enabled) =
      switch method {
      case .merge: ("mergeCommitAllowed", repository.mergeCommitAllowed)
      case .squash: ("squashMergeAllowed", repository.squashMergeAllowed)
      case .rebase: ("rebaseMergeAllowed", repository.rebaseMergeAllowed)
      }
    guard uncontested([["node", "repository", flag]], in: errors)
    else { return .notSubmitted(.preflightUnavailable) }
    return enabled ? nil : .notSubmitted(.methodDisabled)
  }

  private func submit(_ request: Request) async -> Outcome {
    let method: PRWriteGitHubGraphQL.PullRequestMergeMethod =
      switch request.mergeMethod {
      case .merge: .merge
      case .squash: .squash
      case .rebase: .rebase
      }
    do {
      let response = try await client.perform(
        mutation: MergeMutation(
          pullRequestId: request.pullRequestID, expectedHeadOid: request.expectedHeadOid,
          mergeMethod: .case(method)))
      return Self.submissionOutcome(response, for: request)
    } catch let error as GitHubGraphQLClientError {
      switch error {
      case .authenticationRequired, .invalidAuthorizationToken, .httpStatus(401):
        return .rejected(.authenticationRequired)
      default:
        return .needsVerification
      }
    } catch {
      return .needsVerification
    }
  }

  private static func submissionOutcome(
    _ response: GraphQLResponse<MergeMutation>, for request: Request
  ) -> Outcome {
    guard response.source == .server else { return .needsVerification }

    let payload = response.data?.mergePullRequest
    let errors = response.errors ?? []
    if let pullRequest = payload?.pullRequest {
      let receiptPath = [mutationField, "pullRequest"]
      guard pullRequest.merged,
        pullRequest.id.utf8.elementsEqual(request.pullRequestID.utf8),
        uncontested([receiptPath + ["id"], receiptPath + ["merged"]], in: errors)
      else { return .needsVerification }
      return .confirmed(pullRequestID: pullRequest.id)
    }
    guard payload == nil, let first = errors.first, let reason = rejection(for: first),
      errors.dropFirst().allSatisfy({ rejection(for: $0) == reason })
    else { return .needsVerification }

    return .rejected(reason)
  }

  private static func isValidIdentifier(_ value: String) -> Bool {
    !value.isEmpty && !value.unicodeScalars.contains(where: invalidIdentifierCharacters.contains)
  }

  private static func uncontested(_ fields: [[String]], in errors: [GraphQLError]) -> Bool {
    let requiredPaths = fields.map { $0.map(PathComponent.field) }
    return errors.allSatisfy { error in
      guard let path = usablePath(of: error) else { return false }
      return requiredPaths.allSatisfy { required in
        !path.starts(with: required) && !required.starts(with: path)
      }
    }
  }

  private static func usablePath(of error: GraphQLError) -> [PathComponent]? {
    guard let rawPath = error["path"] as? [Any], let path = error.path,
      path.count == rawPath.count, case .some(.field) = path.first
    else { return nil }

    // Apollo can drop malformed segments or bridge a JSON boolean to an integer.
    let valid = zip(path, rawPath).allSatisfy { component, rawValue in
      switch component {
      case .field(let name):
        return name.wholeMatch(of: /[A-Za-z_][A-Za-z_0-9]*/) != nil
      case .index(let index):
        guard let number = rawValue as? NSNumber else { return false }
        return index >= 0 && CFGetTypeID(number) != CFBooleanGetTypeID()
      }
    }
    return valid ? path : nil
  }

  private static func rejection(for error: GraphQLError) -> Rejection? {
    guard error["path"] as? [String] == [mutationField] else { return nil }
    let types = [error["type"], error.extensions?["type"]].compactMap { $0 }
    let type = types.first as? String
    guard types.allSatisfy({ ($0 as? String) != nil && ($0 as? String) == type }) else {
      return nil
    }
    if error.message == headChangedMessage {
      return type == nil || type == "UNPROCESSABLE" ? .headChanged : nil
    }
    switch type {
    case "UNAUTHORIZED": return .authenticationRequired
    case "FORBIDDEN": return .forbidden
    case "NOT_FOUND": return .notFound
    default: return nil
    }
  }
}
