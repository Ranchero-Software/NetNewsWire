//
//  FeedlyFolderReconciliationTests.swift
//  AccountTests
//
//  Created by Brent Simmons on 5/29/26.
//

import Testing
@testable import Account

@MainActor struct FeedlyFolderReconciliationTests {

	// MARK: - mirrorCollectionsAsFolders

	@Test func mirrorCollectionsAsFoldersAddsFolders() {
		let account = TestAccountManager.shared.createAccount(type: .feedly)
		defer {
			TestAccountManager.shared.deleteAccount(account)
		}
		let collections = [
			FeedlyCollection(feeds: [], label: "One", id: "collections/1"),
			FeedlyCollection(feeds: [], label: "Two", id: "collections/2")
		]

		_ = mirrorCollectionsAsFolders(collections, in: account)

		let folders = account.folders ?? Set()
		let folderNames = Set(folders.compactMap { $0.nameForDisplay })
		let folderExternalIDs = Set(folders.compactMap { $0.externalID })

		#expect(folderNames == Set(["One", "Two"]))
		#expect(folderExternalIDs == Set(["collections/1", "collections/2"]))
	}

	@Test func mirrorCollectionsAsFoldersRemovesFoldersWithoutCollections() {
		let account = TestAccountManager.shared.createAccount(type: .feedly)
		defer {
			TestAccountManager.shared.deleteAccount(account)
		}
		_ = mirrorCollectionsAsFolders([
			FeedlyCollection(feeds: [], label: "One", id: "collections/1"),
			FeedlyCollection(feeds: [], label: "Two", id: "collections/2")
		], in: account)

		// Now remove all collections; both folders should disappear.
		let pairs = mirrorCollectionsAsFolders([], in: account)

		#expect(pairs.isEmpty)

		let folders = account.folders ?? Set()
		#expect(folders.isEmpty, "Folders should be removed when their collection no longer exists.")
	}

	@Test func mirrorCollectionsAsFoldersMatchesByExternalIDAcrossRename() throws {
		let account = TestAccountManager.shared.createAccount(type: .feedly)
		defer {
			TestAccountManager.shared.deleteAccount(account)
		}
		let pairsBefore = mirrorCollectionsAsFolders([
			FeedlyCollection(feeds: [], label: "News", id: "collections/1")
		], in: account)
		let folderBefore = try #require(pairsBefore.first?.folder)

		// A local rename applied optimistically, with the refresh's collection snapshot still stale.
		folderBefore.name = "Nachrichten"

		let pairsAfter = mirrorCollectionsAsFolders([
			FeedlyCollection(feeds: [], label: "News", id: "collections/1")
		], in: account)

		#expect(account.folders?.count == 1)
		#expect(pairsAfter.first?.folder === folderBefore, "The folder should be matched by external ID, not dropped and recreated.")
		#expect(folderBefore.name == "News")
	}

	@Test func mirrorCollectionsAsFoldersKeepsSameLabelCollectionsDistinct() {
		let account = TestAccountManager.shared.createAccount(type: .feedly)
		defer {
			TestAccountManager.shared.deleteAccount(account)
		}
		let collections = [
			FeedlyCollection(feeds: [], label: "News", id: "collections/1"),
			FeedlyCollection(feeds: [], label: "News", id: "collections/2")
		]

		let pairs = mirrorCollectionsAsFolders(collections, in: account)

		#expect(pairs.count == 2)
		#expect(account.folders?.count == 2)
		let externalIDs = Set((account.folders ?? Set()).compactMap { $0.externalID })
		#expect(externalIDs == Set(["collections/1", "collections/2"]))

		// A second pass matches by ID and keeps both folders — no churn.
		let secondPairs = mirrorCollectionsAsFolders(collections, in: account)
		#expect(account.folders?.count == 2)
		#expect(Set(secondPairs.map { ObjectIdentifier($0.folder) }) == Set(pairs.map { ObjectIdentifier($0.folder) }))
	}

	@Test func mirrorCollectionsAsFoldersReturnsCollectionFeedsPairedWithFolders() {
		let account = TestAccountManager.shared.createAccount(type: .feedly)
		defer {
			TestAccountManager.shared.deleteAccount(account)
		}
		let feedsForOne = [
			FeedlyFeed(id: "feed/1", title: "Feed One", updated: nil, website: nil),
			FeedlyFeed(id: "feed/2", title: "Feed Two", updated: nil, website: nil)
		]
		let feedsForTwo = [
			FeedlyFeed(id: "feed/1", title: "Feed One", updated: nil, website: nil),
			FeedlyFeed(id: "feed/3", title: "Feed Three", updated: nil, website: nil)
		]
		let collections = [
			FeedlyCollection(feeds: feedsForOne, label: "One", id: "collections/1"),
			FeedlyCollection(feeds: feedsForTwo, label: "Two", id: "collections/2")
		]

		let pairs = mirrorCollectionsAsFolders(collections, in: account)

		#expect(pairs.count == 2)

		let pairedIDs = pairs.compactMap { pair -> [String: [String]]? in
			guard let id = pair.folder.externalID else {
				return nil
			}
			return [id: pair.feeds.map { $0.id }.sorted()]
		}
		let expectedIDs = collections.map { collection in
			[collection.id: collection.feeds.map { $0.id }.sorted()]
		}
		#expect(pairedIDs == expectedIDs)
	}

	// MARK: - syncFeedsForCollectionFolders

	@Test func syncFeedsForCollectionFoldersAddsFeeds() throws {
		let account = TestAccountManager.shared.createAccount(type: .feedly)
		defer {
			TestAccountManager.shared.deleteAccount(account)
		}
		let feedsForOne = [
			FeedlyFeed(id: "feed/1", title: "Feed One", updated: nil, website: nil),
			FeedlyFeed(id: "feed/2", title: "Feed Two", updated: nil, website: nil)
		]
		let feedsForTwo = [
			FeedlyFeed(id: "feed/1", title: "Feed One", updated: nil, website: nil),
			FeedlyFeed(id: "feed/3", title: "Feed Three", updated: nil, website: nil)
		]
		let folderOne = try makeFolder(in: account, name: "FolderOne", externalID: "folder/1")
		let folderTwo = try makeFolder(in: account, name: "FolderTwo", externalID: "folder/2")
		let pairs = [(feedsForOne, folderOne), (feedsForTwo, folderTwo)]

		#expect(account.flattenedFeeds().isEmpty)

		syncFeedsForCollectionFolders(pairs, in: account)

		let accountFeeds = account.flattenedFeeds()
		let feedIDs = Set(accountFeeds.map { $0.feedID })
		let feedTitles = Set(accountFeeds.map { $0.nameForDisplay })

		#expect(feedIDs == Set(["feed/1", "feed/2", "feed/3"]))
		#expect(feedTitles == Set(["Feed One", "Feed Two", "Feed Three"]))

		expectFolder(folderOne, contains: ["feed/1", "feed/2"])
		expectFolder(folderTwo, contains: ["feed/1", "feed/3"])
	}

	@Test func syncFeedsForCollectionFoldersRemovesFeedsNoLongerInCollection() throws {
		let account = TestAccountManager.shared.createAccount(type: .feedly)
		defer {
			TestAccountManager.shared.deleteAccount(account)
		}
		let shared = FeedlyFeed(id: "feed/1", title: "Feed One", updated: nil, website: nil)
		let folderOne = try makeFolder(in: account, name: "FolderOne", externalID: "folder/1")
		let folderTwo = try makeFolder(in: account, name: "FolderTwo", externalID: "folder/2")

		// Seed: both folders have feed/1.
		syncFeedsForCollectionFolders([
			([shared, FeedlyFeed(id: "feed/2", title: "Feed Two", updated: nil, website: nil)], folderOne),
			([shared, FeedlyFeed(id: "feed/3", title: "Feed Three", updated: nil, website: nil)], folderTwo)
		], in: account)

		#expect(Set(account.flattenedFeeds().map { $0.feedID }) == Set(["feed/1", "feed/2", "feed/3"]))

		// Drop feed/1 from both collections; the remaining feeds should still belong to the right folders.
		syncFeedsForCollectionFolders([
			([FeedlyFeed(id: "feed/2", title: "Feed Two", updated: nil, website: nil)], folderOne),
			([FeedlyFeed(id: "feed/3", title: "Feed Three", updated: nil, website: nil)], folderTwo)
		], in: account)

		expectFolder(folderOne, contains: ["feed/2"])
		expectFolder(folderTwo, contains: ["feed/3"])
	}

	@Test func syncFeedsForCollectionFoldersRenamesFeedWhenCollectionTitleChanges() throws {
		let account = TestAccountManager.shared.createAccount(type: .feedly)
		defer {
			TestAccountManager.shared.deleteAccount(account)
		}
		let folder = try makeFolder(in: account, name: "Folder", externalID: "folder/1")

		syncFeedsForCollectionFolders([
			([FeedlyFeed(id: "feed/1", title: "Original Title", updated: nil, website: nil)], folder)
		], in: account)

		let originalFeed = folder.existingFeed(withFeedID: "feed/1")
		#expect(originalFeed?.nameForDisplay == "Original Title")

		syncFeedsForCollectionFolders([
			([FeedlyFeed(id: "feed/1", title: "Updated Title", updated: nil, website: nil)], folder)
		], in: account)

		let updatedFeed = folder.existingFeed(withFeedID: "feed/1")
		#expect(updatedFeed?.nameForDisplay == "Updated Title")
		#expect(originalFeed === updatedFeed, "Renaming a feed should reuse the existing Feed instance.")
	}

	@Test func syncFeedsForCollectionFoldersLeavesUntitledFeedNameAlone() throws {
		let account = TestAccountManager.shared.createAccount(type: .feedly)
		defer {
			TestAccountManager.shared.deleteAccount(account)
		}
		let collections = [
			FeedlyCollection(feeds: [FeedlyFeed(id: "feed/1", title: nil, updated: nil, website: nil)], label: "One", id: "collections/1")
		]

		let pairs = mirrorCollectionsAsFolders(collections, in: account)
		syncFeedsForCollectionFolders(pairs, in: account)
		syncFeedsForCollectionFolders(pairs, in: account)

		let feed = try #require(account.existingFeed(withFeedID: "feed/1"))
		#expect(feed.name == nil)
	}

	@Test func syncFeedsForCollectionFoldersKeepsRightToLeftFeedNameSanitized() {
		let account = TestAccountManager.shared.createAccount(type: .feedly)
		defer {
			TestAccountManager.shared.deleteAccount(account)
		}
		let rawTitle = "<div style=\"direction:rtl;text-align:right\">חדשות</div>"
		let collections = [
			FeedlyCollection(feeds: [FeedlyFeed(id: "feed/1", title: rawTitle, updated: nil, website: nil)], label: "One", id: "collections/1")
		]

		let pairs = mirrorCollectionsAsFolders(collections, in: account)
		syncFeedsForCollectionFolders(pairs, in: account)
		syncFeedsForCollectionFolders(pairs, in: account)

		let feed = account.existingFeed(withFeedID: "feed/1")
		#expect(feed?.name == "חדשות", "The stored name should stay sanitized, not get rewritten to the raw RTL markup.")
	}

	@Test func syncFeedsForCollectionFoldersRepairsStaleFeedID() throws {
		let account = TestAccountManager.shared.createAccount(type: .feedly)
		defer {
			TestAccountManager.shared.deleteAccount(account)
		}
		let url = "https://example.com/feed.xml"
		let canonicalFeedID = "feed/\(url)"
		let folder = try makeFolder(in: account, name: "Folder", externalID: "folder/1")

		// A feed created from OPML before its settings row existed gets the bare URL as its feedID.
		let staleFeed = account.createFeed(with: "Example", url: url, feedID: url, homePageURL: nil)
		staleFeed.newArticleNotificationsEnabled = true
		folder.addFeedToTreeAtTopLevel(staleFeed)

		syncFeedsForCollectionFolders([
			([FeedlyFeed(id: canonicalFeedID, title: "Example", updated: nil, website: nil)], folder)
		], in: account)

		let feeds = account.flattenedFeeds()
		#expect(feeds.count == 1)

		let repairedFeed = feeds.first
		#expect(repairedFeed?.feedID == canonicalFeedID)
		#expect(repairedFeed?.url == url)
		expectFolder(folder, contains: [canonicalFeedID])

		#expect(repairedFeed?.newArticleNotificationsEnabled == true, "Settings should survive a feedID repair.")
	}

	@Test func syncFeedsForCollectionFoldersAfterRepairReusesFeedInstance() throws {
		let account = TestAccountManager.shared.createAccount(type: .feedly)
		defer {
			TestAccountManager.shared.deleteAccount(account)
		}
		let url = "https://example.com/feed.xml"
		let canonicalFeedID = "feed/\(url)"
		let folder = try makeFolder(in: account, name: "Folder", externalID: "folder/1")

		let staleFeed = account.createFeed(with: "Example", url: url, feedID: url, homePageURL: nil)
		folder.addFeedToTreeAtTopLevel(staleFeed)

		let collectionFeeds = [FeedlyFeed(id: canonicalFeedID, title: "Example", updated: nil, website: nil)]

		syncFeedsForCollectionFolders([(collectionFeeds, folder)], in: account)
		let repairedFeed = try #require(folder.existingFeed(withFeedID: canonicalFeedID))

		// A second pass must not remove and recreate the feed — that was the pre-repair flapping.
		syncFeedsForCollectionFolders([(collectionFeeds, folder)], in: account)
		let secondPassFeed = folder.existingFeed(withFeedID: canonicalFeedID)

		#expect(repairedFeed === secondPassFeed, "A repaired feed should be reused on subsequent syncs.")
		#expect(account.flattenedFeeds().count == 1)
	}

	// MARK: - Combined behavior

	@Test func mirrorThenRemoveAllRemovesFeedsToo() {
		let account = TestAccountManager.shared.createAccount(type: .feedly)
		defer {
			TestAccountManager.shared.deleteAccount(account)
		}
		let collections = [
			FeedlyCollection(
				feeds: [
					FeedlyFeed(id: "feed/1", title: "Feed One", updated: nil, website: nil),
					FeedlyFeed(id: "feed/2", title: "Feed Two", updated: nil, website: nil)
				],
				label: "One",
				id: "collections/1"
			)
		]
		let pairs = mirrorCollectionsAsFolders(collections, in: account)
		syncFeedsForCollectionFolders(pairs, in: account)

		#expect(!account.flattenedFeeds().isEmpty)

		// Removing the collection should remove its folder, and the feeds should go with it.
		_ = mirrorCollectionsAsFolders([], in: account)

		#expect(account.flattenedFeeds().isEmpty)
	}
}

// MARK: - Helpers

private extension FeedlyFolderReconciliationTests {

	func makeFolder(in account: Account, name: String, externalID: String) throws -> Folder {
		let folder = try #require(account.ensureFolder(with: name))
		folder.externalID = externalID
		return folder
	}

	func expectFolder(_ folder: Folder, contains feedIDs: Set<String>, sourceLocation: SourceLocation = #_sourceLocation) {
		let actual = Set(folder.topLevelFeeds.map { $0.feedID })
		#expect(actual == feedIDs, "Folder \(folder.nameForDisplay) had unexpected feeds.", sourceLocation: sourceLocation)
	}
}
