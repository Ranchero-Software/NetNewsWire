//
//  NSColor+MutedAccent.swift
//  NetNewsWire
//
//  Created by Brent Simmons on 12/18/26.
//

import AppKit

extension NSColor {

	private static let selectionSaturationScale: CGFloat = 0.62
	// Dark enough for white text, whatever the accent color.
	private static let lightSelectionLuminance = 0.183
	private static let darkSelectionLuminance = 0.124
	// Lighter than the selection, so small marks stand out on dark backgrounds.
	private static let darkMarkSaturationScale: CGFloat = 0.67
	private static let darkMarkLuminance = 0.225
	private static let brightnessSearchIterationCount = 30
	// About as dark as the muted accent selection over a white or near-black background.
	private static let lightGraySelectionAlpha: CGFloat = 0.53
	private static let darkGraySelectionAlpha: CGFloat = 0.3

	/// A muted version of the system accent color, for selections. Made each time, since the accent color can change.
	static var mutedAccentSelection: NSColor {
		let accentColor = lightAccentColor
		let lightColor = accentColor.muted(saturationScale: selectionSaturationScale, luminance: lightSelectionLuminance)
		let darkColor = accentColor.muted(saturationScale: selectionSaturationScale, luminance: darkSelectionLuminance)
		return dynamicColor(light: lightColor, dark: darkColor)
	}

	/// Translucent black in light mode and white in dark mode, so it picks up the background.
	@MainActor static let graySelection = dynamicColor(light: NSColor(white: 0, alpha: lightGraySelectionAlpha), dark: NSColor(white: 1, alpha: darkGraySelectionAlpha))

	/// For small marks, such as icons and unread indicators: the selection’s color, but lighter on dark backgrounds.
	static var mutedAccentMark: NSColor {
		let accentColor = lightAccentColor
		let lightColor = accentColor.muted(saturationScale: selectionSaturationScale, luminance: lightSelectionLuminance)
		let darkColor = accentColor.muted(saturationScale: darkMarkSaturationScale, luminance: darkMarkLuminance)
		return dynamicColor(light: lightColor, dark: darkColor)
	}

	/// This color’s hue, its saturation scaled by `saturationScale`, and the brightness that gives it `luminance`,
	/// which is WCAG relative luminance: 0 for black to 1 for white.
	func muted(saturationScale: CGFloat, luminance: Double) -> NSColor {
		guard let color = usingColorSpace(.sRGB) else {
			return self
		}
		let hue = color.hueComponent
		let saturation = min(color.saturationComponent * saturationScale, 1)

		func colorWithBrightness(_ brightness: CGFloat) -> NSColor {
			NSColor(colorSpace: .sRGB, hue: hue, saturation: saturation, brightness: brightness, alpha: 1)
		}

		// Luminance rises with brightness, so a binary search finds it.
		var lowerBrightness: CGFloat = 0
		var upperBrightness: CGFloat = 1
		for _ in 0..<Self.brightnessSearchIterationCount {
			let brightness = (lowerBrightness + upperBrightness) / 2
			if Self.relativeLuminance(colorWithBrightness(brightness)) < luminance {
				lowerBrightness = brightness
			} else {
				upperBrightness = brightness
			}
		}
		return colorWithBrightness((lowerBrightness + upperBrightness) / 2)
	}
}

private extension NSColor {

	/// The system accent color’s light variant, which the muted colors start from in both modes.
	static var lightAccentColor: NSColor {
		var accentColor = NSColor.controlAccentColor
		NSAppearance(named: .aqua)?.performAsCurrentDrawingAppearance {
			accentColor = NSColor.controlAccentColor.usingColorSpace(.sRGB) ?? accentColor
		}
		return accentColor
	}

	/// The WCAG relative luminance of an sRGB color. The numbers are from the WCAG definition.
	static func relativeLuminance(_ color: NSColor) -> Double {
		func linear(_ component: CGFloat) -> Double {
			component <= 0.04045 ? component / 12.92 : pow((component + 0.055) / 1.055, 2.4)
		}
		return (0.2126 * linear(color.redComponent)) + (0.7152 * linear(color.greenComponent)) + (0.0722 * linear(color.blueComponent))
	}
}
