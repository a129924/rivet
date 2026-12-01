import Foundation
import GitHubIntegration
import RivetHTTPClient

enum NeedsReviewScenario: String, CaseIterable, Identifiable {
  case candidates, reordered, withdrawn, empty, failure, pageFailure, incomplete

  var id: Self { self }

  var title: String {
    switch self {
    case .candidates: "混合審閱關係"
    case .reordered: "第二頁成功並重排"
    case .withdrawn: "撤回已選 PR 的指派"
    case .empty: "空清單"
    case .failure: "查詢失敗"
    case .pageFailure: "第二頁失敗"
    case .incomplete: "搜尋結果不完整"
    }
  }

  fileprivate var hasSecondPage: Bool { self == .reordered || self == .pageFailure }
}

actor InboxNeedsReviewFixtureREST: GitHubRestClient {
  private enum FixtureError: Error { case unexpectedRequest }

  private enum Search: String {
    case direct = "is:pr is:open user-review-requested:@me"
    case selfReview = "is:pr is:open author:rivet-viewer"
  }

  private let scenario: NeedsReviewScenario
  private let onSecondPage: @Sendable () async -> Void
  private(set) var requests: [URL] = []

  init(
    scenario: NeedsReviewScenario = .candidates,
    onSecondPage: @escaping @Sendable () async -> Void = {}
  ) {
    self.scenario = scenario
    self.onSecondPage = onSecondPage
  }

  func executeGet(_ request: HTTPRequest) async throws -> HTTPResponse {
    let url = request.url.value
    requests.append(url)
    guard request.method == .get, url.scheme == "https", url.host == "api.github.com" else {
      throw FixtureError.unexpectedRequest
    }
    switch url.path {
    case "/user" where url.query == nil:
      return try json(["login": "rivet-viewer"], headers: HTTPHeaders())
    case "/search/issues":
      return try await search(url)
    default:
      throw FixtureError.unexpectedRequest
    }
  }

  func executePost(_ request: HTTPRequest) throws -> HTTPResponse {
    throw FixtureError.unexpectedRequest
  }

  func executePut(_ request: HTTPRequest) throws -> HTTPResponse {
    throw FixtureError.unexpectedRequest
  }

  func executePatch(_ request: HTTPRequest) throws -> HTTPResponse {
    throw FixtureError.unexpectedRequest
  }

  private func search(_ url: URL) async throws -> HTTPResponse {
    guard var components = URLComponents(url: url, resolvingAgainstBaseURL: false),
      let parameters = components.queryItems,
      let query = parameters.first(where: { $0.name == "q" })?.value,
      let search = Search(rawValue: query)
    else { throw FixtureError.unexpectedRequest }

    let firstPage = [
      URLQueryItem(name: "q", value: search.rawValue),
      URLQueryItem(name: "per_page", value: "100"),
    ]
    let secondPage = firstPage + [URLQueryItem(name: "page", value: "2")]

    if search == .selfReview {
      guard parameters.count == firstPage.count, firstPage.allSatisfy(parameters.contains) else {
        throw FixtureError.unexpectedRequest
      }
      let items = SamplePullRequest.dataset.filter { $0.isOpen && $0.author == "rivet-viewer" }
      return try page(items, total: items.count)
    }

    let items = reviewMatches()
    let followsNextLink =
      parameters.count == secondPage.count && secondPage.allSatisfy(parameters.contains)
    if followsNextLink && scenario.hasSecondPage {
      await onSecondPage()
      return scenario == .pageFailure
        ? unavailable : try page(items.dropFirst(), total: items.count)
    }

    guard parameters.count == firstPage.count, firstPage.allSatisfy(parameters.contains) else {
      throw FixtureError.unexpectedRequest
    }
    if scenario == .failure { return unavailable }
    if scenario.hasSecondPage {
      components.queryItems = secondPage
      guard let next = components.url else { throw FixtureError.unexpectedRequest }
      return try page(
        items.prefix(1), total: items.count,
        headers: HTTPHeaders(["Link": "<\(next)>; rel=\"next\""]))
    }
    return try page(items, total: items.count, incomplete: scenario == .incomplete)
  }

  private func reviewMatches() -> [SamplePullRequest] {
    let direct = SamplePullRequest.dataset.filter { $0.isOpen && $0.attention == .direct }
    switch scenario {
    case .empty: return []
    case .withdrawn: return direct.filter { $0.repository != "bob/ui" }
    case .reordered: return Array(direct.suffix(1)) + direct.dropLast()
    default: return direct
    }
  }

  private var unavailable: HTTPResponse {
    HTTPResponse(statusCode: 503, headers: HTTPHeaders(), body: Data())
  }

  private func page(
    _ items: some Sequence<SamplePullRequest>, total: Int,
    incomplete: Bool = false, headers: HTTPHeaders = HTTPHeaders()
  ) throws -> HTTPResponse {
    try json(
      [
        "items": items.map(\.payload), "total_count": total, "incomplete_results": incomplete,
      ],
      headers: headers)
  }

  private func json(_ fields: [String: Any], headers: HTTPHeaders) throws -> HTTPResponse {
    HTTPResponse(
      statusCode: 200, headers: headers, body: try JSONSerialization.data(withJSONObject: fields))
  }
}

private struct SamplePullRequest: Sendable {
  enum Attention: Sendable {
    case direct, teamOnly, mentionOnly, withdrawn, none
  }

  let repository: String
  let number: Int
  let title: String
  let author: String
  var attention: Attention = .none
  var isOpen = true
  var isDraft = false

  var payload: [String: Any] {
    [
      "repository_url": "https://api.github.com/repos/\(repository)",
      "number": number, "title": title, "state": isOpen ? "open" : "closed",
      "user": ["login": author], "pull_request": [String: String](), "draft": isDraft,
    ]
  }

  static let dataset: [Self] = [
    Self(
      repository: "alice/core", number: 42, title: "更新查詢索引", author: "alice", attention: .direct),
    Self(repository: "bob/ui", number: 42, title: "調整原生側欄", author: "bob", attention: .direct),
    Self(
      repository: "sample/docs", number: 7, title: "補上驗收說明", author: "casey", attention: .direct),
    Self(
      repository: "sample/team", number: 10, title: "僅團隊指派", author: "casey", attention: .teamOnly),
    Self(
      repository: "sample/mention", number: 11, title: "僅個人提及", author: "bob",
      attention: .mentionOnly),
    Self(
      repository: "sample/withdrawn", number: 12, title: "已撤回指派", author: "bob",
      attention: .withdrawn),
    Self(
      repository: "sample/closed", number: 13, title: "已關閉的審閱指派", author: "alice",
      attention: .direct, isOpen: false),
    Self(repository: "rivet-viewer/work", number: 8, title: "整理自查工作", author: "rivet-viewer"),
    Self(
      repository: "sample/self", number: 11, title: "保留自查草稿", author: "rivet-viewer", isDraft: true),
    Self(
      repository: "sample/self", number: 12, title: "已關閉的自查", author: "rivet-viewer", isOpen: false),
  ]
}
