//
//  FeedlyResourceIDTests.swift
//  AccountTests
//
//  Created by Kiel Gillard on 3/10/19.
//  Copyright © 2019 Ranchero Software, LLC. All rights reserved.
//

import Testing
@testable import Account

@MainActor struct FeedlyResourceIDTests {

	@Test func feedResourceID() {
		let expectedURL = "http://ranchero.com/blog/atom.xml"

		let feedResource = FeedlyFeedResourceID(id: "feed/\(expectedURL)")
		let urlResource = FeedlyFeedResourceID(id: expectedURL)
		let otherResource = FeedlyFeedResourceID(id: "whiskey/\(expectedURL)")
		let invalidResource = FeedlyFeedResourceID(id: "")

		#expect(feedResource.url == expectedURL)
		#expect(urlResource.url == expectedURL)
		#expect(otherResource.url == otherResource.id)
		#expect(invalidResource.url == invalidResource.id)
	}
}
