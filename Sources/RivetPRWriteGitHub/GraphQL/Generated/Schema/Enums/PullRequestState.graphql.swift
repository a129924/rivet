// swift-format-ignore-file
// swiftlint:disable:next blanket_disable_command
// swiftlint:disable all
// @generated
// This file was automatically generated and should not be edited.

@_spi(Internal) import ApolloAPI

extension PRWriteGitHubGraphQL {
  /// The possible states of a pull request.
  nonisolated enum PullRequestState: String, EnumType {
    /// A pull request that has been closed without being merged.
    case closed = "CLOSED"
    /// A pull request that has been closed by being merged.
    case merged = "MERGED"
    /// A pull request that is still open.
    case open = "OPEN"
  }

}
