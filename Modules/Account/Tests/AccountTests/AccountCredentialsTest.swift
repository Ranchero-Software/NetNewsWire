//
//  AccountCredentialsTest.swift
//  AccountTests
//
//  Created by Maurice Parker on 5/4/19.
//  Copyright © 2019 Ranchero Software, LLC. All rights reserved.
//

import Testing
@testable import Account
import Secrets

@MainActor struct AccountCredentialsTest {

	@Test func createRetrieveDelete() throws {
		let account = TestAccountManager.shared.createAccount(type: .feedbin)
		defer {
			TestAccountManager.shared.deleteAccount(account)
		}

		// Make sure any left over from failed tests are gone
		try account.removeCredentials(type: .basic)

		// Store the credentials
		try account.storeCredentials(Credentials(type: .basic, username: "maurice", secret: "hardpasswd"))

		// Retrieve them
		let storedCredentials = try #require(try account.retrieveCredentials(type: .basic))
		#expect(storedCredentials.type == .basic)
		#expect(storedCredentials.username == "maurice")
		#expect(storedCredentials.secret == "hardpasswd")

		// Update them
		try account.storeCredentials(Credentials(type: .basic, username: "maurice", secret: "easypasswd"))

		// Retrieve them again
		let updatedCredentials = try #require(try account.retrieveCredentials(type: .basic))
		#expect(updatedCredentials.type == .basic)
		#expect(updatedCredentials.username == "maurice")
		#expect(updatedCredentials.secret == "easypasswd")

		// Delete them
		try account.removeCredentials(type: .basic)

		// Make sure they are gone
		#expect(try account.retrieveCredentials(type: .basic) == nil)
	}
}
