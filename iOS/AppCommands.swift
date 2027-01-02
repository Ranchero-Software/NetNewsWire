//
//  AppCommands.swift
//  NetNewsWire-iOS
//
//  Created by Dave Marquard on 8/29/26.
//  Copyright © 2026 Ranchero Software. All rights reserved.
//

import UIKit

/// The iPad menu bar, organized to mirror the Mac app's menus.
@MainActor struct AppCommands {

	static func buildMenus(with builder: UIMenuBuilder) {
		// NetNewsWire has no rich-text editing, and Format’s Italic (cmd-I)
		// conflicts with Get Feed Info. The macOS app has no Format menu either.
		builder.remove(menu: .format)

		fileMenu(builder)
		findMenu(builder)
		viewMenu(builder)
		goMenu(builder)
		articleMenu(builder)
	}
}

private extension AppCommands {

	static let goMenuIdentifier = UIMenu.Identifier(rawValue: "com.ranchero.NetNewsWire.go")
	static let articleMenuIdentifier = UIMenu.Identifier(rawValue: "com.ranchero.NetNewsWire.article")

	static func menuCommand(title: String, action: Selector, input: String? = nil, modifiers: UIKeyModifierFlags = []) -> UIMenuElement {
		guard let input else {
			return UICommand(title: title, action: action)
		}
		let command = UIKeyCommand(title: title, action: action, input: input, modifierFlags: modifiers)

		// Several of these shortcuts (cmd-F, option-cmd-F, cmd-I) are ones UIKit also binds to
		// system text behavior, so the menu item has to win. The exceptions are cmd-rightArrow
		// and shift-cmd-rightArrow, which move the cursor when a text field has focus.
		command.wantsPriorityOverSystemBehavior = input != UIKeyCommand.inputRightArrow
		return command
	}

	// MARK: - File

	static func fileMenu(_ builder: UIMenuBuilder) {

		// Each group is inserted at the start of the File menu, so the groups appear
		// in the reverse of the order they're added here: New, then Refresh.
		// That matches the Mac app's File menu.
		let refreshGroup = UIMenu(title: "", options: .displayInline, children: [
			menuCommand(title: NSLocalizedString("Refresh", comment: "Refresh"), action: #selector(RootSplitViewController.refresh(_:)), input: "r", modifiers: [.command])
		])
		builder.insertChild(refreshGroup, atStartOfMenu: .file)

		let newItemsGroup = UIMenu(title: "", options: .displayInline, children: [
			menuCommand(title: NSLocalizedString("New Feed", comment: "New Feed"), action: #selector(RootSplitViewController.addNewFeed(_:)), input: "n", modifiers: [.command]),
			menuCommand(title: NSLocalizedString("New Folder", comment: "New Folder"), action: #selector(RootSplitViewController.addNewFolder(_:)), input: "n", modifiers: [.command, .shift])
		])
		builder.insertChild(newItemsGroup, atStartOfMenu: .file)
	}

	// MARK: - Find

	static func findMenu(_ builder: UIMenuBuilder) {
		let articleSearch = menuCommand(title: NSLocalizedString("Article Search", comment: "Article Search"), action: #selector(RootSplitViewController.articleSearch(_:)), input: "f", modifiers: [.command, .alternate])

		// Keep the system Find menu (Find, Find Next, Find Previous) for Find in Article,
		// minus Find and Replace: articles aren’t editable, and its option-cmd-F is Article Search’s.
		builder.replaceChildren(ofMenu: .find) { children in
			[articleSearch] + removingFindAndReplace(from: children)
		}
	}

	/// The system Find menu nests its commands in inline groups.
	static func removingFindAndReplace(from elements: [UIMenuElement]) -> [UIMenuElement] {
		elements.compactMap { element in
			if let menu = element as? UIMenu {
				return menu.replacingChildren(removingFindAndReplace(from: menu.children))
			}
			if let command = element as? UICommand, command.action == #selector(UIResponderStandardEditActions.findAndReplace(_:)) {
				return nil
			}
			return element
		}
	}

	// MARK: - View

	static func viewMenu(_ builder: UIMenuBuilder) {
		let sortByMenu = UIMenu(title: NSLocalizedString("Sort Articles By", comment: "Sort Articles By"), children: [
			menuCommand(title: NSLocalizedString("Newest Article on Top", comment: "Sort direction"), action: #selector(RootSplitViewController.sortByNewestArticleOnTop(_:))),
			menuCommand(title: NSLocalizedString("Oldest Article on Top", comment: "Sort direction"), action: #selector(RootSplitViewController.sortByOldestArticleOnTop(_:)))
		])
		let hideReadFeedsCommand = menuCommand(title: NSLocalizedString("Hide Read Feeds", comment: "Hide Read Feeds"), action: #selector(RootSplitViewController.toggleReadFeedsFilter(_:)), input: "f", modifiers: [.command, .shift])

		// Sidebar, then timeline, like the Mac View menu.
		let timelineGroup = UIMenu(title: "", options: .displayInline, children: [
			sortByMenu,
			menuCommand(title: NSLocalizedString("Group by Feed", comment: "Group by Feed"), action: #selector(RootSplitViewController.groupByFeedToggled(_:))),
			menuCommand(title: NSLocalizedString("Clean Up", comment: "Clean Up button"), action: #selector(RootSplitViewController.cleanUp(_:)), input: "'", modifiers: [.command]),
			menuCommand(title: NSLocalizedString("Hide Read Articles", comment: "Hide Read Articles"), action: #selector(RootSplitViewController.toggleReadArticlesFilter(_:)), input: "h", modifiers: [.command, .shift])
		])

		// The system's sidebar group already has Show Sidebar (ctrl-cmd-S), so
		// Hide Read Feeds joins it rather than adding its own toggle.
		builder.replaceChildren(ofMenu: .sidebar) { $0 + [hideReadFeedsCommand] }
		builder.insertSibling(timelineGroup, afterMenu: .sidebar)
	}

	// MARK: - Go

	static func goMenu(_ builder: UIMenuBuilder) {
		let nextUnreadCommand = menuCommand(title: NSLocalizedString("Next Unread", comment: "Next Unread"), action: #selector(RootSplitViewController.nextUnread(_:)), input: "/", modifiers: [.command])
		let smartFeedsGroup = UIMenu(title: "", options: .displayInline, children: [
			menuCommand(title: NSLocalizedString("Today", comment: "Today pseudo-feed title"), action: #selector(RootSplitViewController.goToToday(_:)), input: "1", modifiers: [.command]),
			menuCommand(title: NSLocalizedString("All Unread", comment: "All Unread pseudo-feed title"), action: #selector(RootSplitViewController.goToAllUnread(_:)), input: "2", modifiers: [.command]),
			menuCommand(title: NSLocalizedString("Starred", comment: "Starred"), action: #selector(RootSplitViewController.goToStarred(_:)), input: "3", modifiers: [.command])
		])

		let goMenu = UIMenu(title: NSLocalizedString("Go", comment: "Go"), identifier: goMenuIdentifier, children: [nextUnreadCommand, smartFeedsGroup])

		builder.insertSibling(goMenu, afterMenu: .view)
	}

	// MARK: - Article

	static func articleMenu(_ builder: UIMenuBuilder) {
		let markGroup = UIMenu(title: "", options: .displayInline, children: [
			menuCommand(title: NSLocalizedString("Mark as Read", comment: "Mark as Read"), action: #selector(RootSplitViewController.toggleRead(_:)), input: "u", modifiers: [.command, .shift]),
			menuCommand(title: NSLocalizedString("Mark All as Read", comment: "Mark All as Read"), action: #selector(RootSplitViewController.markAllAsRead(_:)), input: "k", modifiers: [.command]),
			menuCommand(title: NSLocalizedString("Mark Above as Read", comment: "Mark Above as Read"), action: #selector(RootSplitViewController.markAboveAsRead(_:)), input: "k", modifiers: [.command, .control]),
			menuCommand(title: NSLocalizedString("Mark Below as Read", comment: "Mark Below as Read"), action: #selector(RootSplitViewController.markBelowAsRead(_:)), input: "k", modifiers: [.command, .shift])
		])

		let starredGroup = UIMenu(title: "", options: .displayInline, children: [
			menuCommand(title: NSLocalizedString("Mark as Starred", comment: "Mark as Starred"), action: #selector(RootSplitViewController.toggleStarred(_:)), input: "l", modifiers: [.command, .shift])
		])

		let readerGroup = UIMenu(title: "", options: .displayInline, children: [
			menuCommand(title: NSLocalizedString("Show Reader View", comment: "Show Reader View"), action: #selector(RootSplitViewController.toggleReaderView(_:)), input: "r", modifiers: [.command, .shift]),
			// RootSplitViewController titles these two from the Open Links in NetNewsWire setting.
			// These titles match the setting’s default.
			menuCommand(title: NSLocalizedString("Open in NetNewsWire", comment: "Open in NetNewsWire"), action: #selector(RootSplitViewController.openArticleInBrowser(_:)), input: UIKeyCommand.inputRightArrow, modifiers: [.command]),
			menuCommand(title: NSLocalizedString("Open in Browser", comment: "Open in Browser"), action: #selector(RootSplitViewController.openInBrowserUsingOppositeOfSettings(_:)), input: UIKeyCommand.inputRightArrow, modifiers: [.command, .shift]),
			menuCommand(title: NSLocalizedString("Get Feed Info", comment: "Get Feed Info"), action: #selector(RootSplitViewController.showFeedInspector(_:)), input: "i", modifiers: [.command])
		])

		let articleMenu = UIMenu(title: NSLocalizedString("Article", comment: "Article"), identifier: articleMenuIdentifier, children: [markGroup, starredGroup, readerGroup])
		builder.insertSibling(articleMenu, afterMenu: goMenuIdentifier)
	}
}
