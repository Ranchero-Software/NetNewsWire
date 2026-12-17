//
//  NSColor+Appearance.swift
//  NetNewsWire
//
//  Created by Brent Simmons on 12/17/26.
//

import AppKit

extension NSColor {

	private static let maximumComponent: CGFloat = 255

	/// An opaque gray in light mode and another in dark mode, each from an sRGB component from 0 to 255.
	static func dynamicGray(light: CGFloat, dark: CGFloat) -> NSColor {
		let lightColor = NSColor(srgbRed: light / maximumComponent, green: light / maximumComponent, blue: light / maximumComponent, alpha: 1)
		let darkColor = NSColor(srgbRed: dark / maximumComponent, green: dark / maximumComponent, blue: dark / maximumComponent, alpha: 1)
		return dynamicColor(light: lightColor, dark: darkColor)
	}

	/// Black at one opacity in light mode and another in dark mode, each from 0 to 1.
	static func dynamicBlack(lightAlpha: CGFloat, darkAlpha: CGFloat) -> NSColor {
		dynamicColor(light: NSColor(white: 0, alpha: lightAlpha), dark: NSColor(white: 0, alpha: darkAlpha))
	}

	/// `light` in light mode and `dark` in dark mode.
	static func dynamicColor(light: NSColor, dark: NSColor) -> NSColor {
		NSColor(name: nil) { appearance in
			appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? dark : light
		}
	}
}
