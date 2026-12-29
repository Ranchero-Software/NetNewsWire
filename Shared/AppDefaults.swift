//
//  AppDefaults.swift
//  NetNewsWire
//
//  Created by Brent Simmons on 10/22/26.
//

import Foundation
import Images

/// Settings common to Mac and iOS. Platform-specific settings are in extensions in AppDefaults+Mac.swift and AppDefaults+iOS.swift.
enum AppDefaults {

	static let defaultThemeName = "Default"

	struct Key {
		static let firstRunDate = "firstRunDate"
		static let timelineSortDirection = "timelineSortDirection"
		static let timelineGroupByFeed = "timelineGroupByFeed"
		static let addFeedAccountID = "addFeedAccountID"
		static let addFeedFolderName = "addFeedFolderName"
		static let addFolderAccountID = "addFolderAccountID"
		static let currentThemeName = "currentThemeName"
		static let didSwitchDefaultThemeToEvergreen = "didSwitchDefaultThemeToEvergreen"
		static let articleContentJavascriptEnabled = "articleContentJavascriptEnabled"
		static let unreadCountDisplay = "unreadCountDisplay"
		static let markReadBehavior = "markReadBehavior"
		static let timelineThumbnailsDisplay = "timelineThumbnailsDisplay"
		static let timelineFeedIconsDisplay = "timelineFeedIconsDisplay"
		static let timelineUnreadIndicator = "timelineUnreadIndicator"
		static let userInterfaceColorPalette = "userInterfaceColorPalette"
		static let selectionColor = "selectionColor"
		static let sidebarShowsIcons = "sidebarShowsIcons"
		static let grayscaleIcons = "grayscaleIcons"
		static let sidebarTextSize = "sidebarTextSize"
		static let showTodayFeed = "showTodayFeed"
		static let showUnreadFeed = "showUnreadFeed"
		static let showStarredFeed = "showStarredFeed"
		static let timelineIconDimension = "timelineIconSize"
		static let timelineTextSize = "timelineTextSize"
		static let timelineNumberOfLines = "timelineNumberOfLines"
		static let timelineShowFullTitles = "timelineShowFullTitles"
		static let timelineFadeReadArticles = "timelineFadeReadArticles"
		static let timelineKeepSelectedArticles = "timelineKeepSelectedArticles"
		static let hideReadArticlesInToday = "hideReadArticlesInToday"
		static let hideReadArticlesInStarred = "hideReadArticlesInStarred"
		static let hideReadArticlesInFeeds = "hideReadArticlesInFeeds"
		static let hideReadArticlesInFolders = "hideReadArticlesInFolders"
		static let didMigrateHideReadArticles = "didMigrateHideReadArticles"
	}

	/// Registered by both platforms. Each platform’s registerDefaults adds its own.
	static var commonRegisteredDefaults: [String: Any] {
		// People who first ran the app on or after this date get dots by default instead of unread counts.
		let unreadCountDotsStartDate = Date(timeIntervalSince1970: 1798482805) // December 28, 2026, 10:33:25 AM Pacific
		// firstRunDate is nil during the first run, since it’s set after defaults are registered.
		let isNewUser = (firstRunDate ?? Date()) >= unreadCountDotsStartDate
		let unreadCountDisplay: UnreadCountDisplay = isNewUser ? .dot : .count

		return [
			Key.timelineSortDirection: ComparisonResult.orderedDescending.rawValue,
			Key.timelineGroupByFeed: false,
			Key.currentThemeName: defaultThemeName,
			Key.articleContentJavascriptEnabled: true,
			Key.unreadCountDisplay: unreadCountDisplay.rawValue,
			Key.markReadBehavior: MarkReadBehavior.selection.rawValue,
			Key.timelineThumbnailsDisplay: TimelineThumbnailsDisplay.none.rawValue,
			Key.timelineFeedIconsDisplay: TimelineFeedIconsDisplay.automatic.rawValue,
			Key.timelineUnreadIndicator: TimelineUnreadIndicator.accentColor.rawValue,
			Key.userInterfaceColorPalette: UserInterfaceColorPalette.automatic.rawValue,
			Key.selectionColor: SelectionColor.defaultColor.rawValue,
			Key.sidebarShowsIcons: true,
			Key.grayscaleIcons: false,
			Key.sidebarTextSize: SidebarTextSize.system.rawValue,
			Key.showTodayFeed: true,
			Key.showUnreadFeed: true,
			Key.showStarredFeed: true,
			Key.timelineTextSize: TimelineTextSize.medium.rawValue,
			Key.timelineShowFullTitles: false,
			Key.timelineFadeReadArticles: false,
			Key.timelineKeepSelectedArticles: true,
			Key.hideReadArticlesInToday: false,
			Key.hideReadArticlesInStarred: false,
			Key.hideReadArticlesInFeeds: false,
			Key.hideReadArticlesInFolders: true
		]
	}

	static let isDeveloperBuild: Bool = {
		if let dev = Bundle.main.object(forInfoDictionaryKey: "DeveloperEntitlements") as? String, dev == "-dev" {
			return true
		}
		return false
	}()

	static let isFirstRun: Bool = {
		if UserDefaults.standard.object(forKey: Key.firstRunDate) is Date {
			return false
		}
		firstRunDate = Date()
		return true
	}()

	static var addFeedAccountID: String? {
		get {
			UserDefaults.standard.string(forKey: Key.addFeedAccountID)
		}
		set {
			UserDefaults.standard.set(newValue, forKey: Key.addFeedAccountID)
		}
	}

	static var addFeedFolderName: String? {
		get {
			UserDefaults.standard.string(forKey: Key.addFeedFolderName)
		}
		set {
			UserDefaults.standard.set(newValue, forKey: Key.addFeedFolderName)
		}
	}

	static var addFolderAccountID: String? {
		get {
			UserDefaults.standard.string(forKey: Key.addFolderAccountID)
		}
		set {
			UserDefaults.standard.set(newValue, forKey: Key.addFolderAccountID)
		}
	}

	static var currentThemeName: String? {
		get {
			UserDefaults.standard.string(forKey: Key.currentThemeName)
		}
		set {
			UserDefaults.standard.set(newValue, forKey: Key.currentThemeName)
		}
	}

	/// Default became a new theme. Existing users who were using the old Default switch once to Evergreen, its new name.
	static var didSwitchDefaultThemeToEvergreen: Bool {
		get {
			UserDefaults.standard.bool(forKey: Key.didSwitchDefaultThemeToEvergreen)
		}
		set {
			UserDefaults.standard.set(newValue, forKey: Key.didSwitchDefaultThemeToEvergreen)
		}
	}

	static var isArticleContentJavascriptEnabled: Bool {
		get {
			UserDefaults.standard.bool(forKey: Key.articleContentJavascriptEnabled)
		}
		set {
			UserDefaults.standard.set(newValue, forKey: Key.articleContentJavascriptEnabled)
			NotificationCenter.default.post(name: .articleContentJavascriptEnabledDidChange, object: nil)
		}
	}

	static var unreadCountDisplay: UnreadCountDisplay {
		get {
			UnreadCountDisplay(rawValue: UserDefaults.standard.integer(forKey: Key.unreadCountDisplay)) ?? .count
		}
		set {
			UserDefaults.standard.set(newValue.rawValue, forKey: Key.unreadCountDisplay)
			NotificationCenter.default.post(name: .unreadCountDisplaySettingDidChange, object: nil)
		}
	}

	static var markReadBehavior: MarkReadBehavior {
		get {
			MarkReadBehavior(rawValue: UserDefaults.standard.integer(forKey: Key.markReadBehavior)) ?? .selection
		}
		set {
			UserDefaults.standard.set(newValue.rawValue, forKey: Key.markReadBehavior)
			NotificationCenter.default.post(name: .markReadBehaviorDidChange, object: nil)
		}
	}

	static var timelineThumbnailsDisplay: TimelineThumbnailsDisplay {
		get {
			TimelineThumbnailsDisplay(rawValue: UserDefaults.standard.integer(forKey: Key.timelineThumbnailsDisplay)) ?? .none
		}
		set {
			UserDefaults.standard.set(newValue.rawValue, forKey: Key.timelineThumbnailsDisplay)
			NotificationCenter.default.post(name: .timelineThumbnailsDisplayDidChange, object: nil)
		}
	}

	static var timelineFeedIconsDisplay: TimelineFeedIconsDisplay {
		get {
			TimelineFeedIconsDisplay(rawValue: UserDefaults.standard.integer(forKey: Key.timelineFeedIconsDisplay)) ?? .automatic
		}
		set {
			UserDefaults.standard.set(newValue.rawValue, forKey: Key.timelineFeedIconsDisplay)
			NotificationCenter.default.post(name: .timelineFeedIconsDisplayDidChange, object: nil)
		}
	}

	static var timelineUnreadIndicator: TimelineUnreadIndicator {
		get {
			TimelineUnreadIndicator(rawValue: UserDefaults.standard.integer(forKey: Key.timelineUnreadIndicator)) ?? .accentColor
		}
		set {
			UserDefaults.standard.set(newValue.rawValue, forKey: Key.timelineUnreadIndicator)
			NotificationCenter.default.post(name: .timelineUnreadIndicatorDidChange, object: nil)
		}
	}

	static var userInterfaceColorPalette: UserInterfaceColorPalette {
		get {
			UserInterfaceColorPalette(rawValue: UserDefaults.standard.integer(forKey: Key.userInterfaceColorPalette)) ?? .automatic
		}
		set {
			UserDefaults.standard.set(newValue.rawValue, forKey: Key.userInterfaceColorPalette)
			NotificationCenter.default.post(name: .userInterfaceColorPaletteDidUpdate, object: nil)
		}
	}

	static var selectionColor: SelectionColor {
		get {
			SelectionColor(rawValue: UserDefaults.standard.integer(forKey: Key.selectionColor)) ?? .defaultColor
		}
		set {
			UserDefaults.standard.set(newValue.rawValue, forKey: Key.selectionColor)
			NotificationCenter.default.post(name: .selectionColorDidChange, object: nil)
		}
	}

	static var sidebarShowsIcons: Bool {
		get {
			UserDefaults.standard.bool(forKey: Key.sidebarShowsIcons)
		}
		set {
			UserDefaults.standard.set(newValue, forKey: Key.sidebarShowsIcons)
			NotificationCenter.default.post(name: .sidebarShowsIconsDidChange, object: nil)
		}
	}

	/// Feed icons, avatars, and sidebar symbols without color. Thumbnails keep their color.
	static var grayscaleIcons: Bool {
		get {
			UserDefaults.standard.bool(forKey: Key.grayscaleIcons)
		}
		set {
			UserDefaults.standard.set(newValue, forKey: Key.grayscaleIcons)
			NotificationCenter.default.post(name: .grayscaleIconsDidChange, object: nil)
		}
	}

	static var sidebarTextSize: SidebarTextSize {
		get {
			SidebarTextSize(rawValue: UserDefaults.standard.integer(forKey: Key.sidebarTextSize)) ?? .system
		}
		set {
			UserDefaults.standard.set(newValue.rawValue, forKey: Key.sidebarTextSize)
			NotificationCenter.default.post(name: .sidebarTextSizeDidChange, object: nil)
		}
	}

	static var showTodayFeed: Bool {
		get {
			UserDefaults.standard.bool(forKey: Key.showTodayFeed)
		}
		set {
			UserDefaults.standard.set(newValue, forKey: Key.showTodayFeed)
			NotificationCenter.default.post(name: .sidebarSmartFeedsVisibilityDidChange, object: nil)
		}
	}

	static var showUnreadFeed: Bool {
		get {
			UserDefaults.standard.bool(forKey: Key.showUnreadFeed)
		}
		set {
			UserDefaults.standard.set(newValue, forKey: Key.showUnreadFeed)
			NotificationCenter.default.post(name: .sidebarSmartFeedsVisibilityDidChange, object: nil)
		}
	}

	static var showStarredFeed: Bool {
		get {
			UserDefaults.standard.bool(forKey: Key.showStarredFeed)
		}
		set {
			UserDefaults.standard.set(newValue, forKey: Key.showStarredFeed)
			NotificationCenter.default.post(name: .sidebarSmartFeedsVisibilityDidChange, object: nil)
		}
	}

	/// Registered per platform: iOS defaults to medium, Mac to large.
	static var timelineIconSize: IconSize {
		get {
			IconSize(rawValue: UserDefaults.standard.integer(forKey: Key.timelineIconDimension)) ?? .medium
		}
		set {
			UserDefaults.standard.set(newValue.rawValue, forKey: Key.timelineIconDimension)
			NotificationCenter.default.post(name: .timelineIconSizeDidChange, object: nil)
		}
	}

	static var timelineTextSize: TimelineTextSize {
		get {
			TimelineTextSize(rawValue: UserDefaults.standard.integer(forKey: Key.timelineTextSize)) ?? .medium
		}
		set {
			UserDefaults.standard.set(newValue.rawValue, forKey: Key.timelineTextSize)
			NotificationCenter.default.post(name: .timelineTextSizeDidChange, object: nil)
		}
	}

	/// Lines shared by the title and summary. Registered per platform: iOS defaults to 2, Mac to 3.
	static var timelineNumberOfLines: Int {
		get {
			UserDefaults.standard.integer(forKey: Key.timelineNumberOfLines)
		}
		set {
			UserDefaults.standard.set(newValue, forKey: Key.timelineNumberOfLines)
			NotificationCenter.default.post(name: .timelineNumberOfLinesDidChange, object: nil)
		}
	}

	/// The whole title and no summary, instead of `timelineNumberOfLines` shared by both.
	static var timelineShowFullTitles: Bool {
		get {
			UserDefaults.standard.bool(forKey: Key.timelineShowFullTitles)
		}
		set {
			UserDefaults.standard.set(newValue, forKey: Key.timelineShowFullTitles)
			NotificationCenter.default.post(name: .timelineShowFullTitlesDidChange, object: nil)
		}
	}

	static var timelineFadeReadArticles: Bool {
		get {
			UserDefaults.standard.bool(forKey: Key.timelineFadeReadArticles)
		}
		set {
			UserDefaults.standard.set(newValue, forKey: Key.timelineFadeReadArticles)
			NotificationCenter.default.post(name: .timelineFadeReadArticlesDidChange, object: nil)
		}
	}

	static var hideReadArticlesInToday: Bool {
		get {
			UserDefaults.standard.bool(forKey: Key.hideReadArticlesInToday)
		}
		set {
			UserDefaults.standard.set(newValue, forKey: Key.hideReadArticlesInToday)
			NotificationCenter.default.post(name: .hideReadArticlesDidChange, object: nil)
		}
	}

	static var hideReadArticlesInStarred: Bool {
		get {
			UserDefaults.standard.bool(forKey: Key.hideReadArticlesInStarred)
		}
		set {
			UserDefaults.standard.set(newValue, forKey: Key.hideReadArticlesInStarred)
			NotificationCenter.default.post(name: .hideReadArticlesDidChange, object: nil)
		}
	}

	static var hideReadArticlesInFeeds: Bool {
		get {
			UserDefaults.standard.bool(forKey: Key.hideReadArticlesInFeeds)
		}
		set {
			UserDefaults.standard.set(newValue, forKey: Key.hideReadArticlesInFeeds)
			NotificationCenter.default.post(name: .hideReadArticlesDidChange, object: nil)
		}
	}

	static var hideReadArticlesInFolders: Bool {
		get {
			UserDefaults.standard.bool(forKey: Key.hideReadArticlesInFolders)
		}
		set {
			UserDefaults.standard.set(newValue, forKey: Key.hideReadArticlesInFolders)
			NotificationCenter.default.post(name: .hideReadArticlesDidChange, object: nil)
		}
	}

	static func hidesReadArticles(in place: HideReadArticlesPlace) -> Bool {
		switch place {
		case .today:
			hideReadArticlesInToday
		case .starred:
			hideReadArticlesInStarred
		case .feeds:
			hideReadArticlesInFeeds
		case .folders:
			hideReadArticlesInFolders
		}
	}

	static func setHidesReadArticles(_ hidesReadArticles: Bool, in place: HideReadArticlesPlace) {
		switch place {
		case .today:
			hideReadArticlesInToday = hidesReadArticles
		case .starred:
			hideReadArticlesInStarred = hidesReadArticles
		case .feeds:
			hideReadArticlesInFeeds = hidesReadArticles
		case .folders:
			hideReadArticlesInFolders = hidesReadArticles
		}
	}

	static func toggleHidesReadArticles(in place: HideReadArticlesPlace) {
		setHidesReadArticles(!hidesReadArticles(in: place), in: place)
	}

	static var placesHidingReadArticles: Set<HideReadArticlesPlace> {
		Set(HideReadArticlesPlace.allCases.filter { hidesReadArticles(in: $0) })
	}

	static var didMigrateHideReadArticles: Bool {
		get {
			UserDefaults.standard.bool(forKey: Key.didMigrateHideReadArticles)
		}
		set {
			UserDefaults.standard.set(newValue, forKey: Key.didMigrateHideReadArticles)
		}
	}

	/// Selected articles stay in the timeline when filtering would remove them.
	static var timelineKeepSelectedArticles: Bool {
		get {
			UserDefaults.standard.bool(forKey: Key.timelineKeepSelectedArticles)
		}
		set {
			UserDefaults.standard.set(newValue, forKey: Key.timelineKeepSelectedArticles)
			NotificationCenter.default.post(name: .timelineKeepSelectedArticlesDidChange, object: nil)
		}
	}
}

// MARK: - Helpers

extension AppDefaults {

	static func date(for key: String) -> Date? {
		UserDefaults.standard.object(forKey: key) as? Date
	}

	static func setDate(for key: String, _ date: Date?) {
		UserDefaults.standard.set(date, forKey: key)
	}

	static func sortDirection(for key: String) -> ComparisonResult {
		let rawInt = UserDefaults.standard.integer(forKey: key)
		if rawInt == ComparisonResult.orderedAscending.rawValue {
			return .orderedAscending
		}
		return .orderedDescending
	}
}

private extension AppDefaults {

	static var firstRunDate: Date? {
		get {
			date(for: Key.firstRunDate)
		}
		set {
			setDate(for: Key.firstRunDate, newValue)
		}
	}
}
