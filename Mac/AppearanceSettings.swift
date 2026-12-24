//
//  AppearanceSettings.swift
//  NetNewsWire
//
//  Created by Brent Simmons on 12/17/26.
//

import AppKit

/// The buttons the main window toolbar can show. The search field is always shown, so it’s not here.
/// Raw values are stored in UserDefaults.
enum MainWindowToolbarItem: String, CaseIterable, Sendable {
	// Sidebar group
	case toggleSidebar
	case refresh
	case add
	// Timeline group
	case markAllAsRead
	case readArticlesFilter
	case cleanUp
	// Article group
	case markRead
	case star
	case nextUnread
	case readerView
	case share
	case openInBrowser
	case articleThemeMenu

	static let defaultVisibleItems = Set(allCases).subtracting([.cleanUp, .articleThemeMenu])

	static var defaultButtonColors: [Self: ToolbarButtonColorPair] {
		Dictionary(uniqueKeysWithValues: allCases.map { ($0, ToolbarButtonColorPair(light: $0.defaultColor, dark: $0.defaultColor)) })
	}

	static var allBlackOrWhiteButtonColors: [Self: ToolbarButtonColorPair] {
		Dictionary(uniqueKeysWithValues: allCases.map { ($0, ToolbarButtonColorPair(light: .blackOrWhite, dark: .blackOrWhite)) })
	}

	/// The symbol, in its default state for buttons that change with state.
	@MainActor var image: NSImage {
		switch self {
		case .toggleSidebar:
			Assets.Images.toggleSidebar
		case .refresh:
			Assets.Images.refresh
		case .add:
			Assets.Images.addNewSidebarItem
		case .markAllAsRead:
			Assets.Images.markAllAsRead
		case .readArticlesFilter:
			Assets.Images.filterInactive
		case .cleanUp:
			Assets.Images.cleanUp
		case .markRead:
			Assets.Images.readClosed
		case .star:
			Assets.Images.starOpen
		case .nextUnread:
			Assets.Images.nextUnread
		case .readerView:
			Assets.Images.articleExtractorOff
		case .share:
			Assets.Images.share
		case .openInBrowser:
			Assets.Images.openInBrowser
		case .articleThemeMenu:
			Assets.Images.articleTheme
		}
	}

	var title: String {
		switch self {
		case .toggleSidebar:
			NSLocalizedString("Toggle Sidebar", comment: "Toggle Sidebar")
		case .refresh:
			NSLocalizedString("Refresh", comment: "Refresh")
		case .add:
			NSLocalizedString("Add Item", comment: "Add Item")
		case .markAllAsRead:
			NSLocalizedString("Mark All as Read", comment: "Command")
		case .readArticlesFilter:
			NSLocalizedString("Read Articles Filter", comment: "Read Articles Filter")
		case .cleanUp:
			NSLocalizedString("Clean Up", comment: "Clean Up button")
		case .markRead:
			NSLocalizedString("Mark Read", comment: "command")
		case .star:
			NSLocalizedString("Star", comment: "Star")
		case .nextUnread:
			NSLocalizedString("Next Unread", comment: "Next Unread")
		case .readerView:
			NSLocalizedString("Reader View", comment: "Reader View")
		case .share:
			NSLocalizedString("Share", comment: "Share button")
		case .openInBrowser:
			NSLocalizedString("Open in Browser", comment: "Command")
		case .articleThemeMenu:
			NSLocalizedString("Article Theme", comment: "Article Theme")
		}
	}

	/// Every label the button may show. It’s laid out for the widest, so it keeps its width when its label changes.
	var labels: [String] {
		switch self {
		case .markRead:
			[title, Self.markUnreadLabel]
		case .star:
			[title, Self.unstarLabel]
		default:
			[title]
		}
	}

	/// Labels shown only in Text Only, where there’s no image to show the button’s state.
	var textOnlyLabels: [String] {
		switch self {
		case .readArticlesFilter:
			[Self.readArticlesFilterOnLabel, Self.readArticlesFilterOffLabel]
		default:
			[]
		}
	}

	static var readArticlesFilterOnLabel: String {
		NSLocalizedString("Read Articles Filter: On", comment: "Read Articles Filter: On")
	}

	static var readArticlesFilterOffLabel: String {
		NSLocalizedString("Read Articles Filter: Off", comment: "Read Articles Filter: Off")
	}

	static var markUnreadLabel: String {
		NSLocalizedString("Mark Unread", comment: "command")
	}

	static var unstarLabel: String {
		NSLocalizedString("Unstar", comment: "Unstar")
	}

	var defaultColor: ToolbarButtonColor {
		switch self {
		case .refresh, .markAllAsRead, .markRead, .nextUnread:
			.accentColor
		case .add, .share:
			.purple
		case .star:
			.star
		case .toggleSidebar, .readArticlesFilter, .cleanUp, .readerView, .openInBrowser, .articleThemeMenu:
			.blackOrWhite
		}
	}
}

/// A toolbar button’s tint. Raw values are stored in UserDefaults.
enum ToolbarButtonColor: String, CaseIterable, Sendable {
	/// Black in light mode and white in dark mode. Stored as "gray", its earlier name.
	case blackOrWhite = "gray"
	/// The system accent color from System Settings, which is NetNewsWire’s blue when the accent is Multicolor.
	case accentColor
	case star
	case purple
	case red
	case orange
	case green
	/// NetNewsWire’s own blue, whatever the system accent color.
	case blue
	case teal
	case pink

	/// Matches a standard toolbar’s symbols, which are more opaque than .labelColor.
	@MainActor private static let blackOrWhiteColor = NSColor.dynamicColor(light: .black, dark: .white)

	// Darker than a button’s standard tint, which washes out over colored or gradient backgrounds.
	@MainActor var color: NSColor {
		switch self {
		case .blackOrWhite:
			Self.blackOrWhiteColor
		case .accentColor:
			.controlAccentColor
		case .star:
			Assets.Colors.star
		case .purple:
			.systemPurple
		case .red:
			.systemRed
		case .orange:
			.systemOrange
		case .green:
			.systemGreen
		case .blue:
			Assets.Colors.primaryAccent
		case .teal:
			.systemTeal
		case .pink:
			.systemPink
		}
	}

	/// The name in the Light or Dark column of Customize Toolbar.
	func title(isDark: Bool) -> String {
		switch self {
		case .blackOrWhite:
			if isDark {
				NSLocalizedString("White", comment: "White")
			} else {
				NSLocalizedString("Black", comment: "Black")
			}
		case .accentColor:
			NSLocalizedString("Accent Color", comment: "Accent Color")
		case .star:
			NSLocalizedString("Star", comment: "Star")
		case .purple:
			NSLocalizedString("Purple", comment: "Purple")
		case .red:
			NSLocalizedString("Red", comment: "Red")
		case .orange:
			NSLocalizedString("Orange", comment: "Orange")
		case .green:
			NSLocalizedString("Green", comment: "Green")
		case .blue:
			NSLocalizedString("Blue", comment: "Blue")
		case .teal:
			NSLocalizedString("Teal", comment: "Teal")
		case .pink:
			NSLocalizedString("Pink", comment: "Pink")
		}
	}
}

/// A toolbar button’s color choice for light mode and for dark mode.
struct ToolbarButtonColorPair: Equatable, Sendable {

	let light: ToolbarButtonColor
	let dark: ToolbarButtonColor
}

enum ToolbarButtonStyle: Int, CaseIterable, Sendable {
	/// Needs macOS 26 or later. Earlier systems draw plain.
	case glass = 0
	case plain = 1
}

enum ToolbarBackground: Int, CaseIterable, Sendable {
	/// The system’s title bar material, with content scrolling under it.
	case translucent = 0
	/// Opaque, in the color the translucent toolbar usually appears.
	case solid = 1
	case gradient = 2
}

/// Raw values match `NSToolbar.DisplayMode`’s.
enum ToolbarDisplayMode: Int, CaseIterable, Sendable {
	case iconAndText = 1
	case iconOnly = 2
	case textOnly = 3

	var title: String {
		switch self {
		case .iconAndText:
			NSLocalizedString("Icon and Text", comment: "Icon and Text")
		case .iconOnly:
			NSLocalizedString("Icon Only", comment: "Icon Only")
		case .textOnly:
			NSLocalizedString("Text Only", comment: "Text Only")
		}
	}
}

enum SidebarBackground: Int, CaseIterable, Sendable {
	/// The system’s translucent sidebar.
	case system = 0
	case solidGray = 1
	/// A wash of NetNewsWire’s own blue, never the system accent color.
	case niceBlue = 2
	/// A blue-gray, darker than Solid Gray in light mode and lighter in dark mode.
	case slate = 3
	/// A dark blue-gray, even in light mode.
	case ink = 4

	/// For the sidebar’s content, and whatever sits over a full-height sidebar. Nil to inherit.
	@MainActor var appearance: NSAppearance? {
		switch self {
		case .ink:
			NSAppearance(named: .darkAqua)
		case .system, .solidGray, .niceBlue, .slate:
			nil
		}
	}
}

/// The color of a focused selection in the sidebar and timeline.
enum SelectionColor: Int, CaseIterable, Sendable {
	case accentColor = 0
	/// Calculated from the system accent color.
	case mutedAccentColor = 1
	case gray = 2
}

enum TimelineUnreadIndicator: Int, CaseIterable, Sendable {
	/// Muted when the selection color setting is.
	case accentColor = 0
	case gray = 1
	/// No dot, though its space stays so titles don’t shift.
	case none = 2

	@MainActor static let grayColor = NSColor.dynamicColor(light: NSColor(white: 0, alpha: 0.5), dark: NSColor(white: 1, alpha: 0.5))

	/// Nil for no dot.
	@MainActor var color: NSColor? {
		switch self {
		case .accentColor:
			AppDefaults.selectionColor == .mutedAccentColor ? .mutedAccentMark : .controlAccentColor
		case .gray:
			Self.grayColor
		case .none:
			nil
		}
	}
}
