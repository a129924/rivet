import RivetPresentation
import SwiftUI

struct InboxDraftBadgeList: View {
  let items: [PullRequestRowPresentation]
  @Binding var selection: PullRequestRowPresentation.ID?
  let focus: FocusState<Bool>.Binding

  var body: some View {
    List(selection: $selection) {
      ForEach(items) { row in
        badgeRow(row)
          .contentShape(Rectangle())
          .tag(row.id)
      }
    }
    .focused(focus)
    .onKeyPress(keys: [.home, .end], phases: [.down]) { press in
      guard focus.wrappedValue, press.modifiers.isEmpty else { return .ignored }
      selection = press.key == .home ? items.first?.id : items.last?.id
      return .handled
    }
  }

  private func badgeRow(_ row: PullRequestRowPresentation) -> some View {
    let identity = "\(row.repositoryLabel) \(row.numberLabel)"
    return VStack(alignment: .leading, spacing: 3) {
      Text(verbatim: row.title)
        .font(.headline)
        .lineLimit(1)
      HStack(spacing: 8) {
        Text(verbatim: identity)
          .font(.subheadline)
          .foregroundStyle(.secondary)
          .lineLimit(1)
        if let badge = row.contextLabel {
          Text(verbatim: badge)
            .font(.caption.weight(.semibold))
            .padding(.horizontal, 7)
            .padding(.vertical, 2)
            .background(.quaternary, in: Capsule())
            .fixedSize()
        }
      }
    }
    .frame(maxWidth: .infinity, alignment: .leading)
    .padding(.vertical, 4)
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(
      Text(
        verbatim: [row.title, identity, row.contextLabel].compactMap { $0 }.joined(separator: ", "))
    )
    .accessibilityIdentifier("e027-row.\(row.id)")
  }
}
