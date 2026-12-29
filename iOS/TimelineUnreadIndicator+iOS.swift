//
//  TimelineUnreadIndicator+iOS.swift
//  NetNewsWire-iOS
//
//  Created by Brent Simmons on 12/28/26.
//

import UIKit

extension TimelineUnreadIndicator {

	static let grayColor = UIColor { traitCollection in
		traitCollection.userInterfaceStyle == .dark ? UIColor(white: 1, alpha: 0.5) : UIColor(white: 0, alpha: 0.5)
	}

	/// Nil for no dot.
	@MainActor var color: UIColor? {
		switch self {
		case .accentColor:
			AppDefaults.selectionColor == .mutedAccentColor ? SelectionColor.mutedAccentMark : Assets.Colors.secondaryAccent
		case .gray:
			Self.grayColor
		case .none:
			nil
		}
	}
}

extension TimelineUnreadIndicator: CustomStringConvertible {

	var description: String {
		switch self {
		case .accentColor:
			NSLocalizedString("Accent Color", comment: "Accent Color")
		case .gray:
			NSLocalizedString("Gray", comment: "Gray")
		case .none:
			NSLocalizedString("None", comment: "None")
		}
	}
}
