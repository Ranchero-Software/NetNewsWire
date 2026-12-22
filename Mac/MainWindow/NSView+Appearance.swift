//
//  NSView+Appearance.swift
//  NetNewsWire
//
//  Created by Brent Simmons on 12/18/26.
//

import AppKit

extension NSView {

	/// For layout, where setting the same appearance again would redraw the view for nothing.
	func setAppearanceIfNotEqual(_ updatedAppearance: NSAppearance?) {
		if appearance?.name != updatedAppearance?.name {
			appearance = updatedAppearance
		}
	}
}
