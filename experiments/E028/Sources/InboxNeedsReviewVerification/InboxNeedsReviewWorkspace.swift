import Accessibility
import InboxExperimentSupport
import Observation
import RivetPresentation
import SwiftUI

@MainActor
struct InboxNeedsReviewWorkspace: View {
  private struct Request: Equatable {
    let view: InboxVerificationView
    let number: Int
  }

  private struct FocusUpdate: Equatable {
    let request: Request
    let status: InboxListStatus.State?
  }

  @State private var activeView = InboxVerificationView.selfReview
  @State private var scenario = NeedsReviewScenario.candidates
  @State private var refreshNumber = 0
  @State private var selfReview = InboxExperimentSession()
  @State private var needsReview = InboxExperimentSession()
  @State private var pageGate: SecondPageGate?
  @FocusState private var listFocused: Bool
  @FocusState private var statusFocused: Bool
  @AccessibilityFocusState(for: .voiceOver) private var spokenStatus: Bool

  private var currentRequest: Request {
    Request(view: activeView, number: refreshNumber)
  }

  var body: some View {
    let request = currentRequest
    let session = session(for: request.view)
    let update = FocusUpdate(request: request, status: session.snapshot.status)
    VStack(spacing: 0) {
      Picker("Inbox 檢視", selection: Binding(get: { activeView }, set: { changeView($0) })) {
        ForEach(InboxVerificationView.allCases) { view in
          Text(view.title).tag(view)
        }
      }
      .pickerStyle(.segmented)
      .labelsHidden()
      .accessibilityIdentifier("e028-view")
      .frame(maxWidth: .infinity, alignment: .leading)
      .padding(12)
      Divider()
      content(session: session)
      Divider()
      footer(loading: session.snapshot.status == .loading)
    }
    .task(id: request) {
      guard currentRequest == request, !Task.isCancelled else { return }
      let gate = SecondPageGate()
      let fixture = InboxNeedsReviewFixtureREST(
        scenario: scenario, onSecondPage: { await gate.wait() })
      pageGate = gate
      await session.refresh { await loadInbox(request.view, using: fixture) }
    }
    .task(id: update) {
      await Task.yield()
      guard !Task.isCancelled, currentRequest == update.request,
        session.snapshot.status == update.status
      else { return }
      updateFocus(for: session.snapshot)
    }
    .onDisappear {
      session.invalidateRefresh()
      pageGate?.release()
    }
  }

  private func session(for view: InboxVerificationView) -> InboxExperimentSession {
    switch view {
    case .selfReview: selfReview
    case .needsReview: needsReview
    }
  }

  private func changeView(_ view: InboxVerificationView) {
    guard activeView != view else { return }
    session(for: activeView).invalidateRefresh()
    pageGate?.release()
    activeView = view
    refreshNumber += 1
  }

  private func content(session: InboxExperimentSession) -> some View {
    VStack(spacing: 0) {
      if let status = session.snapshot.status {
        statusView(status)
          .focusable()
          .focused($statusFocused)
          .accessibilityFocused($spokenStatus)
          .accessibilityIdentifier("e028-status")
      }
      if !session.snapshot.rows.isEmpty {
        PullRequestList(
          items: session.snapshot.rows,
          selection: Binding(get: { session.snapshot.selection }, set: { session.select($0) }),
          focus: $listFocused, canOpen: { _ in false }, onOpen: { _ in }
        )
        .listStyle(.plain)
        .accessibilityIdentifier("e028-list")
      }
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
  }

  @ViewBuilder
  private func statusView(_ status: InboxListStatus.State) -> some View {
    if status == .empty, activeView == .needsReview {
      Text("目前沒有直接指派給你的 Pull Request")
        .font(.headline)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .accessibilityAddTraits(.isHeader)
    } else {
      InboxListStatus(state: status)
    }
  }

  private func footer(loading: Bool) -> some View {
    VStack(spacing: 8) {
      if let pageGate, pageGate.isWaiting {
        HStack {
          Text("已到第二頁，等待驗證")
          Spacer()
          Button("繼續第二頁") { pageGate.release() }
            .accessibilityIdentifier("e028-continue")
        }
      }
      HStack {
        if activeView == .needsReview {
          Picker("受控情境", selection: $scenario) {
            ForEach(NeedsReviewScenario.allCases) { fixture in
              Text(fixture.title).tag(fixture)
            }
          }
          .pickerStyle(.menu)
          .disabled(loading)
          .accessibilityIdentifier("e028-fixture")
        }
        Spacer()
        Button("重新整理") { refreshNumber += 1 }
          .keyboardShortcut("r")
          .disabled(loading)
          .accessibilityIdentifier("e028-refresh")
      }
    }
    .padding(.horizontal, 12)
    .padding(.vertical, 8)
  }

  private func updateFocus(for snapshot: InboxExperimentSession.Snapshot) {
    if let status = snapshot.status {
      if snapshot.rows.isEmpty {
        statusFocused = true
        spokenStatus = true
      } else {
        AccessibilityNotification.Announcement(status.title).post()
      }
    } else if !snapshot.rows.isEmpty {
      listFocused = true
    }
  }
}

@MainActor @Observable
private final class SecondPageGate {
  private(set) var isWaiting = false
  @ObservationIgnored private var continuation: CheckedContinuation<Void, Never>?
  @ObservationIgnored private var released = false

  func wait() async {
    guard !released else { return }
    await withCheckedContinuation { continuation in
      self.continuation = continuation
      isWaiting = true
    }
  }

  func release() {
    released = true
    isWaiting = false
    continuation?.resume()
    continuation = nil
  }
}
