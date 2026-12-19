//
//  NSView+Hairline.swift
//  NetNewsWire
//
//  Created by Brent Simmons on 12/18/26.
//

import AppKit

extension NSView {

	/// One pixel.
	var hairlineThickness: CGFloat {
		1 / (window?.backingScaleFactor ?? 1)
	}
}
