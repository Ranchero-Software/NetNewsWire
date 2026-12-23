//
//  TimelineColors.swift
//  NetNewsWire
//
//  Created by Brent Simmons on 12/17/26.
//

import AppKit

struct TimelineColors {

	@MainActor static let background = NSColor.dynamicGray(light: 250, dark: 30)
	@MainActor static let separator = NSColor.dynamicColor(light: NSColor(white: 0, alpha: 0.08), dark: .separatorColor)
	@MainActor static let unreadSummary = NSColor.dynamicColor(light: NSColor(white: 0, alpha: 0.4), dark: NSColor(white: 1, alpha: 0.42))
}
