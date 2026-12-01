// swift-tools-version: 6.0
import PackageDescription

let package = Package(
  name: "InboxNeedsReviewVerification",
  platforms: [.macOS(.v15)],
  dependencies: [
    .package(name: "Rivet", path: "../.."),
    .package(name: "RivetHTTPClient", path: "../../packages/RivetHTTPClient"),
    .package(name: "E019InboxProbe", path: "../E019"),
    .package(path: "../support/InboxExperimentSupport"),
  ],
  targets: [
    .executableTarget(
      name: "InboxNeedsReviewVerification",
      dependencies: [
        .product(name: "InboxExperimentSupport", package: "InboxExperimentSupport"),
        .product(name: "InboxSearch", package: "E019InboxProbe"),
        .product(name: "GitHubIntegration", package: "Rivet"),
        .product(name: "RivetHTTPClient", package: "RivetHTTPClient"),
        .product(name: "RivetPresentation", package: "Rivet"),
        .product(name: "RivetPRInbox", package: "Rivet"),
        .product(name: "RivetPRInboxGitHub", package: "Rivet"),
      ]
    ),
    .testTarget(
      name: "InboxNeedsReviewVerificationTests",
      dependencies: [
        "InboxNeedsReviewVerification",
        .product(name: "InboxExperimentSupport", package: "InboxExperimentSupport"),
        .product(name: "RivetPresentation", package: "Rivet"),
      ]
    ),
  ]
)
