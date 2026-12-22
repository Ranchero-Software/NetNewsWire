// swift-tools-version:6.2
import PackageDescription

let package = Package(
	name: "ArticleExtractor",
	platforms: [.macOS(.v15), .iOS(.v18)],
	products: [
		.library(
			name: "ArticleExtractor",
			type: .dynamic,
			targets: ["ArticleExtractor"])
	],
	dependencies: [
		.package(path: "../RSCore"),
		.package(path: "../RSWeb"),
		.package(path: "../ActivityLog"),
		.package(path: "../ErrorLog"),
		.package(path: "../Secrets")
	],
	targets: [
		.target(
			name: "ArticleExtractor",
			dependencies: [
				"RSCore",
				"RSWeb",
				"ActivityLog",
				"ErrorLog",
				"Secrets"
			],
			swiftSettings: [
				.enableUpcomingFeature("NonisolatedNonsendingByDefault"),
				.enableUpcomingFeature("InferIsolatedConformances"),
				.unsafeFlags(["-warnings-as-errors"])
			]
		),
		.testTarget(
			name: "ArticleExtractorTests",
			dependencies: ["ArticleExtractor"],
			swiftSettings: [.swiftLanguageMode(.v6)]
		)
	]
)
