//
//  HideReadArticlesMigrationTests.swift
//  NetNewsWire-iOSTests
//
//  Created by Brent Simmons on 12/27/26.
//

import Foundation
import Testing
@testable import NetNewsWire

@MainActor struct HideReadArticlesMigrationTests {

	@Test func majorityOfFeedsAndFolders() {
		let settings = HideReadArticlesMigration.settings(smartFeedsHidingReadArticles: ["TodayFeedDelegate"], feedCount: 100, hidingFeedCount: 60, folderCount: 10, showingFolderCount: 2)

		#expect(settings == [.today: true, .starred: false, .feeds: true, .folders: true])
	}
}
