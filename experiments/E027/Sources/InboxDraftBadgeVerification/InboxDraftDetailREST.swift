import Foundation
import GitHubIntegration
import RivetHTTPClient
import RivetPRInbox

enum InboxDraftStatus: Equatable, Sendable {
  case draft
  case ready
  case unknown
}

func readDraftStatus(
  for item: InboxItem, using rest: any GitHubRestClient
) async -> InboxDraftStatus {
  var endpoint = URLComponents()
  endpoint.scheme = "https"
  endpoint.host = "api.github.com"
  endpoint.path = "/repos/\(item.owner)/\(item.repository)/pulls/\(item.number)"
  guard let url = endpoint.url, let requestURL = try? HTTPURL(url) else { return .unknown }

  let headers = HTTPHeaders(["Accept": "application/vnd.github+json"])
  guard let response = try? await rest.get(url: requestURL, headers: headers, body: nil),
    response.statusCode == 200,
    let detail = try? JSONDecoder().decode(DraftDetail.self, from: response.body),
    detail.number == item.number,
    detail.base.repo.fullName.utf8.allSatisfy({ $0 < 128 }),
    detail.base.repo.fullName.lowercased() == "\(item.owner)/\(item.repository)".lowercased(),
    let isDraft = detail.draft
  else { return .unknown }

  return isDraft ? .draft : .ready
}

private struct DraftDetail: Decodable {
  let number: Int
  let base: Base
  let draft: Bool?

  struct Base: Decodable {
    let repo: DraftDetailRepository
  }
}

private struct DraftDetailRepository: Decodable {
  let fullName: String

  enum CodingKeys: String, CodingKey {
    case fullName = "full_name"
  }
}
