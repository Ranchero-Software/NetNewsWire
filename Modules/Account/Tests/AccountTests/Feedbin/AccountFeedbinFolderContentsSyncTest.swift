//
//  AccountFeedbinFolderContentsSyncTest.swift
//  AccountTests
//
//  Created by Maurice Parker on 5/7/19.
//  Copyright © 2019 Ranchero Software, LLC. All rights reserved.
//

import Testing
import RSWeb
@testable import Account

@Suite(.isolatedWebserviceResponses) @MainActor struct AccountFeedbinFolderContentsSyncTest {

	@Test func downloadSync() async throws {
		TestingURLProtocol.setResponse("https://api.feedbin.com/v2/tags.json", file: "JSON/tags_add.json")
		TestingURLProtocol.setResponse("https://api.feedbin.com/v2/subscriptions.json", file: "JSON/subscriptions_initial.json")
		TestingURLProtocol.setResponse("https://api.feedbin.com/v2/taggings.json", file: "JSON/taggings_initial.json")
		let account = TestAccountManager.shared.createAccount(type: .feedbin)
		defer {
			TestAccountManager.shared.deleteAccount(account)
		}

		// Test initial folders
		try await account.refreshAll()

		let folder = try #require(account.folders?.first { $0.name == "Developers" })
		#expect(folder.topLevelFeeds.count == 156)
		#expect(account.topLevelFeeds.count == 2)

		// Test Adding a Feed to the folder
		TestingURLProtocol.setResponse("https://api.feedbin.com/v2/taggings.json", file: "JSON/taggings_add.json")

		try await account.refreshAll()

		#expect(folder.topLevelFeeds.count == 157)
		#expect(account.topLevelFeeds.count == 1)

		// Test Deleting some Feeds from the folder
		TestingURLProtocol.setResponse("https://api.feedbin.com/v2/taggings.json", file: "JSON/taggings_delete.json")

		try await account.refreshAll()

		#expect(folder.topLevelFeeds.count == 153)
		#expect(account.topLevelFeeds.count == 5)
	}
}
