//
//  NSColor+Appearance.swift
//  NetNewsWire
//
//  Created by Brent Simmons on 12/17/26.
//

import AppKit

extension NSColor {

	private static let maximumComponent: CGFloat = 255

	/// Components are sRGB, from 0 to 255.
	static func dynamicGray(light: CGFloat, dark: CGFloat) -> NSColor {
		let lightColor = NSColor(srgbRed: light / maximumComponent, green: light / maximumComponent, blue: light / maximumComponent, alpha: 1)
		let darkColor = NSColor(srgbRed: dark / maximumComponent, green: dark / maximumComponent, blue: dark / maximumComponent, alpha: 1)
		return dynamicColor(light: lightColor, dark: darkColor)
	}

	static func dynamicBlack(lightAlpha: CGFloat, darkAlpha: CGFloat) -> NSColor {
		dynamicColor(light: NSColor(white: 0, alpha: lightAlpha), dark: NSColor(white: 0, alpha: darkAlpha))
	}

	static func dynamicColor(light: NSColor, dark: NSColor) -> NSColor {
		NSColor(name: nil) { appearance in
			appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? dark : light
		}
	}
}
