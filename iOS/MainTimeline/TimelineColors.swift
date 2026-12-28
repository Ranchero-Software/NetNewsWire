//
//  TimelineColors.swift
//  NetNewsWire-iOS
//
//  Created by Brent Simmons on 12/28/26.
//

import UIKit

/// The Mac’s timeline colors, except that the dark mode background on iPhone is true black.
struct TimelineColors {

	@MainActor static let background = UIColor { traitCollection in
		if traitCollection.userInterfaceStyle != .dark {
			return lightBackground
		}
		return traitCollection.userInterfaceIdiom == .phone ? .black : darkBackground
	}

	@MainActor static let separator = UIColor { traitCollection in
		traitCollection.userInterfaceStyle == .dark ? UIColor.separator.resolvedColor(with: traitCollection) : lightSeparator
	}

	private static let maximumComponent: CGFloat = 255
	private static let lightBackground = UIColor(white: 250 / maximumComponent, alpha: 1)
	/// A hint of blue, to go with the Default theme’s article background.
	private static let darkBackground = UIColor(red: 28 / maximumComponent, green: 29 / maximumComponent, blue: 32 / maximumComponent, alpha: 1)
	private static let lightSeparator = UIColor(white: 0, alpha: 0.08)
}
