//
//  HideReadArticlesMigration.swift
//  NetNewsWire-iOS
//
//  Created by Brent Simmons on 12/27/26.
//

import Foundation
import Account

/// Turns the Hide Read Articles choices saved for each sidebar item into one setting per `HideReadArticlesPlace`, once.
/// The saved choices stay in UserDefaults, so an older build still finds them.
@MainActor struct HideReadArticlesMigration {

	/// Run at launch, before the window is restored.
	static func migrateIfNeeded() {
		guard !AppDefaults.didMigrateHideReadArticles else {
			return
		}
		AppDefaults.didMigrateHideReadArticles = true

		let feedsHidingReadArticles = AppDefaults.feedsHidingReadArticles
		let foldersShowingReadArticles = AppDefaults.foldersShowingReadArticles
		var feedCount = 0
		var hidingFeedCount = 0
		var folderCount = 0
		var showingFolderCount = 0

		for account in AccountManager.shared.accounts {
			let feeds = account.flattenedFeeds()
			let hidingFeedIDs = feedsHidingReadArticles[account.accountID] ?? Set<String>()
			feedCount += feeds.count
			hidingFeedCount += feeds.filter { hidingFeedIDs.contains($0.feedID) }.count

			let folders = account.folders ?? Set<Folder>()
			let showingFolderNames = foldersShowingReadArticles[account.accountID] ?? Set<String>()
			folderCount += folders.count
			showingFolderCount += folders.filter { showingFolderNames.contains($0.nameForDisplay) }.count
		}

		let migratedSettings = settings(smartFeedsHidingReadArticles: AppDefaults.smartFeedsHidingReadArticles, feedCount: feedCount, hidingFeedCount: hidingFeedCount, folderCount: folderCount, showingFolderCount: showingFolderCount)
		for (place, hidesReadArticles) in migratedSettings {
			AppDefaults.setHidesReadArticles(hidesReadArticles, in: place)
		}
	}

	/// Older builds saved only the exceptions: feeds that hide read articles and folders that show them.
	/// It takes more than half of all feeds, or of all folders, to change the default.
	static func settings(smartFeedsHidingReadArticles: Set<String>, feedCount: Int, hidingFeedCount: Int, folderCount: Int, showingFolderCount: Int) -> [HideReadArticlesPlace: Bool] {
		let smartFeedPlaces = smartFeedsHidingReadArticles.compactMap { HideReadArticlesPlace(sidebarItemID: .smartFeed($0)) }
		return [
			.today: smartFeedPlaces.contains(.today),
			.starred: smartFeedPlaces.contains(.starred),
			.feeds: hidingFeedCount * 2 > feedCount,
			.folders: showingFolderCount * 2 <= folderCount
		]
	}
}
