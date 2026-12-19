//
//  MutedAccentColorTests.swift
//  NetNewsWireTests
//
//  Created by Brent Simmons on 12/18/26.
//

import AppKit
import Testing
@testable import NetNewsWire

@MainActor struct MutedAccentColorTests {

	@Test("NetNewsWire’s blue gives #4978B7 for the light mode selection")
	func mutedAppBlue() {
		let appBlue = NSColor(srgbRed: 8 / 255, green: 106 / 255, blue: 238 / 255, alpha: 1)
		let mutedColor = appBlue.muted(saturationScale: 0.62, luminance: 0.183)

		// Within one step of 255 per component.
		let tolerance = 1.0
		#expect(abs((mutedColor.redComponent * 255) - 0x49) <= tolerance)
		#expect(abs((mutedColor.greenComponent * 255) - 0x78) <= tolerance)
		#expect(abs((mutedColor.blueComponent * 255) - 0xB7) <= tolerance)
	}
}
