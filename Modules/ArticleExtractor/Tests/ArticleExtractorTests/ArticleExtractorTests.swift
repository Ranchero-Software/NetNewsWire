//
//  ArticleExtractorTests.swift
//  ArticleExtractorTests
//
//  Created by Brent Simmons on 12/3/26.
//

import Testing

@testable import ArticleExtractor

@MainActor struct ArticleExtractorTests {

	// <https://github.com/Ranchero-Software/NetNewsWire/issues/5591>
	@Test func base64URLEncodingUsesURLSafeAlphabet() {
		let link = "https://www.bbc.com/zhongwen/articles/cmze76l62ewpo/trad?at_medium=RSS&at_campaign=rss"
		let encoded = ArticleExtractor.base64URLEncodedString(link)
		#expect(encoded == "aHR0cHM6Ly93d3cuYmJjLmNvbS96aG9uZ3dlbi9hcnRpY2xlcy9jbXplNzZsNjJld3BvL3RyYWQ_YXRfbWVkaXVtPVJTUyZhdF9jYW1wYWlnbj1yc3M=")
	}
}
