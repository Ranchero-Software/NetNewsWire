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

	var defaultColor: ToolbarButtonColor {
		switch self {
		case .refresh, .markAllAsRead, .markRead, .nextUnread:
			.accentColor
		case .add, .share:
			.purple
		case .star:
			.star
		case .toggleSidebar, .readArticlesFilter, .cleanUp, .readerView, .openInBrowser, .articleThemeMenu:
			.gray
		}
	}
}

/// A toolbar button’s tint. Raw values are stored in UserDefaults.
enum ToolbarButtonColor: String, CaseIterable, Sendable {
	case gray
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

	/// Nil for gray, which leaves the button’s standard tint.
	@MainActor var color: NSColor? {
		switch self {
		case .gray:
			nil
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
	case solidGray = 1
	case gradient = 2
}

/// Raw values match `NSToolbar.DisplayMode`’s.
enum ToolbarDisplayMode: Int, CaseIterable, Sendable {
	case iconAndText = 1
	case iconOnly = 2
	case textOnly = 3
}

enum SidebarBackground: Int, CaseIterable, Sendable {
	/// The system’s translucent sidebar.
	case system = 0
	case solidGray = 1
	/// A wash of NetNewsWire’s own blue, never the system accent color.
	case niceBlue = 2
}

enum TimelineUnreadIndicator: Int, CaseIterable, Sendable {
	case accentColor = 0
	case gray = 1
	/// No dot, though its space stays so titles don’t shift.
	case none = 2

	/// Light black at 50%, dark white at 50%.
	@MainActor static let grayColor = NSColor.dynamicColor(light: NSColor(white: 0, alpha: 0.5), dark: NSColor(white: 1, alpha: 0.5))

	/// Nil for no dot.
	@MainActor var color: NSColor? {
		switch self {
		case .accentColor:
			.controlAccentColor
		case .gray:
			Self.grayColor
		case .none:
			nil
		}
	}
}
