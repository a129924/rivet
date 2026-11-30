// swift-format-ignore-file
// swiftlint:disable:next blanket_disable_command
// swiftlint:disable all
// @generated
// This file was automatically generated and should not be edited.

@_exported import ApolloAPI
@_spi(Execution) @_spi(Unsafe) import ApolloAPI

extension PRWriteGitHubGraphQL {
  nonisolated struct PullRequestMergePreflightQuery: GraphQLQuery {
    static let operationName: String = "PullRequestMergePreflight"
    static let operationDocument: ApolloAPI.OperationDocument = .init(
      definition: .init(
        #"query PullRequestMergePreflight($pullRequestId: ID!) { node(id: $pullRequestId) { __typename ... on PullRequest { id state merged isDraft headRefOid isMergeQueueEnabled isInMergeQueue stack { __typename id } mergeStateStatus repository { __typename mergeCommitAllowed squashMergeAllowed rebaseMergeAllowed } } } }"#
      ))

    public var pullRequestId: ID

    public init(pullRequestId: ID) {
      self.pullRequestId = pullRequestId
    }

    @_spi(Unsafe) public var __variables: Variables? { ["pullRequestId": pullRequestId] }

    nonisolated struct Data: PRWriteGitHubGraphQL.SelectionSet {
      let __data: DataDict
      init(_dataDict: DataDict) { __data = _dataDict }

      static var __parentType: any ApolloAPI.ParentType { PRWriteGitHubGraphQL.Objects.Query }
      static var __selections: [ApolloAPI.Selection] { [
        .field("node", Node?.self, arguments: ["id": .variable("pullRequestId")]),
      ] }
      static var __fulfilledFragments: [any ApolloAPI.SelectionSet.Type] { [
        PullRequestMergePreflightQuery.Data.self
      ] }

      /// Fetches an object given its ID.
      var node: Node? { __data["node"] }

      /// Node
      ///
      /// Parent Type: `Node`
      nonisolated struct Node: PRWriteGitHubGraphQL.SelectionSet {
        let __data: DataDict
        init(_dataDict: DataDict) { __data = _dataDict }

        static var __parentType: any ApolloAPI.ParentType { PRWriteGitHubGraphQL.Interfaces.Node }
        static var __selections: [ApolloAPI.Selection] { [
          .field("__typename", String.self),
          .inlineFragment(AsPullRequest.self),
        ] }
        static var __fulfilledFragments: [any ApolloAPI.SelectionSet.Type] { [
          PullRequestMergePreflightQuery.Data.Node.self
        ] }

        var asPullRequest: AsPullRequest? { _asInlineFragment() }

        /// Node.AsPullRequest
        ///
        /// Parent Type: `PullRequest`
        nonisolated struct AsPullRequest: PRWriteGitHubGraphQL.InlineFragment {
          let __data: DataDict
          init(_dataDict: DataDict) { __data = _dataDict }

          typealias RootEntityType = PullRequestMergePreflightQuery.Data.Node
          static var __parentType: any ApolloAPI.ParentType { PRWriteGitHubGraphQL.Objects.PullRequest }
          static var __selections: [ApolloAPI.Selection] { [
            .field("id", PRWriteGitHubGraphQL.ID.self),
            .field("state", GraphQLEnum<PRWriteGitHubGraphQL.PullRequestState>.self),
            .field("merged", Bool.self),
            .field("isDraft", Bool.self),
            .field("headRefOid", PRWriteGitHubGraphQL.GitObjectID.self),
            .field("isMergeQueueEnabled", Bool.self),
            .field("isInMergeQueue", Bool.self),
            .field("stack", Stack?.self),
            .field("mergeStateStatus", GraphQLEnum<PRWriteGitHubGraphQL.MergeStateStatus>.self),
            .field("repository", Repository.self),
          ] }
          static var __fulfilledFragments: [any ApolloAPI.SelectionSet.Type] { [
            PullRequestMergePreflightQuery.Data.Node.self,
            PullRequestMergePreflightQuery.Data.Node.AsPullRequest.self
          ] }

          /// The Node ID of the PullRequest object
          var id: PRWriteGitHubGraphQL.ID { __data["id"] }
          /// Identifies the state of the pull request.
          var state: GraphQLEnum<PRWriteGitHubGraphQL.PullRequestState> { __data["state"] }
          /// Whether or not the pull request was merged.
          var merged: Bool { __data["merged"] }
          /// Identifies if the pull request is a draft.
          var isDraft: Bool { __data["isDraft"] }
          /// Identifies the oid of the head ref associated with the pull request, even if the ref has been deleted.
          var headRefOid: PRWriteGitHubGraphQL.GitObjectID { __data["headRefOid"] }
          /// Indicates whether the pull request's base ref has a merge queue enabled.
          var isMergeQueueEnabled: Bool { __data["isMergeQueueEnabled"] }
          /// Indicates whether the pull request is in a merge queue
          var isInMergeQueue: Bool { __data["isInMergeQueue"] }
          /// The stack this Pull Request belongs to, or null if it is not part of a stack
          var stack: Stack? { __data["stack"] }
          /// Detailed information about the current pull request merge state status.
          var mergeStateStatus: GraphQLEnum<PRWriteGitHubGraphQL.MergeStateStatus> { __data["mergeStateStatus"] }
          /// The repository associated with this node.
          var repository: Repository { __data["repository"] }

          /// Node.AsPullRequest.Stack
          ///
          /// Parent Type: `PullRequestStack`
          nonisolated struct Stack: PRWriteGitHubGraphQL.SelectionSet {
            let __data: DataDict
            init(_dataDict: DataDict) { __data = _dataDict }

            static var __parentType: any ApolloAPI.ParentType { PRWriteGitHubGraphQL.Objects.PullRequestStack }
            static var __selections: [ApolloAPI.Selection] { [
              .field("__typename", String.self),
              .field("id", PRWriteGitHubGraphQL.ID.self),
            ] }
            static var __fulfilledFragments: [any ApolloAPI.SelectionSet.Type] { [
              PullRequestMergePreflightQuery.Data.Node.AsPullRequest.Stack.self
            ] }

            /// The Node ID of the PullRequestStack object
            var id: PRWriteGitHubGraphQL.ID { __data["id"] }
          }

          /// Node.AsPullRequest.Repository
          ///
          /// Parent Type: `Repository`
          nonisolated struct Repository: PRWriteGitHubGraphQL.SelectionSet {
            let __data: DataDict
            init(_dataDict: DataDict) { __data = _dataDict }

            static var __parentType: any ApolloAPI.ParentType { PRWriteGitHubGraphQL.Objects.Repository }
            static var __selections: [ApolloAPI.Selection] { [
              .field("__typename", String.self),
              .field("mergeCommitAllowed", Bool.self),
              .field("squashMergeAllowed", Bool.self),
              .field("rebaseMergeAllowed", Bool.self),
            ] }
            static var __fulfilledFragments: [any ApolloAPI.SelectionSet.Type] { [
              PullRequestMergePreflightQuery.Data.Node.AsPullRequest.Repository.self
            ] }

            /// Whether or not PRs are merged with a merge commit on this repository.
            var mergeCommitAllowed: Bool { __data["mergeCommitAllowed"] }
            /// Whether or not squash-merging is enabled on this repository.
            var squashMergeAllowed: Bool { __data["squashMergeAllowed"] }
            /// Whether or not rebase-merging is enabled on this repository.
            var rebaseMergeAllowed: Bool { __data["rebaseMergeAllowed"] }
          }
        }
      }
    }
  }

}
