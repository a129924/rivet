// swift-format-ignore-file
// swiftlint:disable:next blanket_disable_command
// swiftlint:disable all
// @generated
// This file was automatically generated and should not be edited.

@_exported import ApolloAPI
@_spi(Execution) @_spi(Unsafe) import ApolloAPI

extension PRWriteGitHubGraphQL {
  nonisolated struct UnresolvePullRequestReviewThreadMutation: GraphQLMutation {
    static let operationName: String = "UnresolvePullRequestReviewThread"
    static let operationDocument: ApolloAPI.OperationDocument = .init(
      definition: .init(
        #"mutation UnresolvePullRequestReviewThread($threadId: ID!) { unresolveReviewThread(input: { threadId: $threadId }) { __typename thread { __typename id pullRequest { __typename id } isResolved } } }"#
      ))

    public var threadId: ID

    public init(threadId: ID) {
      self.threadId = threadId
    }

    @_spi(Unsafe) public var __variables: Variables? { ["threadId": threadId] }

    nonisolated struct Data: PRWriteGitHubGraphQL.SelectionSet {
      let __data: DataDict
      init(_dataDict: DataDict) { __data = _dataDict }

      static var __parentType: any ApolloAPI.ParentType { PRWriteGitHubGraphQL.Objects.Mutation }
      static var __selections: [ApolloAPI.Selection] { [
        .field("unresolveReviewThread", UnresolveReviewThread?.self, arguments: ["input": ["threadId": .variable("threadId")]]),
      ] }
      static var __fulfilledFragments: [any ApolloAPI.SelectionSet.Type] { [
        UnresolvePullRequestReviewThreadMutation.Data.self
      ] }

      /// Marks a review thread as unresolved.
      var unresolveReviewThread: UnresolveReviewThread? { __data["unresolveReviewThread"] }

      /// UnresolveReviewThread
      ///
      /// Parent Type: `UnresolveReviewThreadPayload`
      nonisolated struct UnresolveReviewThread: PRWriteGitHubGraphQL.SelectionSet {
        let __data: DataDict
        init(_dataDict: DataDict) { __data = _dataDict }

        static var __parentType: any ApolloAPI.ParentType { PRWriteGitHubGraphQL.Objects.UnresolveReviewThreadPayload }
        static var __selections: [ApolloAPI.Selection] { [
          .field("__typename", String.self),
          .field("thread", Thread?.self),
        ] }
        static var __fulfilledFragments: [any ApolloAPI.SelectionSet.Type] { [
          UnresolvePullRequestReviewThreadMutation.Data.UnresolveReviewThread.self
        ] }

        /// The thread to resolve.
        var thread: Thread? { __data["thread"] }

        /// UnresolveReviewThread.Thread
        ///
        /// Parent Type: `PullRequestReviewThread`
        nonisolated struct Thread: PRWriteGitHubGraphQL.SelectionSet {
          let __data: DataDict
          init(_dataDict: DataDict) { __data = _dataDict }

          static var __parentType: any ApolloAPI.ParentType { PRWriteGitHubGraphQL.Objects.PullRequestReviewThread }
          static var __selections: [ApolloAPI.Selection] { [
            .field("__typename", String.self),
            .field("id", PRWriteGitHubGraphQL.ID.self),
            .field("pullRequest", PullRequest.self),
            .field("isResolved", Bool.self),
          ] }
          static var __fulfilledFragments: [any ApolloAPI.SelectionSet.Type] { [
            UnresolvePullRequestReviewThreadMutation.Data.UnresolveReviewThread.Thread.self
          ] }

          /// The Node ID of the PullRequestReviewThread object
          var id: PRWriteGitHubGraphQL.ID { __data["id"] }
          /// Identifies the pull request associated with this thread.
          var pullRequest: PullRequest { __data["pullRequest"] }
          /// Whether this thread has been resolved
          var isResolved: Bool { __data["isResolved"] }

          /// UnresolveReviewThread.Thread.PullRequest
          ///
          /// Parent Type: `PullRequest`
          nonisolated struct PullRequest: PRWriteGitHubGraphQL.SelectionSet {
            let __data: DataDict
            init(_dataDict: DataDict) { __data = _dataDict }

            static var __parentType: any ApolloAPI.ParentType { PRWriteGitHubGraphQL.Objects.PullRequest }
            static var __selections: [ApolloAPI.Selection] { [
              .field("__typename", String.self),
              .field("id", PRWriteGitHubGraphQL.ID.self),
            ] }
            static var __fulfilledFragments: [any ApolloAPI.SelectionSet.Type] { [
              UnresolvePullRequestReviewThreadMutation.Data.UnresolveReviewThread.Thread.PullRequest.self
            ] }

            /// The Node ID of the PullRequest object
            var id: PRWriteGitHubGraphQL.ID { __data["id"] }
          }
        }
      }
    }
  }

}
