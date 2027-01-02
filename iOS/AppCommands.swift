//
//  AppCommands.swift
//  NetNewsWire-iOS
//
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
			menuCommand(title: NSLocalizedString("Refresh", comment: "Refresh"), action: #selector(AppCommandResponder.refresh(_:)), input: "r", modifiers: [.command])
		])
		builder.insertChild(refreshGroup, atStartOfMenu: .file)

		let newItemsGroup = UIMenu(title: "", options: .displayInline, children: [
			menuCommand(title: NSLocalizedString("New Feed", comment: "Command"), action: #selector(AppCommandResponder.addNewFeed(_:)), input: "n", modifiers: [.command]),
			menuCommand(title: NSLocalizedString("New Folder", comment: "Command"), action: #selector(AppCommandResponder.addNewFolder(_:)), input: "n", modifiers: [.command, .shift])
		])
		builder.insertChild(newItemsGroup, atStartOfMenu: .file)
	}

	// MARK: - Find

	static func findMenu(_ builder: UIMenuBuilder) {
		let articleSearch = menuCommand(title: NSLocalizedString("Article Search", comment: "Article Search"), action: #selector(AppCommandResponder.articleSearch(_:)), input: "f", modifiers: [.command, .alternate])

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
			menuCommand(title: NSLocalizedString("Newest Article on Top", comment: "Sort direction"), action: #selector(AppCommandResponder.sortByNewestArticleOnTop(_:))),
			menuCommand(title: NSLocalizedString("Oldest Article on Top", comment: "Sort direction"), action: #selector(AppCommandResponder.sortByOldestArticleOnTop(_:)))
		])
		let hideReadFeedsCommand = menuCommand(title: NSLocalizedString("Hide Read Feeds", comment: "Command"), action: #selector(AppCommandResponder.toggleReadFeedsFilter(_:)), input: "f", modifiers: [.command, .shift])

		// Sidebar, then timeline, like the Mac View menu.
		let timelineGroup = UIMenu(title: "", options: .displayInline, children: [
			sortByMenu,
			menuCommand(title: NSLocalizedString("Group by Feed", comment: "Group by Feed"), action: #selector(AppCommandResponder.groupByFeedToggled(_:))),
			menuCommand(title: NSLocalizedString("Clean Up", comment: "Clean Up button"), action: #selector(AppCommandResponder.cleanUp(_:)), input: "'", modifiers: [.command]),
			menuCommand(title: NSLocalizedString("Hide Read Articles", comment: "Command"), action: #selector(AppCommandResponder.toggleReadArticlesFilter(_:)), input: "h", modifiers: [.command, .shift])
		])

		// The system's sidebar group already has Show Sidebar (ctrl-cmd-S), so
		// Hide Read Feeds joins it rather than adding its own toggle.
		builder.replaceChildren(ofMenu: .sidebar) { $0 + [hideReadFeedsCommand] }
		builder.insertSibling(timelineGroup, afterMenu: .sidebar)
	}

	// MARK: - Go

	static func goMenu(_ builder: UIMenuBuilder) {
		let nextUnreadCommand = menuCommand(title: NSLocalizedString("Next Unread", comment: "Next Unread"), action: #selector(AppCommandResponder.nextUnread(_:)), input: "/", modifiers: [.command])
		let smartFeedsGroup = UIMenu(title: "", options: .displayInline, children: [
			menuCommand(title: NSLocalizedString("Today", comment: "Today pseudo-feed title"), action: #selector(AppCommandResponder.goToToday(_:)), input: "1", modifiers: [.command]),
			menuCommand(title: NSLocalizedString("All Unread", comment: "All Unread pseudo-feed title"), action: #selector(AppCommandResponder.goToAllUnread(_:)), input: "2", modifiers: [.command]),
			menuCommand(title: NSLocalizedString("Starred", comment: "Starred"), action: #selector(AppCommandResponder.goToStarred(_:)), input: "3", modifiers: [.command])
		])

		let goMenu = UIMenu(title: NSLocalizedString("Go", comment: "Go"), identifier: goMenuIdentifier, children: [nextUnreadCommand, smartFeedsGroup])

		builder.insertSibling(goMenu, afterMenu: .view)
	}

	// MARK: - Article

	static func articleMenu(_ builder: UIMenuBuilder) {
		let markGroup = UIMenu(title: "", options: .displayInline, children: [
			menuCommand(title: NSLocalizedString("Mark as Read", comment: "Command"), action: #selector(AppCommandResponder.toggleRead(_:)), input: "u", modifiers: [.command, .shift]),
			menuCommand(title: NSLocalizedString("Mark All as Read", comment: "Command"), action: #selector(AppCommandResponder.markAllAsRead(_:)), input: "k", modifiers: [.command]),
			menuCommand(title: NSLocalizedString("Mark Above as Read", comment: "Command"), action: #selector(AppCommandResponder.markAboveAsRead(_:)), input: "k", modifiers: [.command, .control]),
			menuCommand(title: NSLocalizedString("Mark Below as Read", comment: "Command"), action: #selector(AppCommandResponder.markBelowAsRead(_:)), input: "k", modifiers: [.command, .shift])
		])

		let starredGroup = UIMenu(title: "", options: .displayInline, children: [
			menuCommand(title: NSLocalizedString("Mark as Starred", comment: "Command"), action: #selector(AppCommandResponder.toggleStarred(_:)), input: "l", modifiers: [.command, .shift])
		])

		let readerGroup = UIMenu(title: "", options: .displayInline, children: [
			menuCommand(title: NSLocalizedString("Show Reader View", comment: "Show Reader View"), action: #selector(AppCommandResponder.toggleReaderView(_:)), input: "r", modifiers: [.command, .shift]),
			// RootSplitViewController titles these two from the Open Links in NetNewsWire setting.
			menuCommand(title: NSLocalizedString("Open in Browser", comment: "Command"), action: #selector(AppCommandResponder.openArticleInBrowser(_:)), input: UIKeyCommand.inputRightArrow, modifiers: [.command]),
			menuCommand(title: NSLocalizedString("Open in NetNewsWire", comment: "Open in NetNewsWire"), action: #selector(AppCommandResponder.openInBrowserUsingOppositeOfSettings(_:)), input: UIKeyCommand.inputRightArrow, modifiers: [.command, .shift]),
			menuCommand(title: NSLocalizedString("Get Feed Info", comment: "Get Feed Info"), action: #selector(AppCommandResponder.showFeedInspector(_:)), input: "i", modifiers: [.command])
		])

		let articleMenu = UIMenu(title: NSLocalizedString("Article", comment: "Article"), identifier: articleMenuIdentifier, children: [markGroup, starredGroup, readerGroup])
		builder.insertSibling(articleMenu, afterMenu: goMenuIdentifier)
	}
}

/// The responder-chain actions bound to the menu items above.
///
/// No single object conforms to this protocol; its methods are implemented
/// across the responder chain (the split view, feeds, timeline, and article
/// view controllers). Declaring them here lets the menus use `#selector`, so a
/// misspelled or renamed action is a compile error rather than a dead menu item.
@objc private protocol AppCommandResponder {

	// File
	func refresh(_ sender: Any?)
	func addNewFeed(_ sender: Any?)
	func addNewFolder(_ sender: Any?)

	// Find
	func articleSearch(_ sender: Any?)

	// View
	func sortByNewestArticleOnTop(_ sender: Any?)
	func sortByOldestArticleOnTop(_ sender: Any?)
	func groupByFeedToggled(_ sender: Any?)
	func cleanUp(_ sender: Any?)
	func toggleReadArticlesFilter(_ sender: Any?)
	func toggleReadFeedsFilter(_ sender: Any?)

	// Go
	func nextUnread(_ sender: Any?)
	func goToToday(_ sender: Any?)
	func goToAllUnread(_ sender: Any?)
	func goToStarred(_ sender: Any?)

	// Article
	func toggleRead(_ sender: Any?)
	func markAllAsRead(_ sender: Any?)
	func markAboveAsRead(_ sender: Any?)
	func markBelowAsRead(_ sender: Any?)
	func toggleStarred(_ sender: Any?)
	func toggleReaderView(_ sender: Any?)
	func openArticleInBrowser(_ sender: Any?)
	func openInBrowserUsingOppositeOfSettings(_ sender: Any?)
	func showFeedInspector(_ sender: Any?)
}
