import GitHubIntegration
import RivetPRInbox

/// Shares E019's validated search adapter with other local experiments.
public enum ReviewRequestExperimentSource {
  public static func make(rest: any GitHubRestClient) -> any ReviewRequestSource {
    GitHubReviewRequestSource(rest: rest)
  }
}
