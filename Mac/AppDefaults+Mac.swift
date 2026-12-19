//
//  AppDefaults+Mac.swift
//  NetNewsWire
//
//  Created by Brent Simmons on 9/22/17.
//  Copyright © 2017 Ranchero Software. All rights reserved.
//

import AppKit
import Images

extension Notification.Name {
	static let timelineShowSeparatorsDidChange = Notification.Name("TimelineShowSeparatorsDidChangeNotification")
	static let toolbarVisibleItemsDidChange = Notification.Name("ToolbarVisibleItemsDidChangeNotification")
	static let toolbarButtonColorsDidChange = Notification.Name("ToolbarButtonColorsDidChangeNotification")
	static let toolbarButtonStyleDidChange = Notification.Name("ToolbarButtonStyleDidChangeNotification")
	static let toolbarBackgroundDidChange = Notification.Name("ToolbarBackgroundDidChangeNotification")
	static let toolbarDisplayModeDidChange = Notification.Name("ToolbarDisplayModeDidChangeNotification")
	static let fullHeightSidebarDidChange = Notification.Name("FullHeightSidebarDidChangeNotification")
	static let sidebarBackgroundDidChange = Notification.Name("SidebarBackgroundDidChangeNotification")
	static let selectionColorDidChange = Notification.Name("SelectionColorDidChangeNotification")
	static let timelineUnreadIndicatorDidChange = Notification.Name("TimelineUnreadIndicatorDidChangeNotification")
}

/// What the status bar’s count text shows. Clicking the text cycles through them.
enum StatusBarCountMode: Int {
	case unreadCount = 0
	case foldersAndFeeds = 1
	case lastRefresh = 2

	/// The mode after this one when clicking. Skips the unread count when unread counts are hidden.
	func next(includingUnreadCount: Bool) -> StatusBarCountMode {
		switch self {
		case .lastRefresh:
			includingUnreadCount ? .unreadCount : .foldersAndFeeds
		case .unreadCount:
			.foldersAndFeeds
		case .foldersAndFeeds:
			.lastRefresh
		}
	}
}

extension AppDefaults.Key {
	static let secureWindowState = "secureWindowState"
	static let useColumnLayout = "useColumnLayout"
	static let timelineShowSeparators = "timelineShowSeparators"
	static let legacyTimelineShowSeparators = "CorreiaSeparators" // Formerly a hidden pref
	static let showStatusBar = "showStatusBar"
	static let showStatusBarThemeMenu = "showStatusBarThemeMenu"
	static let statusBarCountMode = "statusBarCountMode"
	static let openInBrowserInBackground = "openInBrowserInBackground"
	static let subscribeToFeedsInDefaultBrowser = "subscribeToFeedsInDefaultBrowser"
	static let articleTextSize = "articleTextSize"
	static let refreshInterval = "refreshInterval"
	static let importOPMLAccountID = "importOPMLAccountID"
	static let exportOPMLAccountID = "exportOPMLAccountID"
	static let defaultBrowserID = "defaultBrowserID"
	static let toolbarVisibleItems = "toolbarVisibleItems"
	static let toolbarButtonLightColors = "toolbarButtonLightColors"
	static let toolbarButtonDarkColors = "toolbarButtonDarkColors"
	static let toolbarButtonStyle = "toolbarButtonStyle"
	static let toolbarBackground = "toolbarBackground"
	static let toolbarDisplayMode = "toolbarDisplayMode"
	static let fullHeightSidebar = "fullHeightSidebar"
	static let sidebarBackground = "sidebarBackground"
	static let selectionColor = "selectionColor"
	static let timelineUnreadIndicator = "timelineUnreadIndicator"
	static let didConvertNSToolbarConfiguration = "didConvertNSToolbarConfiguration"

	// Hidden prefs
	static let showDebugMenu = "ShowDebugMenu"
	static let showTitleOnMainWindow = "KafasisTitleMode"
	static let feedDoubleClickMarkAsRead = "GruberFeedDoubleClickMarkAsRead"
	static let suppressSyncOnLaunch = "DevroeSuppressSyncOnLaunch"
	static let webInspectorEnabled = "WebInspectorEnabled"
	static let webInspectorStartsAttached = "__WebInspectorPageGroupLevel1__.WebKit2InspectorStartsAttached"
}

extension AppDefaults {

	static var secureWindowState: Data? {
		get {
			UserDefaults.standard.object(forKey: Key.secureWindowState) as? Data
		}
		set {
			UserDefaults.standard.set(newValue, forKey: Key.secureWindowState)
		}
	}

	static var openInBrowserInBackground: Bool {
		get {
			UserDefaults.standard.bool(forKey: Key.openInBrowserInBackground)
		}
		set {
			UserDefaults.standard.set(newValue, forKey: Key.openInBrowserInBackground)
		}
	}

	// Special case for this default: store/retrieve it from the shared app group
	// defaults, so that it can be resolved by the Safari App Extension.
	static var subscribeToFeedDefaults: UserDefaults {
		if let appGroupID = Bundle.main.object(forInfoDictionaryKey: "AppGroup") as? String,
		   let appGroupDefaults = UserDefaults(suiteName: appGroupID) {
			appGroupDefaults
		} else {
			UserDefaults.standard
		}
	}

	static var subscribeToFeedsInDefaultBrowser: Bool {
		get {
			subscribeToFeedDefaults.bool(forKey: Key.subscribeToFeedsInDefaultBrowser)
		}
		set {
			subscribeToFeedDefaults.set(newValue, forKey: Key.subscribeToFeedsInDefaultBrowser)
		}
	}

	static var importOPMLAccountID: String? {
		get {
			UserDefaults.standard.string(forKey: Key.importOPMLAccountID)
		}
		set {
			UserDefaults.standard.set(newValue, forKey: Key.importOPMLAccountID)
		}
	}

	static var exportOPMLAccountID: String? {
		get {
			UserDefaults.standard.string(forKey: Key.exportOPMLAccountID)
		}
		set {
			UserDefaults.standard.set(newValue, forKey: Key.exportOPMLAccountID)
		}
	}

	static var defaultBrowserID: String? {
		get {
			UserDefaults.standard.string(forKey: Key.defaultBrowserID)
		}
		set {
			UserDefaults.standard.set(newValue, forKey: Key.defaultBrowserID)
		}
	}

	static var showTitleOnMainWindow: Bool {
		UserDefaults.standard.bool(forKey: Key.showTitleOnMainWindow)
	}

	static var showDebugMenu: Bool {
		UserDefaults.standard.bool(forKey: Key.showDebugMenu)
	}

	static var feedDoubleClickMarkAsRead: Bool {
		get {
			UserDefaults.standard.bool(forKey: Key.feedDoubleClickMarkAsRead)
		}
		set {
			UserDefaults.standard.set(newValue, forKey: Key.feedDoubleClickMarkAsRead)
		}
	}

	static var suppressSyncOnLaunch: Bool {
		get {
			UserDefaults.standard.bool(forKey: Key.suppressSyncOnLaunch)
		}
		set {
			UserDefaults.standard.set(newValue, forKey: Key.suppressSyncOnLaunch)
		}
	}

	static var webInspectorEnabled: Bool {
		get {
			UserDefaults.standard.bool(forKey: Key.webInspectorEnabled)
		}
		set {
			UserDefaults.standard.set(newValue, forKey: Key.webInspectorEnabled)
		}
	}

	static var webInspectorStartsAttached: Bool {
		get {
			UserDefaults.standard.bool(forKey: Key.webInspectorStartsAttached)
		}
		set {
			UserDefaults.standard.set(newValue, forKey: Key.webInspectorStartsAttached)
		}
	}

	// Sorting is per window and lives in TimelineWindowState. These two are read-only seeds
	// for a window that has no saved sort, so a setting from before per-window sorting carries over.
	static var timelineSortDirection: ComparisonResult {
		AppDefaults.sortDirection(for: Key.timelineSortDirection)
	}

	static var timelineGroupByFeed: Bool {
		UserDefaults.standard.bool(forKey: Key.timelineGroupByFeed)
	}

	/// Column layout: multi-column timeline table with the article view below it, like Mail’s View > Use Column Layout. Applies to all windows.
	static var useColumnLayout: Bool {
		get {
			UserDefaults.standard.bool(forKey: Key.useColumnLayout)
		}
		set {
			UserDefaults.standard.set(newValue, forKey: Key.useColumnLayout)
		}
	}

	/// The main window status bar. Applies to all windows.
	static var showStatusBar: Bool {
		get {
			UserDefaults.standard.bool(forKey: Key.showStatusBar)
		}
		set {
			UserDefaults.standard.set(newValue, forKey: Key.showStatusBar)
		}
	}

	/// The status bar is off by default on macOS 26 and on by default everywhere else.
	private static var showStatusBarDefault: Bool {
		if #available(macOS 27.0, *) {
			return true
		}
		if #available(macOS 26.0, *) {
			return false
		}
		return true
	}

	static var showStatusBarThemeMenu: Bool {
		get {
			UserDefaults.standard.bool(forKey: Key.showStatusBarThemeMenu)
		}
		set {
			UserDefaults.standard.set(newValue, forKey: Key.showStatusBarThemeMenu)
		}
	}

	static var statusBarCountMode: StatusBarCountMode {
		get {
			StatusBarCountMode(rawValue: UserDefaults.standard.integer(forKey: Key.statusBarCountMode)) ?? .lastRefresh
		}
		set {
			UserDefaults.standard.set(newValue.rawValue, forKey: Key.statusBarCountMode)
		}
	}

	static var timelineShowSeparators: Bool {
		get {
			UserDefaults.standard.bool(forKey: Key.timelineShowSeparators)
		}
		set {
			UserDefaults.standard.set(newValue, forKey: Key.timelineShowSeparators)
			NotificationCenter.default.post(name: .timelineShowSeparatorsDidChange, object: nil)
		}
	}

	/// The toolbar buttons to show. They always appear in `MainWindowToolbarItem`’s order.
	static var toolbarVisibleItems: Set<MainWindowToolbarItem> {
		get {
			guard let rawValues = UserDefaults.standard.stringArray(forKey: Key.toolbarVisibleItems) else {
				return MainWindowToolbarItem.defaultVisibleItems
			}
			return Set(rawValues.compactMap { MainWindowToolbarItem(rawValue: $0) })
		}
		set {
			let rawValues = MainWindowToolbarItem.allCases.filter { newValue.contains($0) }.map(\.rawValue)
			UserDefaults.standard.set(rawValues, forKey: Key.toolbarVisibleItems)
			NotificationCenter.default.post(name: .toolbarVisibleItemsDidChange, object: nil)
		}
	}

	/// Every toolbar button’s light and dark color. A button without a saved color gets its default.
	static var toolbarButtonColors: [MainWindowToolbarItem: ToolbarButtonColorPair] {
		get {
			let lightColors = UserDefaults.standard.dictionary(forKey: Key.toolbarButtonLightColors) as? [String: String] ?? [:]
			let darkColors = UserDefaults.standard.dictionary(forKey: Key.toolbarButtonDarkColors) as? [String: String] ?? [:]
			var colors = [MainWindowToolbarItem: ToolbarButtonColorPair]()
			for item in MainWindowToolbarItem.allCases {
				let light = toolbarButtonColor(lightColors[item.rawValue]) ?? item.defaultColor
				let dark = toolbarButtonColor(darkColors[item.rawValue]) ?? item.defaultColor
				colors[item] = ToolbarButtonColorPair(light: light, dark: dark)
			}
			return colors
		}
		set {
			var lightColors = [String: String]()
			var darkColors = [String: String]()
			for (item, colorPair) in newValue {
				lightColors[item.rawValue] = colorPair.light.rawValue
				darkColors[item.rawValue] = colorPair.dark.rawValue
			}
			UserDefaults.standard.set(lightColors, forKey: Key.toolbarButtonLightColors)
			UserDefaults.standard.set(darkColors, forKey: Key.toolbarButtonDarkColors)
			NotificationCenter.default.post(name: .toolbarButtonColorsDidChange, object: nil)
		}
	}

	static var toolbarButtonStyle: ToolbarButtonStyle {
		get {
			ToolbarButtonStyle(rawValue: UserDefaults.standard.integer(forKey: Key.toolbarButtonStyle)) ?? .glass
		}
		set {
			UserDefaults.standard.set(newValue.rawValue, forKey: Key.toolbarButtonStyle)
			NotificationCenter.default.post(name: .toolbarButtonStyleDidChange, object: nil)
		}
	}

	static var toolbarBackground: ToolbarBackground {
		get {
			ToolbarBackground(rawValue: UserDefaults.standard.integer(forKey: Key.toolbarBackground)) ?? .translucent
		}
		set {
			UserDefaults.standard.set(newValue.rawValue, forKey: Key.toolbarBackground)
			NotificationCenter.default.post(name: .toolbarBackgroundDidChange, object: nil)
		}
	}

	static var toolbarDisplayMode: ToolbarDisplayMode {
		get {
			ToolbarDisplayMode(rawValue: UserDefaults.standard.integer(forKey: Key.toolbarDisplayMode)) ?? .iconOnly
		}
		set {
			UserDefaults.standard.set(newValue.rawValue, forKey: Key.toolbarDisplayMode)
			NotificationCenter.default.post(name: .toolbarDisplayModeDidChange, object: nil)
		}
	}

	/// The sidebar runs up under the toolbar and down under the status bar.
	static var fullHeightSidebar: Bool {
		get {
			UserDefaults.standard.bool(forKey: Key.fullHeightSidebar)
		}
		set {
			UserDefaults.standard.set(newValue, forKey: Key.fullHeightSidebar)
			NotificationCenter.default.post(name: .fullHeightSidebarDidChange, object: nil)
		}
	}

	static var sidebarBackground: SidebarBackground {
		get {
			SidebarBackground(rawValue: UserDefaults.standard.integer(forKey: Key.sidebarBackground)) ?? .niceBlue
		}
		set {
			UserDefaults.standard.set(newValue.rawValue, forKey: Key.sidebarBackground)
			NotificationCenter.default.post(name: .sidebarBackgroundDidChange, object: nil)
		}
	}

	static var selectionColor: SelectionColor {
		get {
			SelectionColor(rawValue: UserDefaults.standard.integer(forKey: Key.selectionColor)) ?? .mutedAccentColor
		}
		set {
			UserDefaults.standard.set(newValue.rawValue, forKey: Key.selectionColor)
			NotificationCenter.default.post(name: .selectionColorDidChange, object: nil)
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

	static var didConvertNSToolbarConfiguration: Bool {
		get {
			UserDefaults.standard.bool(forKey: Key.didConvertNSToolbarConfiguration)
		}
		set {
			UserDefaults.standard.set(newValue, forKey: Key.didConvertNSToolbarConfiguration)
		}
	}

	static var articleTextSize: ArticleTextSize {
		get {
			let rawValue = UserDefaults.standard.integer(forKey: Key.articleTextSize)
			return ArticleTextSize(rawValue: rawValue) ?? ArticleTextSize.large
		}
		set {
			UserDefaults.standard.set(newValue.rawValue, forKey: Key.articleTextSize)
		}
	}

	static var refreshInterval: RefreshInterval {
		get {
			let rawValue = UserDefaults.standard.integer(forKey: Key.refreshInterval)
			return RefreshInterval(rawValue: rawValue) ?? .every2Hours
		}
		set {
			UserDefaults.standard.set(newValue.rawValue, forKey: Key.refreshInterval)
		}
	}

	@MainActor static func registerDefaults() {
		migrateLegacyTimelineShowSeparators()

		#if DEBUG
 		let showDebugMenu = true
 		#else
 		let showDebugMenu = false
 		#endif

		let platformDefaults: [String: Any] = [
			Key.useColumnLayout: false,
			Key.showStatusBar: Self.showStatusBarDefault,
			Key.showStatusBarThemeMenu: true,
			Key.statusBarCountMode: StatusBarCountMode.lastRefresh.rawValue,
			"NSScrollViewShouldScrollUnderTitlebar": false,
			Key.refreshInterval: RefreshInterval.every2Hours.rawValue,
			Key.showDebugMenu: showDebugMenu,
			Key.timelineShowSeparators: false,
			Key.timelineIconDimension: IconSize.large.rawValue,
			Key.timelineNumberOfLines: 3,
			Key.toolbarButtonStyle: ToolbarButtonStyle.glass.rawValue,
			Key.toolbarBackground: ToolbarBackground.translucent.rawValue,
			Key.toolbarDisplayMode: ToolbarDisplayMode.iconOnly.rawValue,
			Key.fullHeightSidebar: true,
			Key.sidebarBackground: SidebarBackground.niceBlue.rawValue,
			Key.selectionColor: SelectionColor.mutedAccentColor.rawValue,
			Key.timelineUnreadIndicator: TimelineUnreadIndicator.accentColor.rawValue
		]

		let defaults = commonRegisteredDefaults.merging(platformDefaults) { _, platformValue in platformValue }
		UserDefaults.standard.register(defaults: defaults)
	}

	/// The Customize Toolbar settings, with the notification each one posts.
	private static let toolbarKeysAndNotifications: [(String, Notification.Name)] = [
		(Key.toolbarVisibleItems, .toolbarVisibleItemsDidChange),
		(Key.toolbarButtonLightColors, .toolbarButtonColorsDidChange),
		(Key.toolbarButtonDarkColors, .toolbarButtonColorsDidChange),
		(Key.toolbarButtonStyle, .toolbarButtonStyleDidChange),
		(Key.toolbarBackground, .toolbarBackgroundDidChange),
		(Key.toolbarDisplayMode, .toolbarDisplayModeDidChange),
		(Key.fullHeightSidebar, .fullHeightSidebarDidChange)
	]

	/// Puts the Customize Toolbar settings back to their registered defaults.
	static func resetToolbarToDefaults() {
		for (key, _) in toolbarKeysAndNotifications {
			UserDefaults.standard.removeObject(forKey: key)
		}
		for notificationName in Set(toolbarKeysAndNotifications.map { $0.1 }) {
			NotificationCenter.default.post(name: notificationName, object: nil)
		}
	}

	/// True when every Customize Toolbar setting has its default value, whether or not a value is saved.
	static var isToolbarAtDefaults: Bool {
		guard toolbarVisibleItems == MainWindowToolbarItem.defaultVisibleItems, toolbarButtonColors == MainWindowToolbarItem.defaultButtonColors else {
			return false
		}
		let registeredDefaults = UserDefaults.standard.volatileDomain(forName: UserDefaults.registrationDomain)
		return toolbarKeysAndNotifications.allSatisfy { key, _ in
			guard let registeredValue = registeredDefaults[key] as? NSObject else {
				return true
			}
			return (UserDefaults.standard.object(forKey: key) as? NSObject) == registeredValue
		}
	}

	private static func toolbarButtonColor(_ rawValue: String?) -> ToolbarButtonColor? {
		guard let rawValue else {
			return nil
		}
		return ToolbarButtonColor(rawValue: rawValue)
	}

	/// Carries a true value over from the old hidden-pref key, then removes the old key.
	private static func migrateLegacyTimelineShowSeparators() {
		if UserDefaults.standard.bool(forKey: Key.legacyTimelineShowSeparators) {
			UserDefaults.standard.set(true, forKey: Key.timelineShowSeparators)
		}
		UserDefaults.standard.removeObject(forKey: Key.legacyTimelineShowSeparators)
	}
}
