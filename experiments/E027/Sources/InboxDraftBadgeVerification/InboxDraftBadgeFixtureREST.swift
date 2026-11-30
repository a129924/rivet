import Foundation
import GitHubIntegration
import RivetHTTPClient

enum InboxDraftFixture: String, CaseIterable, Identifiable {
  case candidates, readyAfterRefresh, unknownAfterRefresh, searchFailure

  var id: Self { self }

  var label: String {
    switch self {
    case .candidates: "混合 Draft 狀態"
    case .readyAfterRefresh: "轉為非 Draft 並重排"
    case .unknownAfterRefresh: "詳情失敗並重排"
    case .searchFailure: "候選查詢失敗"
    }
  }

  fileprivate var items: [SamplePullRequest] {
    switch self {
    case .candidates: SamplePullRequest.allCases
    case .readyAfterRefresh, .unknownAfterRefresh: [.missing, .core, .sidebar]
    case .searchFailure: []
    }
  }
}

enum SamplePullRequest: String, CaseIterable {
  case core
  case sidebar = "ui"
  case missing, null, wrongType, malformed, unavailable, transport, wrongRepo, wrongNumber,
    wrongField

  var number: Int {
    switch self {
    case .core, .sidebar: 42
    case .missing: 17
    case .null: 18
    case .wrongType: 19
    case .malformed: 20
    case .unavailable: 21
    case .transport: 22
    case .wrongRepo: 23
    case .wrongNumber: 24
    case .wrongField: 25
    }
  }

  var title: String {
    switch self {
    case .core: "更新查詢索引"
    case .sidebar: "調整原生側欄"
    case .missing: "簡化列標頭"
    case .null: "調整空清單間距"
    case .wrongType: "整理偏好設定"
    case .malformed: "修正統計欄位"
    case .unavailable: "補充錯誤文案"
    case .transport: "更新網路設定"
    case .wrongRepo: "整理版面樣式"
    case .wrongNumber: "更新鍵盤提示"
    case .wrongField: "調整縮排"
    }
  }

  var repo: String { "sample/\(rawValue)" }
  var detailPath: String { "/repos/\(repo)/pulls/\(number)" }

  var discoveryItem: [String: Any] {
    [
      "repository_url": "https://api.github.com/repos/\(repo)",
      "number": number, "title": title, "state": "open",
      "user": ["login": "sample"], "pull_request": [String: String](),
    ]
  }
}

actor InboxDraftBadgeFixtureREST: GitHubRestClient {
  enum FixtureError: Error { case unexpectedRequest, transport }

  let fixture: InboxDraftFixture
  private(set) var detailPaths: [String] = []

  init(fixture: InboxDraftFixture) {
    self.fixture = fixture
  }

  func executeGet(_ request: HTTPRequest) throws -> HTTPResponse {
    let url = request.url.value
    guard request.method == .get, url.scheme == "https", url.host == "api.github.com" else {
      throw FixtureError.unexpectedRequest
    }

    switch url.path {
    case "/user":
      return try response(["login": "sample"])
    case "/search/issues":
      guard fixture != .searchFailure else { return unavailable }
      return try response([
        "items": fixture.items.map(\.discoveryItem),
        "total_count": fixture.items.count, "incomplete_results": false,
      ])
    default:
      guard url.query == nil,
        let item = fixture.items.first(where: { $0.detailPath == url.path })
      else { throw FixtureError.unexpectedRequest }
      detailPaths.append(url.path)
      return try detail(item)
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

  private func detail(_ item: SamplePullRequest) throws -> HTTPResponse {
    if item == .unavailable || (item == .sidebar && fixture == .unknownAfterRefresh) {
      return unavailable
    }
    if item == .transport { throw FixtureError.transport }
    if item == .malformed {
      return HTTPResponse(statusCode: 200, headers: HTTPHeaders(), body: Data("{".utf8))
    }

    let draftValues: [SamplePullRequest: Any] = [
      .core: false, .sidebar: fixture != .readyAfterRefresh, .null: NSNull(),
      .wrongType: "true", .wrongRepo: true, .wrongNumber: true, .wrongField: true,
    ]
    let repository = item == .wrongRepo ? SamplePullRequest.sidebar.repo : item.repo
    let number = item == .wrongNumber ? item.number + 1 : item.number
    let repositoryKey = item == .wrongField ? "fullName" : "full_name"
    var fields: [String: Any] = ["number": number, "base": ["repo": [repositoryKey: repository]]]
    fields["draft"] = draftValues[item]
    return try response(fields)
  }

  private var unavailable: HTTPResponse {
    HTTPResponse(statusCode: 503, headers: HTTPHeaders(), body: Data())
  }

  private func response(_ fields: [String: Any]) throws -> HTTPResponse {
    HTTPResponse(
      statusCode: 200, headers: HTTPHeaders(),
      body: try JSONSerialization.data(withJSONObject: fields))
  }
}
