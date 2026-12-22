//
//  FeedSettingsImporterTests.swift
//  AccountTests
//
//  Created by Brent Simmons on 3/8/26.
//

import Foundation
import Testing
import RSWeb
import Articles
@testable import Account

/// A class so `deinit` can remove each test’s temporary directory.
@MainActor final class FeedSettingsImporterTests {

	private let tempDirectory: String
	private let database = FeedSettingsDatabase(databasePath: ":memory:")

	init() throws {
		self.tempDirectory = (NSTemporaryDirectory() as NSString).appendingPathComponent(UUID().uuidString)
		try FileManager.default.createDirectory(atPath: self.tempDirectory, withIntermediateDirectories: true)
	}

	deinit {
		try? FileManager.default.removeItem(atPath: tempDirectory)
	}

	// MARK: - Tests

	@Test func noPlistFile() {
		FeedSettingsImporter.importIfNeeded(dataFolder: tempDirectory, database: database)
		#expect(database.isEmpty)
	}

	@Test func databaseAlreadyHasRows() throws {
		try writePlist([
			"https://example.com/feed": ["feedID": "feed1"]
		])

		// Pre-populate the database so isEmpty returns false
		database.ensureFeedExists("https://other.com/feed", feedID: "other")

		FeedSettingsImporter.importIfNeeded(dataFolder: tempDirectory, database: database)

		// The plist feed should NOT have been imported
		let rows = database.allRows()
		#expect(rows["https://example.com/feed"] == nil)
		#expect(rows["https://other.com/feed"] != nil)
	}

	@Test func unreadablePlistFile() throws {
		let plistPath = (tempDirectory as NSString).appendingPathComponent("FeedMetadata.plist")
		try FileManager.default.createDirectory(atPath: plistPath, withIntermediateDirectories: true)

		FeedSettingsImporter.importIfNeeded(dataFolder: tempDirectory, database: database)
		#expect(database.isEmpty)
	}

	@Test func corruptedPlistFile() throws {
		let plistPath = (tempDirectory as NSString).appendingPathComponent("FeedMetadata.plist")
		try Data("not a valid plist".utf8).write(to: URL(fileURLWithPath: plistPath))

		FeedSettingsImporter.importIfNeeded(dataFolder: tempDirectory, database: database)
		#expect(database.isEmpty)
	}

	@Test func emptyPlist() throws {
		try writePlist([:])

		FeedSettingsImporter.importIfNeeded(dataFolder: tempDirectory, database: database)
		#expect(database.isEmpty)
	}

	@Test func nonDictionaryFeedValueSkipped() throws {
		try writePlist([
			"https://example.com/feed": "not a dictionary"
		])

		FeedSettingsImporter.importIfNeeded(dataFolder: tempDirectory, database: database)
		#expect(database.isEmpty)
	}

	@Test func minimalFeed() throws {
		try writePlist([
			"https://example.com/feed": [String: Any]()
		])

		FeedSettingsImporter.importIfNeeded(dataFolder: tempDirectory, database: database)

		let rows = database.allRows()
		let row = try #require(rows["https://example.com/feed"])
		// feedID defaults to feedURL when not present in dict
		#expect(row.feedID == "https://example.com/feed")
		#expect(row.homePageURL == nil)
		#expect(row.editedName == nil)
		#expect(row.newArticleNotificationsEnabled == false)
		#expect(row.readerViewAlwaysEnabled == false)
		#expect(row.conditionalGetInfo == nil)
		#expect(row.conditionalGetInfoDate == nil)
		#expect(row.cacheControlInfo == nil)
		#expect(row.authors == nil)
		#expect(row.externalID == nil)
		#expect(row.folderRelationship == nil)
		#expect(row.lastCheckDate == nil)
	}

	@Test func allStringFields() throws {
		try writePlist([
			"https://example.com/feed": [
				"feedID": "custom-feed-id",
				"homePageURL": "https://example.com",
				"iconURL": "https://example.com/icon.png",
				"faviconURL": "https://example.com/favicon.ico",
				"editedName": "My Custom Name",
				"contentHash": "abc123hash",
				"subscriptionID": "ext-sub-99"
			] as [String: Any]
		])

		FeedSettingsImporter.importIfNeeded(dataFolder: tempDirectory, database: database)

		let row = try #require(database.allRows()["https://example.com/feed"])
		#expect(row.feedID == "custom-feed-id")
		#expect(row.homePageURL == "https://example.com")
		#expect(row.iconURL == "https://example.com/icon.png")
		#expect(row.faviconURL == "https://example.com/favicon.ico")
		#expect(row.editedName == "My Custom Name")
		#expect(row.contentHash == "abc123hash")
		#expect(row.externalID == "ext-sub-99")
	}

	@Test func boolFields() throws {
		try writePlist([
			"https://example.com/feed": [
				"isNotifyAboutNewArticles": true,
				"isArticleExtractorAlwaysOn": true
			] as [String: Any]
		])

		FeedSettingsImporter.importIfNeeded(dataFolder: tempDirectory, database: database)

		let row = try #require(database.allRows()["https://example.com/feed"])
		#expect(row.newArticleNotificationsEnabled == true)
		#expect(row.readerViewAlwaysEnabled == true)
	}

	@Test func conditionalGetInfo() throws {
		try writePlist([
			"https://example.com/feed": [
				"conditionalGetInfo": [
					"lastModified": "Wed, 01 Jan 2025 00:00:00 GMT",
					"etag": "abc123"
				]
			] as [String: Any]
		])

		FeedSettingsImporter.importIfNeeded(dataFolder: tempDirectory, database: database)

		let row = database.allRows()["https://example.com/feed"]
		#expect(row?.conditionalGetInfo != nil)
		#expect(row?.conditionalGetInfo?.lastModified == "Wed, 01 Jan 2025 00:00:00 GMT")
		#expect(row?.conditionalGetInfo?.etag == "abc123")
	}

	@Test func conditionalGetInfoDate() throws {
		let date = Date(timeIntervalSinceReferenceDate: 700000000)

		try writePlist([
			"https://example.com/feed": [
				"conditionalGetInfoDate": date
			] as [String: Any]
		])

		FeedSettingsImporter.importIfNeeded(dataFolder: tempDirectory, database: database)

		let row = database.allRows()["https://example.com/feed"]
		#expect(abs(try #require(row?.conditionalGetInfoDate).timeIntervalSince(date)) < 0.001)
	}

	@Test func cacheControlInfo() throws {
		let dateCreated = Date(timeIntervalSinceReferenceDate: 700000000)
		let maxAge: Double = 3600

		try writePlist([
			"https://example.com/feed": [
				"cacheControlInfo": [
					"dateCreated": dateCreated,
					"maxAge": maxAge
				] as [String: Any]
			] as [String: Any]
		])

		FeedSettingsImporter.importIfNeeded(dataFolder: tempDirectory, database: database)

		let row = database.allRows()["https://example.com/feed"]
		#expect(row?.cacheControlInfo != nil)
		#expect(abs(try #require(row?.cacheControlInfo?.dateCreated).timeIntervalSince(dateCreated)) < 0.001)
		#expect(abs(try #require(row?.cacheControlInfo?.maxAge) - maxAge) < 0.001)
	}

	@Test func cacheControlInfoPartialSkipped() throws {
		// Only dateCreated, no maxAge — should not import
		let dateCreated = Date(timeIntervalSinceReferenceDate: 700000000)
		try writePlist([
			"https://example.com/feed": [
				"cacheControlInfo": [
					"dateCreated": dateCreated
				] as [String: Any]
			] as [String: Any]
		])

		FeedSettingsImporter.importIfNeeded(dataFolder: tempDirectory, database: database)

		let row = database.allRows()["https://example.com/feed"]
		#expect(row?.cacheControlInfo == nil)
	}

	@Test func authors() throws {
		let authorDict: [String: Any] = [
			"name": "Brent Simmons",
			"url": "https://inessential.com/",
			"authorID": "author1"
		]

		try writePlist([
			"https://example.com/feed": [
				"authors": [authorDict]
			] as [String: Any]
		])

		FeedSettingsImporter.importIfNeeded(dataFolder: tempDirectory, database: database)

		let row = database.allRows()["https://example.com/feed"]
		#expect(row?.authors != nil)
		#expect(row?.authors?.count == 1)
		#expect(row?.authors?.first?.name == "Brent Simmons")
		#expect(row?.authors?.first?.url == "https://inessential.com/")
	}

	@Test func folderRelationship() throws {
		try writePlist([
			"https://example.com/feed": [
				"folderRelationship": [
					"Tech": "folder-id-1",
					"News": "folder-id-2"
				]
			] as [String: Any]
		])

		FeedSettingsImporter.importIfNeeded(dataFolder: tempDirectory, database: database)

		let row = database.allRows()["https://example.com/feed"]
		#expect(row?.folderRelationship != nil)
		#expect(row?.folderRelationship?["Tech"] == "folder-id-1")
		#expect(row?.folderRelationship?["News"] == "folder-id-2")
	}

	@Test func lastCheckDate() throws {
		let date = Date(timeIntervalSinceReferenceDate: 700000000)

		try writePlist([
			"https://example.com/feed": [
				"lastCheckDate": date
			] as [String: Any]
		])

		FeedSettingsImporter.importIfNeeded(dataFolder: tempDirectory, database: database)

		let row = database.allRows()["https://example.com/feed"]
		#expect(abs(try #require(row?.lastCheckDate).timeIntervalSince(date)) < 0.001)
	}

	@Test func multipleFeeds() throws {
		try writePlist([
			"https://example.com/feed1": [
				"feedID": "id1",
				"editedName": "Feed One"
			] as [String: Any],
			"https://example.com/feed2": [
				"feedID": "id2",
				"editedName": "Feed Two"
			] as [String: Any]
		])

		FeedSettingsImporter.importIfNeeded(dataFolder: tempDirectory, database: database)

		let rows = database.allRows()
		#expect(rows.count == 2)
		#expect(rows["https://example.com/feed1"]?.editedName == "Feed One")
		#expect(rows["https://example.com/feed2"]?.editedName == "Feed Two")
	}

	@Test func importIsOneTime() throws {
		try writePlist([
			"https://example.com/feed": [
				"editedName": "Original"
			] as [String: Any]
		])

		FeedSettingsImporter.importIfNeeded(dataFolder: tempDirectory, database: database)
		#expect(database.allRows()["https://example.com/feed"]?.editedName == "Original")

		// Overwrite plist
		try writePlist([
			"https://example.com/feed": [
				"editedName": "Changed"
			] as [String: Any]
		])

		// Second import should be a no-op
		FeedSettingsImporter.importIfNeeded(dataFolder: tempDirectory, database: database)
		#expect(database.allRows()["https://example.com/feed"]?.editedName == "Original")
	}

	@Test func feedIDDefaultsToFeedURL() throws {
		try writePlist([
			"https://example.com/feed": [
				"editedName": "No Feed ID"
			] as [String: Any]
		])

		FeedSettingsImporter.importIfNeeded(dataFolder: tempDirectory, database: database)

		let row = database.allRows()["https://example.com/feed"]
		#expect(row?.feedID == "https://example.com/feed")
	}

	@Test func feedIDFromDict() throws {
		try writePlist([
			"https://example.com/feed": [
				"feedID": "custom-id"
			] as [String: Any]
		])

		FeedSettingsImporter.importIfNeeded(dataFolder: tempDirectory, database: database)

		let row = database.allRows()["https://example.com/feed"]
		#expect(row?.feedID == "custom-id")
	}

}

// MARK: - Helpers

private extension FeedSettingsImporterTests {

	func writePlist(_ dictionary: [String: Any]) throws {
		let plistPath = (tempDirectory as NSString).appendingPathComponent("FeedMetadata.plist")
		let data = try PropertyListSerialization.data(fromPropertyList: dictionary, format: .xml, options: 0)
		try data.write(to: URL(fileURLWithPath: plistPath))
	}
}
