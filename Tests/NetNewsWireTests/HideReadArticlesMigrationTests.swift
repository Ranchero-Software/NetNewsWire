//
//  HideReadArticlesMigrationTests.swift
//  NetNewsWireTests
//
//  Created by Brent Simmons on 12/26/26.
//

import Foundation
import Testing
import Account

@testable import NetNewsWire

@MainActor struct HideReadArticlesMigrationTests {

	@Test func majorityOfSavedChoices() {
		let savedChoices: [(SidebarItemIdentifier, Bool)] = [
			(.smartFeed("TodayFeedDelegate"), true),
			(.feed("OnMyMac", "https://daringfireball.net/feeds/main"), true),
			(.feed("OnMyMac", "https://inessential.com/xml/rss.xml"), true),
			(.feed("OnMyMac", "https://onefoottsunami.com/feed/atom/"), false),
			(.folder("OnMyMac", "Mac"), false),
			(.folder("OnMyMac", "News"), false),
			(.folder("OnMyMac", "Weblogs"), true)
		]
		let timelineWindowState = TimelineWindowState(readArticlesFilterStateKeys: savedChoices.map { $0.0.userInfo }, readArticlesFilterStateValues: savedChoices.map { $0.1 })

		let settings = HideReadArticlesMigration.settings(from: timelineWindowState)

		#expect(settings == [.today: true, .feeds: true, .folders: false])
	}
}
