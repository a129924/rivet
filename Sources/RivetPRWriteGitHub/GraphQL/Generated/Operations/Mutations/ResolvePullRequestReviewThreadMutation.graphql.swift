// swift-format-ignore-file
// swiftlint:disable:next blanket_disable_command
// swiftlint:disable all
// @generated
// This file was automatically generated and should not be edited.

@_exported import ApolloAPI
@_spi(Execution) @_spi(Unsafe) import ApolloAPI

extension PRWriteGitHubGraphQL {
  nonisolated struct ResolvePullRequestReviewThreadMutation: GraphQLMutation {
    static let operationName: String = "ResolvePullRequestReviewThread"
    static let operationDocument: ApolloAPI.OperationDocument = .init(
      definition: .init(
        #"mutation ResolvePullRequestReviewThread($threadId: ID!) { resolveReviewThread(input: { threadId: $threadId }) { __typename thread { __typename id pullRequest { __typename id } isResolved } } }"#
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
        .field("resolveReviewThread", ResolveReviewThread?.self, arguments: ["input": ["threadId": .variable("threadId")]]),
      ] }
      static var __fulfilledFragments: [any ApolloAPI.SelectionSet.Type] { [
        ResolvePullRequestReviewThreadMutation.Data.self
      ] }

      /// Marks a review thread as resolved.
      var resolveReviewThread: ResolveReviewThread? { __data["resolveReviewThread"] }

      /// ResolveReviewThread
      ///
      /// Parent Type: `ResolveReviewThreadPayload`
      nonisolated struct ResolveReviewThread: PRWriteGitHubGraphQL.SelectionSet {
        let __data: DataDict
        init(_dataDict: DataDict) { __data = _dataDict }

        static var __parentType: any ApolloAPI.ParentType { PRWriteGitHubGraphQL.Objects.ResolveReviewThreadPayload }
        static var __selections: [ApolloAPI.Selection] { [
          .field("__typename", String.self),
          .field("thread", Thread?.self),
        ] }
        static var __fulfilledFragments: [any ApolloAPI.SelectionSet.Type] { [
          ResolvePullRequestReviewThreadMutation.Data.ResolveReviewThread.self
        ] }

        /// The thread to resolve.
        var thread: Thread? { __data["thread"] }

        /// ResolveReviewThread.Thread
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
            ResolvePullRequestReviewThreadMutation.Data.ResolveReviewThread.Thread.self
          ] }

          /// The Node ID of the PullRequestReviewThread object
          var id: PRWriteGitHubGraphQL.ID { __data["id"] }
          /// Identifies the pull request associated with this thread.
          var pullRequest: PullRequest { __data["pullRequest"] }
          /// Whether this thread has been resolved
          var isResolved: Bool { __data["isResolved"] }

          /// ResolveReviewThread.Thread.PullRequest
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
              ResolvePullRequestReviewThreadMutation.Data.ResolveReviewThread.Thread.PullRequest.self
            ] }

            /// The Node ID of the PullRequest object
            var id: PRWriteGitHubGraphQL.ID { __data["id"] }
          }
        }
      }
    }
  }

}
