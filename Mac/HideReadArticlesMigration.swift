//
//  HideReadArticlesMigration.swift
//  NetNewsWire
//
//  Created by Brent Simmons on 12/26/26.
//

import Foundation
import Account

/// Turns the Hide Read Articles choices saved for each sidebar item into one setting per `HideReadArticlesPlace`, once.
/// The saved choices stay in the window state, so an older build still finds them.
@MainActor struct HideReadArticlesMigration {

	/// Run at launch, before windows are restored.
	static func migrateIfNeeded() {
		guard !AppDefaults.didMigrateHideReadArticles else {
			return
		}
		AppDefaults.didMigrateHideReadArticles = true

		guard let timelineWindowState = MainWindowState.savedInUserDefaults?.timelineWindowState else {
			return
		}
		for (place, hidesReadArticles) in settings(from: timelineWindowState) {
			AppDefaults.setHidesReadArticles(hidesReadArticles, in: place)
		}
	}

	/// The majority of the saved choices in each place. Places with a tie or no saved choices are left out.
	static func settings(from timelineWindowState: TimelineWindowState) -> [HideReadArticlesPlace: Bool] {
		var hidingCounts = [HideReadArticlesPlace: Int]()
		var showingCounts = [HideReadArticlesPlace: Int]()

		for (userInfo, hidesReadArticles) in zip(timelineWindowState.readArticlesFilterStateKeys, timelineWindowState.readArticlesFilterStateValues) {
			guard let sidebarItemID = SidebarItemIdentifier(userInfo: userInfo), let place = HideReadArticlesPlace(sidebarItemID: sidebarItemID) else {
				continue
			}
			if hidesReadArticles {
				hidingCounts[place, default: 0] += 1
			} else {
				showingCounts[place, default: 0] += 1
			}
		}

		var settings = [HideReadArticlesPlace: Bool]()
		for place in HideReadArticlesPlace.allCases {
			let hidingCount = hidingCounts[place, default: 0]
			let showingCount = showingCounts[place, default: 0]
			if hidingCount != showingCount {
				settings[place] = hidingCount > showingCount
			}
		}
		return settings
	}
}
