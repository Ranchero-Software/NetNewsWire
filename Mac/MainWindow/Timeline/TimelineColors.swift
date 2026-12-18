//
//  TimelineColors.swift
//  NetNewsWire
//
//  Created by Brent Simmons on 12/17/26.
//

import AppKit

struct TimelineColors {

	/// Light #FAFAFA, dark #1E1E1E.
	@MainActor static let background = NSColor.dynamicGray(light: 250, dark: 30)

	/// Black at 8% in light mode, 40% in dark mode.
	@MainActor static let separator = NSColor.dynamicBlack(lightAlpha: 0.08, darkAlpha: 0.4)

	/// Light #00000066, dark #FFFFFF6B.
	@MainActor static let unreadSummary = NSColor.dynamicColor(light: NSColor(white: 0, alpha: 0x66 / maximumComponent), dark: NSColor(white: 1, alpha: 0x6B / maximumComponent))

	private static let maximumComponent: CGFloat = 255
}
