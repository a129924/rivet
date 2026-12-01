import GitHubIntegration
import InboxExperimentSupport
import InboxSearch
import RivetPRInbox
import RivetPRInboxGitHub
import RivetPresentation

enum InboxVerificationView: String, CaseIterable, Identifiable {
  case selfReview
  case needsReview

  var id: Self { self }

  var title: String {
    switch self {
    case .selfReview: "我開的 PR"
    case .needsReview: "Needs Review"
    }
  }
}

func loadInbox(
  _ view: InboxVerificationView, using rest: any GitHubRestClient
) async -> InboxExperimentSession.LoadResult {
  let facade =
    switch view {
    case .selfReview: PRInboxFacade(selfReviewSource: GitHubSelfReviewSource(rest: rest))
    case .needsReview: PRInboxFacade(source: ReviewRequestExperimentSource.make(rest: rest))
    }
  guard case .success(let items) = await facade.refresh() else { return .unavailable }
  return .success(
    items.map { item in
      let repository = "\(item.owner)/\(item.repository)"
      return PullRequestRowPresentation(
        id: "\(repository)#\(item.number)", title: item.title, repositoryLabel: repository,
        numberLabel: "#\(item.number)")
    })
}
