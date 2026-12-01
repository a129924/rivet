import Foundation
import Observation
import RivetPresentation

@MainActor @Observable
public final class InboxExperimentSession {
  public typealias Row = PullRequestRowPresentation

  public enum LoadResult: Sendable {
    case success([Row])
    case unavailable
  }

  public struct Snapshot: Equatable {
    public fileprivate(set) var status: InboxListStatus.State?
    public fileprivate(set) var rows: [Row] = []
    public fileprivate(set) var selection: Row.ID?
  }

  private struct Refresh {
    let id = UUID()
    let previousStatus: InboxListStatus.State?
  }

  @ObservationIgnored private var pendingRefresh: Refresh?
  public private(set) var snapshot = Snapshot()

  public init() {}

  public func select(_ id: Row.ID?) {
    guard let id, snapshot.rows.contains(where: { $0.id == id }) else { return }
    snapshot.selection = id
  }

  /// Detaches the current refresh so a newly active view can load immediately.
  public func invalidateRefresh() {
    guard let pendingRefresh else { return }
    self.pendingRefresh = nil
    snapshot.status = pendingRefresh.previousStatus
  }

  public func refresh(using load: () async -> LoadResult) async {
    guard snapshot.status != .loading, !Task.isCancelled else { return }
    let refresh = Refresh(previousStatus: snapshot.status)
    pendingRefresh = refresh
    snapshot.status = .loading
    let result = await load()
    guard pendingRefresh?.id == refresh.id else { return }
    guard !Task.isCancelled else {
      invalidateRefresh()
      return
    }
    pendingRefresh = nil

    switch result {
    case .success(let rows):
      let selection = rows.first { $0.id == snapshot.selection }?.id ?? rows.first?.id
      snapshot = Snapshot(status: rows.isEmpty ? .empty : nil, rows: rows, selection: selection)
    case .unavailable:
      snapshot.status = snapshot.rows.isEmpty ? .unavailable : .stale
    }
  }
}
