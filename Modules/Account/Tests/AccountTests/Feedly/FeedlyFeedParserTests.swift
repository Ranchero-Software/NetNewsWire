//
//  FeedlyFeedParserTests.swift
//  AccountTests
//
//  Created by Kiel Gillard on 29/1/20.
//  Copyright © 2020 Ranchero Software, LLC. All rights reserved.
//

import Foundation
import Testing
@testable import Account

@MainActor struct FeedlyFeedParserTests {

	@Test func parsing() {
		let name = "Test Feed"
		let website = "tests://nnw/feed/1"
		let url = "tests://nnw/feed.xml"
		let id = "feed/\(url)"
		let updated = Date.distantPast
		let feed = FeedlyFeed(id: id, title: name, updated: updated, website: website)
		let parser = FeedlyFeedParser(feed: feed)
		#expect(parser.title == name)
		#expect(parser.homePageURL == website)
		#expect(parser.url == url)
		#expect(parser.feedID == id)
	}

	@Test func sanitization() {
		let name = "Test Feed"
		let website = "tests://nnw/feed/1"
		let url = "tests://nnw/feed.xml"
		let id = "feed/\(url)"
		let updated = Date.distantPast
		let feed = FeedlyFeed(id: id, title: "<div style=\"direction:rtl;text-align:right\">\(name)</div>", updated: updated, website: website)
		let parser = FeedlyFeedParser(feed: feed)
		#expect(parser.title == name)
		#expect(parser.homePageURL == website)
		#expect(parser.url == url)
		#expect(parser.feedID == id)
	}
}
