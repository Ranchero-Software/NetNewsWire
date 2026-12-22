//
//  ArticleThemesManager+Menu.swift
//  NetNewsWire
//
//  Created by Brent Simmons on 10/13/26.
//  Copyright © 2026 Ranchero Software. All rights reserved.
//

import AppKit

extension ArticleThemesManager {

	/// The default theme, a separator, then the other themes. The current theme is checked.
	/// Each item’s representedObject is its theme name.
	@MainActor func makeArticleThemeMenu() -> NSMenu {
		let articleThemeMenu = NSMenu()
		for themeItem in makeArticleThemeMenuItems() {
			themeItem.action = #selector(MainWindowController.selectArticleTheme(_:))
			themeItem.state = themeItem.representedObject as? String == currentThemeName ? .on : .off
			articleThemeMenu.addItem(themeItem)
		}
		return articleThemeMenu
	}

	/// The default theme, a separator, then the other themes, titled with display names.
	/// Each theme item’s representedObject is its theme name.
	@MainActor func makeArticleThemeMenuItems() -> [NSMenuItem] {
		func makeThemeItem(_ themeName: String) -> NSMenuItem {
			let themeItem = NSMenuItem(title: displayName(forThemeName: themeName), action: nil, keyEquivalent: "")
			themeItem.representedObject = themeName
			return themeItem
		}

		var menuItems = [makeThemeItem(AppDefaults.defaultThemeName), NSMenuItem.separator()]
		for themeName in themeNames where themeName != AppDefaults.defaultThemeName {
			menuItems.append(makeThemeItem(themeName))
		}
		return menuItems
	}
}
