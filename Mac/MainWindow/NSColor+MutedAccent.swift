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
	private static let brightnessSearchIterationCount = 30

	/// A muted version of the system accent color, for selected rows. Made each time, since the accent color can change.
	static var mutedAccentSelection: NSColor {
		var accentColor = NSColor.controlAccentColor
		// Both modes start from the accent’s light variant.
		NSAppearance(named: .aqua)?.performAsCurrentDrawingAppearance {
			accentColor = NSColor.controlAccentColor.usingColorSpace(.sRGB) ?? accentColor
		}
		let lightColor = accentColor.muted(saturationScale: selectionSaturationScale, luminance: lightSelectionLuminance)
		let darkColor = accentColor.muted(saturationScale: selectionSaturationScale, luminance: darkSelectionLuminance)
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

	/// The WCAG relative luminance of an sRGB color. The numbers are from the WCAG definition.
	static func relativeLuminance(_ color: NSColor) -> Double {
		func linear(_ component: CGFloat) -> Double {
			component <= 0.04045 ? component / 12.92 : pow((component + 0.055) / 1.055, 2.4)
		}
		return (0.2126 * linear(color.redComponent)) + (0.7152 * linear(color.greenComponent)) + (0.0722 * linear(color.blueComponent))
	}
}
