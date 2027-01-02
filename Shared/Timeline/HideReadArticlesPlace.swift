//
//  HideReadArticlesPlace.swift
//  NetNewsWire
//
//  Created by Brent Simmons on 12/26/26.
//

import Foundation
import Account

/// A kind of sidebar item with its own Hide Read Articles setting.
/// Raw values are the identifiers of the Hide Read Articles In menu’s items.
enum HideReadArticlesPlace: String, CaseIterable {
	case today = "hideReadArticlesInToday"
	case starred = "hideReadArticlesInStarred"
	case feeds = "hideReadArticlesInFeeds"
	case folders = "hideReadArticlesInFolders"

	/// Nil for All Unread and search feeds, which don’t have the setting.
	@MainActor init?(sidebarItemID: SidebarItemIdentifier) {
		switch sidebarItemID {
		case .smartFeed:
			if sidebarItemID == TodayFeedDelegate().sidebarItemID {
				self = .today
			} else if sidebarItemID == StarredFeedDelegate().sidebarItemID {
				self = .starred
			} else {
				return nil
			}
		case .feed:
			self = .feeds
		case .folder:
			self = .folders
		}
	}

	/// Title for the list of places.
	static var localizedListTitle: String {
		NSLocalizedString("Hide Read Articles In", comment: "Hide Read Articles In")
	}

	var localizedName: String {
		switch self {
		case .today:
			NSLocalizedString("Today", comment: "Today pseudo-feed title")
		case .starred:
			NSLocalizedString("Starred", comment: "Starred")
		case .feeds:
			NSLocalizedString("Feeds", comment: "Feeds")
		case .folders:
			NSLocalizedString("Folders", comment: "Folders")
		}
	}

	var localizedHideCommand: String {
		switch self {
		case .today:
			NSLocalizedString("Hide Read Articles in Today", comment: "Hide Read Articles in Today")
		case .starred:
			NSLocalizedString("Hide Read Articles in Starred", comment: "Hide Read Articles in Starred")
		case .feeds:
			NSLocalizedString("Hide Read Articles in Feeds", comment: "Hide Read Articles in Feeds")
		case .folders:
			NSLocalizedString("Hide Read Articles in Folders", comment: "Hide Read Articles in Folders")
		}
	}

	var localizedShowCommand: String {
		switch self {
		case .today:
			NSLocalizedString("Show Read Articles in Today", comment: "Show Read Articles in Today")
		case .starred:
			NSLocalizedString("Show Read Articles in Starred", comment: "Show Read Articles in Starred")
		case .feeds:
			NSLocalizedString("Show Read Articles in Feeds", comment: "Show Read Articles in Feeds")
		case .folders:
			NSLocalizedString("Show Read Articles in Folders", comment: "Show Read Articles in Folders")
		}
	}
}

@MainActor extension SidebarItem {

	var hideReadArticlesPlace: HideReadArticlesPlace? {
		guard let sidebarItemID else {
			return nil
		}
		return HideReadArticlesPlace(sidebarItemID: sidebarItemID)
	}

	func hidesReadArticles(placesHidingReadArticles: Set<HideReadArticlesPlace>) -> Bool {
		if defaultReadFilterType == .alwaysRead {
			return true
		}
		guard let hideReadArticlesPlace else {
			return false
		}
		return placesHidingReadArticles.contains(hideReadArticlesPlace)
	}
}
