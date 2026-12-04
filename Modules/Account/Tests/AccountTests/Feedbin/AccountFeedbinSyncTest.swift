//
//  AccountFeedbinSyncTest.swift
//  AccountTests
//
//  Created by Maurice Parker on 5/6/19.
//  Copyright © 2019 Ranchero Software, LLC. All rights reserved.
//

import Testing
import RSWeb
@testable import Account

@Suite(.isolatedWebserviceResponses) @MainActor struct AccountFeedbinSyncTest {

	@Test func downloadSync() async throws {
		TestingURLProtocol.setResponse("tags.json", file: "JSON/tags_add.json")
		TestingURLProtocol.setResponse("subscriptions.json", file: "JSON/subscriptions_initial.json")
		let account = TestAccountManager.shared.createAccount(type: .feedbin)
		defer {
			TestAccountManager.shared.deleteAccount(account)
		}

		// Test initial folders
		try await account.refreshAll()

		#expect(account.flattenedFeeds().count == 224)

		let daringFireball = try #require(account.idToFeedDictionary["1296379"])
		#expect(daringFireball.name == "Daring Fireball")
		#expect(daringFireball.url == "https://daringfireball.net/feeds/json")
		#expect(daringFireball.homePageURL == "https://daringfireball.net/")

		// Test Adding a Feed
		TestingURLProtocol.setResponse("subscriptions.json", file: "JSON/subscriptions_add.json")

		try await account.refreshAll()

		#expect(account.flattenedFeeds().count == 225)

		let bPixels = try #require(account.idToFeedDictionary["1096623"])
		#expect(bPixels.name == "Beautiful Pixels")
		#expect(bPixels.url == "https://feedpress.me/beautifulpixels")
		#expect(bPixels.homePageURL == "https://beautifulpixels.com/")
	}
}
