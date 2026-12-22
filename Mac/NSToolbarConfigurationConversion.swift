//
//  NSToolbarConfigurationConversion.swift
//  NetNewsWire
//
//  Created by Brent Simmons on 12/17/26.
//

import AppKit

/// Turns the main window `NSToolbar` customization that AppKit saved into the custom toolbar’s settings, once.
/// Keeps which items were shown and the display mode, not their order.
/// The saved configuration stays in UserDefaults, so an older build still finds it.
struct NSToolbarConfigurationConversion {

	struct Settings: Equatable {
		let visibleItems: Set<MainWindowToolbarItem>
		let displayMode: ToolbarDisplayMode
	}

	private static let configurationKey = "NSToolbar Configuration MainWindowToolbar"
	private static let itemIdentifiersKey = "TB Item Identifiers"
	private static let displayModeKey = "TB Display Mode"

	private static let items: [String: MainWindowToolbarItem] = {
		var items = itemsWithFixedIdentifiers
		// NSToolbarItem.Identifier.toggleSidebar’s raw value isn’t NSToolbarToggleSidebarItemIdentifier on every macOS version.
		items[toggleSidebarIdentifier] = .toggleSidebar
		items[NSToolbarItem.Identifier.toggleSidebar.rawValue] = .toggleSidebar
		return items
	}()

	private static let toggleSidebarIdentifier = "NSToolbarToggleSidebarItemIdentifier"

	private static let itemsWithFixedIdentifiers: [String: MainWindowToolbarItem] = [
		"refresh": .refresh,
		"newSidebarItemMenu": .add,
		"markAllAsRead": .markAllAsRead,
		"toggleReadArticlesFilter": .readArticlesFilter,
		"cleanUp": .cleanUp,
		"markRead": .markRead,
		"markStar": .star,
		"nextUnread": .nextUnread,
		"readerView": .readerView,
		"share": .share,
		"openInBrowser": .openInBrowser,
		"articleThemeMenu": .articleThemeMenu
	]

	/// Run at launch, before the main window is built.
	static func convertIfNeeded() {
		guard !AppDefaults.didConvertNSToolbarConfiguration else {
			return
		}
		AppDefaults.didConvertNSToolbarConfiguration = true

		guard let configuration = UserDefaults.standard.dictionary(forKey: configurationKey) else {
			return
		}
		let settings = settings(from: configuration)
		AppDefaults.toolbarVisibleItems = settings.visibleItems
		AppDefaults.toolbarDisplayMode = settings.displayMode
	}

	/// Unknown identifiers, the search field, spaces, and separators are ignored.
	static func settings(from configuration: [String: Any]) -> Settings {
		let visibleItems: Set<MainWindowToolbarItem>
		if let identifiers = configuration[itemIdentifiersKey] as? [String] {
			visibleItems = Set(identifiers.compactMap { items[$0] })
		} else {
			visibleItems = MainWindowToolbarItem.defaultVisibleItems
		}
		return Settings(visibleItems: visibleItems, displayMode: displayMode(configuration[displayModeKey] as? Int))
	}

	private static func displayMode(_ rawValue: Int?) -> ToolbarDisplayMode {
		guard let rawValue, let displayMode = NSToolbar.DisplayMode(rawValue: UInt(rawValue)) else {
			return .iconOnly
		}
		switch displayMode {
		case .iconAndLabel:
			return .iconAndText
		case .labelOnly:
			return .textOnly
		case .iconOnly, .default:
			return .iconOnly
		@unknown default:
			return .iconOnly
		}
	}
}
