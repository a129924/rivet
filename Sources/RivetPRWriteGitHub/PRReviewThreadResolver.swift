import Apollo
import ApolloAPI
import CoreFoundation
import Foundation
import GitHubIntegration

package struct PRReviewThreadResolver: Sendable {
  package struct Request: Sendable {
    package let pullRequestID: String
    package let threadID: String

    package init(pullRequestID: String, threadID: String) {
      self.pullRequestID = pullRequestID
      self.threadID = threadID
    }
  }

  package enum Outcome: Sendable, Equatable {
    case confirmed(pullRequestID: String, threadID: String)
    case alreadyResolved(pullRequestID: String, threadID: String)
    case notSubmitted(NotSubmitted)
    case rejected(Rejection)
    case needsVerification
  }

  package enum UnresolveOutcome: Sendable, Equatable {
    case confirmed(pullRequestID: String, threadID: String)
    case alreadyUnresolved(pullRequestID: String, threadID: String)
    case notSubmitted(NotSubmitted)
    case rejected(Rejection)
    case needsVerification
  }

  package enum NotSubmitted: Sendable, Equatable {
    case invalidInput
    case cancelledBeforeSubmission
    case targetMismatch
    case permissionDenied
    case preflightUnavailable
  }

  package enum Rejection: Sendable, Equatable {
    case authenticationRequired
    case forbidden
    case notFound
  }

  private static let invalidIDCharacters = CharacterSet.whitespacesAndNewlines.union(
    .controlCharacters)
  private static let mutationField = "resolveReviewThread"
  private static let unresolveMutationField = "unresolveReviewThread"
  private let client: any GitHubGraphQLServing

  package init(client: any GitHubGraphQLServing) {
    self.client = client
  }

  package func resolve(_ request: Request) async -> Outcome {
    guard Self.isValidID(request.pullRequestID), Self.isValidID(request.threadID) else {
      return .notSubmitted(.invalidInput)
    }
    guard !Task.isCancelled else { return .notSubmitted(.cancelledBeforeSubmission) }

    let response: GraphQLResponse<PRWriteGitHubGraphQL.PullRequestReviewThreadResolvePreflightQuery>
    do {
      response = try await client.fetch(
        query: PRWriteGitHubGraphQL.PullRequestReviewThreadResolvePreflightQuery(
          threadId: request.threadID))
    } catch {
      let clientCancelled = error is CancellationError || (error as? URLError)?.code == .cancelled
      if Task.isCancelled || clientCancelled {
        return .notSubmitted(.cancelledBeforeSubmission)
      }
      return .notSubmitted(.preflightUnavailable)
    }

    guard !Task.isCancelled else { return .notSubmitted(.cancelledBeforeSubmission) }
    if let outcome = Self.preflightOutcome(response, for: request) { return outcome }
    guard !Task.isCancelled else { return .notSubmitted(.cancelledBeforeSubmission) }
    return await submit(request)
  }

  private static func preflightOutcome(
    _ response: GraphQLResponse<PRWriteGitHubGraphQL.PullRequestReviewThreadResolvePreflightQuery>,
    for request: Request
  ) -> Outcome? {
    let errors = response.errors ?? []
    guard response.source == .server, let node = response.data?.node,
      uncontested([["node", "__typename"]], in: errors)
    else { return .notSubmitted(.preflightUnavailable) }

    guard let thread = node.asPullRequestReviewThread else { return .notSubmitted(.targetMismatch) }
    guard
      uncontested(
        [["node", "id"], ["node", "pullRequest", "id"], ["node", "isResolved"]], in: errors)
    else { return .notSubmitted(.preflightUnavailable) }
    guard
      thread.id.utf8.elementsEqual(request.threadID.utf8),
      thread.pullRequest.id.utf8.elementsEqual(request.pullRequestID.utf8)
    else { return .notSubmitted(.targetMismatch) }

    if thread.isResolved {
      return .alreadyResolved(pullRequestID: thread.pullRequest.id, threadID: thread.id)
    }
    guard uncontested([["node", "viewerCanResolve"]], in: errors) else {
      return .notSubmitted(.preflightUnavailable)
    }
    guard thread.viewerCanResolve else { return .notSubmitted(.permissionDenied) }
    return nil
  }

  private func submit(_ request: Request) async -> Outcome {
    do {
      let response = try await client.perform(
        mutation: PRWriteGitHubGraphQL.ResolvePullRequestReviewThreadMutation(
          threadId: request.threadID))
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
    _ response: GraphQLResponse<PRWriteGitHubGraphQL.ResolvePullRequestReviewThreadMutation>,
    for request: Request
  ) -> Outcome {
    guard response.source == .server else { return .needsVerification }

    let errors = response.errors ?? []
    let payload = response.data?.resolveReviewThread
    let threadPath = [mutationField, "thread"]
    if let thread = payload?.thread, thread.isResolved {
      let matchingThread = thread.id.utf8.elementsEqual(request.threadID.utf8)
      let matchingPR = thread.pullRequest.id.utf8.elementsEqual(request.pullRequestID.utf8)
      let receiptFields = [
        threadPath + ["id"], threadPath + ["pullRequest", "id"], threadPath + ["isResolved"],
      ]
      if matchingThread && matchingPR && uncontested(receiptFields, in: errors) {
        return .confirmed(pullRequestID: thread.pullRequest.id, threadID: thread.id)
      }
    }
    guard payload == nil, let reason = rejection(in: errors, root: mutationField) else {
      return .needsVerification
    }

    return .rejected(reason)
  }

  package func unresolve(_ request: Request) async -> UnresolveOutcome {
    guard Self.isValidID(request.pullRequestID), Self.isValidID(request.threadID) else {
      return .notSubmitted(.invalidInput)
    }
    guard !Task.isCancelled else { return .notSubmitted(.cancelledBeforeSubmission) }

    let response:
      GraphQLResponse<PRWriteGitHubGraphQL.PullRequestReviewThreadUnresolvePreflightQuery>
    do {
      response = try await client.fetch(
        query: PRWriteGitHubGraphQL.PullRequestReviewThreadUnresolvePreflightQuery(
          threadId: request.threadID))
    } catch {
      let clientCancelled = error is CancellationError || (error as? URLError)?.code == .cancelled
      if Task.isCancelled || clientCancelled {
        return .notSubmitted(.cancelledBeforeSubmission)
      }
      return .notSubmitted(.preflightUnavailable)
    }

    guard !Task.isCancelled else { return .notSubmitted(.cancelledBeforeSubmission) }
    if let outcome = Self.unresolvePreflightOutcome(response, for: request) { return outcome }
    guard !Task.isCancelled else { return .notSubmitted(.cancelledBeforeSubmission) }
    return await submitUnresolve(request)
  }

  private static func unresolvePreflightOutcome(
    _ response: GraphQLResponse<
      PRWriteGitHubGraphQL.PullRequestReviewThreadUnresolvePreflightQuery
    >,
    for request: Request
  ) -> UnresolveOutcome? {
    let errors = response.errors ?? []
    guard response.source == .server, let node = response.data?.node,
      uncontested([["node", "__typename"]], in: errors)
    else { return .notSubmitted(.preflightUnavailable) }

    guard let thread = node.asPullRequestReviewThread else { return .notSubmitted(.targetMismatch) }
    guard
      uncontested(
        [["node", "id"], ["node", "pullRequest", "id"], ["node", "isResolved"]], in: errors)
    else { return .notSubmitted(.preflightUnavailable) }
    guard
      thread.id.utf8.elementsEqual(request.threadID.utf8),
      thread.pullRequest.id.utf8.elementsEqual(request.pullRequestID.utf8)
    else { return .notSubmitted(.targetMismatch) }

    if !thread.isResolved {
      return .alreadyUnresolved(pullRequestID: thread.pullRequest.id, threadID: thread.id)
    }
    guard uncontested([["node", "viewerCanUnresolve"]], in: errors) else {
      return .notSubmitted(.preflightUnavailable)
    }
    guard thread.viewerCanUnresolve else { return .notSubmitted(.permissionDenied) }
    return nil
  }

  private func submitUnresolve(_ request: Request) async -> UnresolveOutcome {
    do {
      let response = try await client.perform(
        mutation: PRWriteGitHubGraphQL.UnresolvePullRequestReviewThreadMutation(
          threadId: request.threadID))
      return Self.unresolveSubmissionOutcome(response, for: request)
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

  private static func unresolveSubmissionOutcome(
    _ response: GraphQLResponse<PRWriteGitHubGraphQL.UnresolvePullRequestReviewThreadMutation>,
    for request: Request
  ) -> UnresolveOutcome {
    guard response.source == .server else { return .needsVerification }

    let errors = response.errors ?? []
    let payload = response.data?.unresolveReviewThread
    let threadPath = [unresolveMutationField, "thread"]
    if let thread = payload?.thread, !thread.isResolved {
      let matchingThread = thread.id.utf8.elementsEqual(request.threadID.utf8)
      let matchingPR = thread.pullRequest.id.utf8.elementsEqual(request.pullRequestID.utf8)
      let receiptFields = [
        threadPath + ["id"], threadPath + ["pullRequest", "id"], threadPath + ["isResolved"],
      ]
      if matchingThread && matchingPR && uncontested(receiptFields, in: errors) {
        return .confirmed(pullRequestID: thread.pullRequest.id, threadID: thread.id)
      }
    }
    guard payload == nil, let reason = rejection(in: errors, root: unresolveMutationField) else {
      return .needsVerification
    }
    return .rejected(reason)
  }

  private static func isValidID(_ id: String) -> Bool {
    !id.isEmpty && !id.unicodeScalars.contains(where: invalidIDCharacters.contains)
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

  private static func rejection(in errors: [GraphQLError], root: String) -> Rejection? {
    guard let firstError = errors.first, let reason = rejection(for: firstError, root: root),
      errors.dropFirst().allSatisfy({ rejection(for: $0, root: root) == reason })
    else { return nil }
    return reason
  }

  private static func rejection(for error: GraphQLError, root: String) -> Rejection? {
    let types = [error["type"], error.extensions?["type"]].compactMap { $0 }
    guard error["path"] as? [String] == [root],
      let type = types.first as? String, types.allSatisfy({ ($0 as? String) == type })
    else { return nil }
    switch type {
    case "FORBIDDEN": return .forbidden
    case "UNAUTHORIZED": return .authenticationRequired
    case "NOT_FOUND": return .notFound
    default: return nil
    }
  }
}
