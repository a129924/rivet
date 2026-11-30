// swift-format-ignore-file
// swiftlint:disable:next blanket_disable_command
// swiftlint:disable all
// @generated
// This file was automatically generated and should not be edited.

@_spi(Internal) import ApolloAPI

extension PRWriteGitHubGraphQL {
  /// Represents available types of methods to use when merging a pull request.
  nonisolated enum PullRequestMergeMethod: String, EnumType {
    /// Add all commits from the head branch to the base branch with a merge commit.
    case merge = "MERGE"
    /// Add all commits from the head branch onto the base branch individually.
    case rebase = "REBASE"
    /// Combine all commits from the head branch into a single commit in the base branch.
    case squash = "SQUASH"
  }

}
