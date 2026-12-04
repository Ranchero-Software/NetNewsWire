//
//  AccountSettingsImporterTests.swift
//  AccountTests
//
//  Created by Brent Simmons on 3/8/26.
//

import Foundation
import Testing
import RSWeb
@testable import Account

/// A class so `deinit` can remove each test’s temporary directory.
@MainActor final class AccountSettingsImporterTests {

	private let tempDirectory: String
	private let accountID = "testAccount123"

	init() throws {
		self.tempDirectory = (NSTemporaryDirectory() as NSString).appendingPathComponent(UUID().uuidString)
		try FileManager.default.createDirectory(atPath: self.tempDirectory, withIntermediateDirectories: true)
	}

	deinit {
		try? FileManager.default.removeItem(atPath: tempDirectory)
	}

	// MARK: - Tests

	@Test func noPlistFile() {
		let result = AccountSettingsImporter.readSettingsFromPlist(accountID: accountID, dataFolder: tempDirectory)
		#expect(result == nil)
	}

	@Test func unreadablePlistFile() throws {
		let plistPath = (tempDirectory as NSString).appendingPathComponent("Settings.plist")
		try FileManager.default.createDirectory(atPath: plistPath, withIntermediateDirectories: true)

		let result = AccountSettingsImporter.readSettingsFromPlist(accountID: accountID, dataFolder: tempDirectory)
		#expect(result == nil)
	}

	@Test func corruptedPlistFile() throws {
		let plistPath = (tempDirectory as NSString).appendingPathComponent("Settings.plist")
		try Data("not a plist at all".utf8).write(to: URL(fileURLWithPath: plistPath))

		let result = AccountSettingsImporter.readSettingsFromPlist(accountID: accountID, dataFolder: tempDirectory)
		#expect(result == nil)
	}

	@Test func emptyPlist() throws {
		try writePlist([:])

		let result = try #require(AccountSettingsImporter.readSettingsFromPlist(accountID: accountID, dataFolder: tempDirectory))
		#expect(result.name == nil)
		#expect(result.isActive == nil)
		#expect(result.username == nil)
		#expect(result.lastArticleFetchStartTime == nil)
		#expect(result.lastRefreshCompletedDate == nil)
		#expect(result.endpointURL == nil)
		#expect(result.externalID == nil)
		#expect(result.conditionalGetInfo == nil)
	}

	@Test func allFields() throws {
		let fetchDate = Date(timeIntervalSinceReferenceDate: 700000000)
		let fetchEndDate = Date(timeIntervalSinceReferenceDate: 700000060)

		try writePlist([
			"name": "My Account",
			"isActive": false,
			"username": "testuser",
			"lastArticleFetch": fetchDate,
			"lastArticleFetchEndTime": fetchEndDate,
			"endpointURL": "https://example.com/api",
			"externalID": "ext-42"
		])

		let result = try #require(AccountSettingsImporter.readSettingsFromPlist(accountID: accountID, dataFolder: tempDirectory))
		#expect(result.name == "My Account")
		#expect(result.isActive == false)
		#expect(result.username == "testuser")
		#expect(abs(try #require(result.lastArticleFetchStartTime).timeIntervalSince(fetchDate)) < 0.001)
		#expect(abs(try #require(result.lastRefreshCompletedDate).timeIntervalSince(fetchEndDate)) < 0.001)
		#expect(result.endpointURL == URL(string: "https://example.com/api"))
		#expect(result.externalID == "ext-42")
	}

	@Test func conditionalGetInfo() throws {
		try writePlist([
			"conditionalGetInfo": [
				"https://example.com/feed1": ["lastModified": "Wed, 01 Jan 2025 00:00:00 GMT", "etag": "abc123"],
				"https://example.com/feed2": ["etag": "def456"]
			]
		])

		let result = try #require(AccountSettingsImporter.readSettingsFromPlist(accountID: accountID, dataFolder: tempDirectory))

		let info1 = try #require(result.conditionalGetInfo?["https://example.com/feed1"])
		#expect(info1.lastModified == "Wed, 01 Jan 2025 00:00:00 GMT")
		#expect(info1.etag == "abc123")

		let info2 = try #require(result.conditionalGetInfo?["https://example.com/feed2"])
		#expect(info2.lastModified == nil)
		#expect(info2.etag == "def456")
	}

	@Test func conditionalGetInfoBothNil() throws {
		try writePlist([
			"conditionalGetInfo": [
				"https://example.com/feed": [String: String]()
			]
		])

		let result = try #require(AccountSettingsImporter.readSettingsFromPlist(accountID: accountID, dataFolder: tempDirectory))
		// Both lastModified and etag are nil, so HTTPConditionalGetInfo init returns nil
		#expect(result.conditionalGetInfo?["https://example.com/feed"] == nil)
	}

	@Test func endpointURLAsDictionary() throws {
		let plistPath = (tempDirectory as NSString).appendingPathComponent("Settings.plist")
		let plistXML = """
		<?xml version="1.0" encoding="UTF-8"?>
		<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
		<plist version="1.0">
		<dict>
			<key>conditionalGetInfo</key>
			<dict/>
			<key>endpointURL</key>
			<dict>
				<key>relative</key>
				<string>http://example.local:8090/api/greader.php</string>
			</dict>
			<key>isActive</key>
			<true/>
			<key>lastArticleFetch</key>
			<date>2026-03-14T17:01:03Z</date>
			<key>lastArticleFetchEndTime</key>
			<date>2026-03-14T17:01:03Z</date>
			<key>username</key>
			<string>cool-username</string>
		</dict>
		</plist>
		"""
		try Data(plistXML.utf8).write(to: URL(fileURLWithPath: plistPath))

		let result = try #require(AccountSettingsImporter.readSettingsFromPlist(accountID: accountID, dataFolder: tempDirectory))
		#expect(result.endpointURL == URL(string: "http://example.local:8090/api/greader.php"))
		#expect(result.isActive == true)
		#expect(result.username == "cool-username")
		#expect(result.lastArticleFetchStartTime != nil)
		#expect(result.lastRefreshCompletedDate != nil)
		#expect(result.conditionalGetInfo == nil)
		#expect(result.name == nil)
		#expect(result.externalID == nil)
	}

	@Test func endpointURLAsDictionaryWithBase() throws {
		try writePlist([
			"endpointURL": ["relative": "/api/greader.php", "base": "http://example.local:8090"]
		])

		let result = try #require(AccountSettingsImporter.readSettingsFromPlist(accountID: accountID, dataFolder: tempDirectory))
		#expect(result.endpointURL?.absoluteString == "http://example.local:8090/api/greader.php")
	}

	@Test func subsetOfFields() throws {
		try writePlist([
			"name": "Partial Account",
			"username": "partialuser"
		])

		let result = try #require(AccountSettingsImporter.readSettingsFromPlist(accountID: accountID, dataFolder: tempDirectory))
		#expect(result.name == "Partial Account")
		#expect(result.username == "partialuser")
		#expect(result.isActive == nil)
		#expect(result.lastArticleFetchStartTime == nil)
		#expect(result.lastRefreshCompletedDate == nil)
		#expect(result.endpointURL == nil)
		#expect(result.externalID == nil)
	}

}

// MARK: - Helpers

private extension AccountSettingsImporterTests {

	func writePlist(_ dictionary: [String: Any]) throws {
		let plistPath = (tempDirectory as NSString).appendingPathComponent("Settings.plist")
		let data = try PropertyListSerialization.data(fromPropertyList: dictionary, format: .xml, options: 0)
		try data.write(to: URL(fileURLWithPath: plistPath))
	}
}
