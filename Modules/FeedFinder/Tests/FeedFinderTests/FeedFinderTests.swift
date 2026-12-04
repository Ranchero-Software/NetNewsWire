//
//  FeedFinderTests.swift
//  FeedFinderTests
//
//  Created by Brent Simmons on 11/9/24.
//  Copyright © 2024 Ranchero Software. All rights reserved.
//

import Foundation
import Testing
@testable import FeedFinder
import RSParser

struct FeedFinderTests {

	@Test func knownFeedSpecifierForRelayFMBlog() throws {
		let url = try #require(URL(string: "https://www.relay.fm/blog"))
		let specifier = FeedSpecifier.knownFeedSpecifier(url: url)
		#expect(specifier?.urlString == "https://www.relay.fm/blog/feed")
	}

	@Test func knownFeedSpecifierIgnoresRelayFMRoot() throws {
		let url = try #require(URL(string: "https://www.relay.fm"))
		#expect(FeedSpecifier.knownFeedSpecifier(url: url) == nil)
	}

	@Test func bodyLinksWithNonFeedExtensionsAreIgnored() {
		let urlStrings = feedURLStringsInBodyLinks([
			"https://example.com/feed.xml",
			"https://example.com/feed.PDF",
			"https://example.com/feed.pdf?download=1",
			"https://example.com/rss.jpg#top"
		])
		#expect(urlStrings == ["https://example.com/feed.xml"])
	}
}

private extension FeedFinderTests {

	func feedURLStringsInBodyLinks(_ urlStrings: [String]) -> Set<String> {
		let links = urlStrings.map { "<a href=\"\($0)\">Link</a>" }.joined()
		let html = "<html><body>\(links)</body></html>"
		let parserData = ParserData(url: "https://example.com/", data: Data(html.utf8))
		let feedFinder = HTMLFeedFinder(parserData: parserData)
		return Set(feedFinder.feedSpecifiers.map(\.urlString))
	}
}
