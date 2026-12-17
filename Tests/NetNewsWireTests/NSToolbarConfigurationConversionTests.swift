//
//  NSToolbarConfigurationConversionTests.swift
//  NetNewsWireTests
//
//  Created by Brent Simmons on 12/17/26.
//

import AppKit
import Testing

@testable import NetNewsWire

@MainActor struct NSToolbarConfigurationConversionTests {

	/// AppKit saves the configuration without an item list until the toolbar is customized.
	@Test func uncustomizedConfiguration() {
		let configuration: [String: Any] = [
			"TB Display Mode": 2,
			"TB Icon Size Mode": 1,
			"TB Is Shown": true,
			"TB Size Mode": 1
		]

		let settings = NSToolbarConfigurationConversion.settings(from: configuration)

		#expect(settings.visibleItems == MainWindowToolbarItem.defaultVisibleItems)
		#expect(settings.displayMode == .iconOnly)
	}

	@Test func customizedConfiguration() {
		let configuration: [String: Any] = [
			"TB Display Mode": 1,
			"TB Icon Size Mode": 1,
			"TB Is Shown": true,
			"TB Size Mode": 1,
			"TB Item Identifiers": [
				"NSToolbarToggleSidebarItemIdentifier",
				"refresh",
				"newSidebarItemMenu",
				"timelineTrackingSeparator",
				"markAllAsRead",
				"cleanUp",
				"NSToolbarFlexibleSpaceItem",
				"search",
				"markRead",
				"markStar",
				"newFeed",
				"share",
				"articleThemeMenu"
			]
		]

		let settings = NSToolbarConfigurationConversion.settings(from: configuration)

		let expectedItems: Set<MainWindowToolbarItem> = [.toggleSidebar, .refresh, .add, .markAllAsRead, .cleanUp, .markRead, .star, .share, .articleThemeMenu]
		#expect(settings.visibleItems == expectedItems)
		#expect(settings.displayMode == .iconAndText)
	}
}
