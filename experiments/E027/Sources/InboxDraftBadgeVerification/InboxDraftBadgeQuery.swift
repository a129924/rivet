import GitHubIntegration
import InboxExperimentSupport
import RivetPRInbox
import RivetPRInboxGitHub
import RivetPresentation

func loadInboxDraftBadges(
  using rest: any GitHubRestClient
) async -> InboxExperimentSession.LoadResult {
  let facade = PRInboxFacade(selfReviewSource: GitHubSelfReviewSource(rest: rest))
  guard case .success(let items) = await facade.refresh() else { return .unavailable }

  var rows: [PullRequestRowPresentation] = []
  rows.reserveCapacity(items.count)
  for item in items {
    guard !Task.isCancelled else { return .unavailable }
    let status = await readDraftStatus(for: item, using: rest)
    let repository = "\(item.owner)/\(item.repository)"
    rows.append(
      PullRequestRowPresentation(
        id: "\(repository)#\(item.number)", title: item.title, repositoryLabel: repository,
        numberLabel: "#\(item.number)", contextLabel: status == .draft ? "Draft" : nil))
  }
  guard !Task.isCancelled else { return .unavailable }
  return .success(rows)
}
