//
//  AccountFeedbinFolderSyncTest.swift
//  AccountTests
//
//  Created by Maurice Parker on 5/5/19.
//  Copyright © 2019 Ranchero Software, LLC. All rights reserved.
//

import Testing
import RSWeb
@testable import Account

@Suite(.isolatedWebserviceResponses) @MainActor struct AccountFeedbinFolderSyncTest {

	@Test func downloadSync() async throws {
		TestingURLProtocol.setResponse("https://api.feedbin.com/v2/tags.json", file: "JSON/tags_initial.json")
		let account = TestAccountManager.shared.createAccount(type: .feedbin)
		defer {
			TestAccountManager.shared.deleteAccount(account)
		}

		// Test initial folders
		try await account.refreshAll()

		let initialFolders = try #require(account.folders)
		#expect(initialFolders.count == 9)
		let initialFolderNames = initialFolders.map { $0.name ?? "" }
		#expect(initialFolderNames.contains("Outdoors"))

		// Test removing folders
		TestingURLProtocol.setResponse("https://api.feedbin.com/v2/tags.json", file: "JSON/tags_delete.json")

		try await account.refreshAll()

		let deleteFolders = try #require(account.folders)
		#expect(deleteFolders.count == 8)
		let deleteFolderNames = deleteFolders.map { $0.name ?? "" }
		#expect(deleteFolderNames.contains("Outdoors"))
		#expect(!deleteFolderNames.contains("Tech Media"))

		// Test Adding Folders
		TestingURLProtocol.setResponse("https://api.feedbin.com/v2/tags.json", file: "JSON/tags_add.json")

		try await account.refreshAll()

		let addFolders = try #require(account.folders)
		#expect(addFolders.count == 10)
		let addFolderNames = addFolders.map { $0.name ?? "" }
		#expect(addFolderNames.contains("Vanlife"))
	}
}
