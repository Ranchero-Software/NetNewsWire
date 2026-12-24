//
//  TimelineColors.swift
//  NetNewsWire
//
//  Created by Brent Simmons on 12/17/26.
//

import AppKit

struct TimelineColors {

	/// In dark mode, a hint of blue, to go with the Default theme’s article background.
	@MainActor static let background = NSColor.dynamicColor(light: NSColor(srgbRed: 250 / maximumComponent, green: 250 / maximumComponent, blue: 250 / maximumComponent, alpha: 1), dark: NSColor(srgbRed: 28 / maximumComponent, green: 29 / maximumComponent, blue: 32 / maximumComponent, alpha: 1))
	@MainActor static let separator = NSColor.dynamicColor(light: NSColor(white: 0, alpha: 0.08), dark: .separatorColor)
	@MainActor static let unreadSummary = NSColor.dynamicColor(light: NSColor(white: 0, alpha: 0.4), dark: NSColor(white: 1, alpha: 0.42))

	private static let maximumComponent: CGFloat = 255
}
