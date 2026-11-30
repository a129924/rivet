// swift-format-ignore-file
// swiftlint:disable:next blanket_disable_command
// swiftlint:disable all
// @generated
// This file was automatically generated and should not be edited.

@_exported import ApolloAPI
@_spi(Execution) @_spi(Unsafe) import ApolloAPI

extension PRWriteGitHubGraphQL {
  nonisolated struct PullRequestReviewThreadUnresolvePreflightQuery: GraphQLQuery {
    static let operationName: String = "PullRequestReviewThreadUnresolvePreflight"
    static let operationDocument: ApolloAPI.OperationDocument = .init(
      definition: .init(
        #"query PullRequestReviewThreadUnresolvePreflight($threadId: ID!) { node(id: $threadId) { __typename ... on PullRequestReviewThread { id pullRequest { __typename id } isResolved viewerCanUnresolve } } }"#
      ))

    public var threadId: ID

    public init(threadId: ID) {
      self.threadId = threadId
    }

    @_spi(Unsafe) public var __variables: Variables? { ["threadId": threadId] }

    nonisolated struct Data: PRWriteGitHubGraphQL.SelectionSet {
      let __data: DataDict
      init(_dataDict: DataDict) { __data = _dataDict }

      static var __parentType: any ApolloAPI.ParentType { PRWriteGitHubGraphQL.Objects.Query }
      static var __selections: [ApolloAPI.Selection] { [
        .field("node", Node?.self, arguments: ["id": .variable("threadId")]),
      ] }
      static var __fulfilledFragments: [any ApolloAPI.SelectionSet.Type] { [
        PullRequestReviewThreadUnresolvePreflightQuery.Data.self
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
          .inlineFragment(AsPullRequestReviewThread.self),
        ] }
        static var __fulfilledFragments: [any ApolloAPI.SelectionSet.Type] { [
          PullRequestReviewThreadUnresolvePreflightQuery.Data.Node.self
        ] }

        var asPullRequestReviewThread: AsPullRequestReviewThread? { _asInlineFragment() }

        /// Node.AsPullRequestReviewThread
        ///
        /// Parent Type: `PullRequestReviewThread`
        nonisolated struct AsPullRequestReviewThread: PRWriteGitHubGraphQL.InlineFragment {
          let __data: DataDict
          init(_dataDict: DataDict) { __data = _dataDict }

          typealias RootEntityType = PullRequestReviewThreadUnresolvePreflightQuery.Data.Node
          static var __parentType: any ApolloAPI.ParentType { PRWriteGitHubGraphQL.Objects.PullRequestReviewThread }
          static var __selections: [ApolloAPI.Selection] { [
            .field("id", PRWriteGitHubGraphQL.ID.self),
            .field("pullRequest", PullRequest.self),
            .field("isResolved", Bool.self),
            .field("viewerCanUnresolve", Bool.self),
          ] }
          static var __fulfilledFragments: [any ApolloAPI.SelectionSet.Type] { [
            PullRequestReviewThreadUnresolvePreflightQuery.Data.Node.self,
            PullRequestReviewThreadUnresolvePreflightQuery.Data.Node.AsPullRequestReviewThread.self
          ] }

          /// The Node ID of the PullRequestReviewThread object
          var id: PRWriteGitHubGraphQL.ID { __data["id"] }
          /// Identifies the pull request associated with this thread.
          var pullRequest: PullRequest { __data["pullRequest"] }
          /// Whether this thread has been resolved
          var isResolved: Bool { __data["isResolved"] }
          /// Whether or not the viewer can unresolve this thread
          var viewerCanUnresolve: Bool { __data["viewerCanUnresolve"] }

          /// Node.AsPullRequestReviewThread.PullRequest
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
              PullRequestReviewThreadUnresolvePreflightQuery.Data.Node.AsPullRequestReviewThread.PullRequest.self
            ] }

            /// The Node ID of the PullRequest object
            var id: PRWriteGitHubGraphQL.ID { __data["id"] }
          }
        }
      }
    }
  }

}
