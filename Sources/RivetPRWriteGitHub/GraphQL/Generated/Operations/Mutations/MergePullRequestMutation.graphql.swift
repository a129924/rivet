// swift-format-ignore-file
// swiftlint:disable:next blanket_disable_command
// swiftlint:disable all
// @generated
// This file was automatically generated and should not be edited.

@_exported import ApolloAPI
@_spi(Execution) @_spi(Unsafe) import ApolloAPI

extension PRWriteGitHubGraphQL {
  nonisolated struct MergePullRequestMutation: GraphQLMutation {
    static let operationName: String = "MergePullRequest"
    static let operationDocument: ApolloAPI.OperationDocument = .init(
      definition: .init(
        #"mutation MergePullRequest($pullRequestId: ID!, $expectedHeadOid: GitObjectID!, $mergeMethod: PullRequestMergeMethod!) { mergePullRequest( input: { pullRequestId: $pullRequestId expectedHeadOid: $expectedHeadOid mergeMethod: $mergeMethod } ) { __typename pullRequest { __typename id merged } } }"#
      ))

    public var pullRequestId: ID
    public var expectedHeadOid: GitObjectID
    public var mergeMethod: GraphQLEnum<PullRequestMergeMethod>

    public init(
      pullRequestId: ID,
      expectedHeadOid: GitObjectID,
      mergeMethod: GraphQLEnum<PullRequestMergeMethod>
    ) {
      self.pullRequestId = pullRequestId
      self.expectedHeadOid = expectedHeadOid
      self.mergeMethod = mergeMethod
    }

    @_spi(Unsafe) public var __variables: Variables? { [
      "pullRequestId": pullRequestId,
      "expectedHeadOid": expectedHeadOid,
      "mergeMethod": mergeMethod
    ] }

    nonisolated struct Data: PRWriteGitHubGraphQL.SelectionSet {
      let __data: DataDict
      init(_dataDict: DataDict) { __data = _dataDict }

      static var __parentType: any ApolloAPI.ParentType { PRWriteGitHubGraphQL.Objects.Mutation }
      static var __selections: [ApolloAPI.Selection] { [
        .field("mergePullRequest", MergePullRequest?.self, arguments: ["input": [
          "pullRequestId": .variable("pullRequestId"),
          "expectedHeadOid": .variable("expectedHeadOid"),
          "mergeMethod": .variable("mergeMethod")
        ]]),
      ] }
      static var __fulfilledFragments: [any ApolloAPI.SelectionSet.Type] { [
        MergePullRequestMutation.Data.self
      ] }

      /// Merge a pull request.
      ///
      /// > [!NOTE]
      /// > We recommend using the [asynchronous merge REST
      /// API](${externalDocsUrl}/rest/pulls/pulls#merge-a-pull-request-asynchronously) instead.
      /// > This mutation does not support stacked pull requests.
      var mergePullRequest: MergePullRequest? { __data["mergePullRequest"] }

      /// MergePullRequest
      ///
      /// Parent Type: `MergePullRequestPayload`
      nonisolated struct MergePullRequest: PRWriteGitHubGraphQL.SelectionSet {
        let __data: DataDict
        init(_dataDict: DataDict) { __data = _dataDict }

        static var __parentType: any ApolloAPI.ParentType { PRWriteGitHubGraphQL.Objects.MergePullRequestPayload }
        static var __selections: [ApolloAPI.Selection] { [
          .field("__typename", String.self),
          .field("pullRequest", PullRequest?.self),
        ] }
        static var __fulfilledFragments: [any ApolloAPI.SelectionSet.Type] { [
          MergePullRequestMutation.Data.MergePullRequest.self
        ] }

        /// The pull request that was merged.
        var pullRequest: PullRequest? { __data["pullRequest"] }

        /// MergePullRequest.PullRequest
        ///
        /// Parent Type: `PullRequest`
        nonisolated struct PullRequest: PRWriteGitHubGraphQL.SelectionSet {
          let __data: DataDict
          init(_dataDict: DataDict) { __data = _dataDict }

          static var __parentType: any ApolloAPI.ParentType { PRWriteGitHubGraphQL.Objects.PullRequest }
          static var __selections: [ApolloAPI.Selection] { [
            .field("__typename", String.self),
            .field("id", PRWriteGitHubGraphQL.ID.self),
            .field("merged", Bool.self),
          ] }
          static var __fulfilledFragments: [any ApolloAPI.SelectionSet.Type] { [
            MergePullRequestMutation.Data.MergePullRequest.PullRequest.self
          ] }

          /// The Node ID of the PullRequest object
          var id: PRWriteGitHubGraphQL.ID { __data["id"] }
          /// Whether or not the pull request was merged.
          var merged: Bool { __data["merged"] }
        }
      }
    }
  }

}
