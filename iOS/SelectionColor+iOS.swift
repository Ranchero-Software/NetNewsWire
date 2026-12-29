//
//  SelectionColor+iOS.swift
//  NetNewsWire-iOS
//
//  Created by Brent Simmons on 12/28/26.
//

import UIKit
import RSCore

extension SelectionColor {

	private static let maximumComponent: CGFloat = 255
	private static let lightMutedAccent = UIColor(red: 73 / maximumComponent, green: 120 / maximumComponent, blue: 183 / maximumComponent, alpha: 1)
	private static let darkMutedAccent = UIColor(red: 61 / maximumComponent, green: 100 / maximumComponent, blue: 152 / maximumComponent, alpha: 1)
	private static let darkMutedAccentMark = UIColor(red: 74 / maximumComponent, green: 132 / maximumComponent, blue: 210 / maximumComponent, alpha: 1)
	private static let lightGray = UIColor(white: 0, alpha: 0.53)
	private static let darkGray = UIColor(white: 1, alpha: 0.3)

	private static let mutedAccentBackground = UIColor { traitCollection in
		traitCollection.userInterfaceStyle == .dark ? darkMutedAccent : lightMutedAccent
	}

	/// For small marks, such as icons and unread indicators: the muted accent color, but lighter on dark backgrounds.
	static let mutedAccentMark = UIColor { traitCollection in
		traitCollection.userInterfaceStyle == .dark ? darkMutedAccentMark : lightMutedAccent
	}

	/// Translucent, so it picks up the background.
	private static let grayBackground = UIColor { traitCollection in
		traitCollection.userInterfaceStyle == .dark ? darkGray : lightGray
	}

	/// The background of a focused selection, which gets white text. Nil for the standard system selection.
	@MainActor func backgroundColor(isExpanded: Bool) -> UIColor? {
		switch self {
		case .accentColor:
			Assets.Colors.primaryAccent
		case .mutedAccentColor:
			Self.mutedAccentBackground
		case .gray:
			isExpanded ? Self.grayBackground : nil
		case .automatic:
			isExpanded ? Assets.Colors.primaryAccent : nil
		}
	}
}

extension SelectionColor: CustomStringConvertible {

	var description: String {
		switch self {
		case .automatic:
			NSLocalizedString("Automatic", comment: "Automatic")
		case .accentColor:
			NSLocalizedString("Accent Color", comment: "Accent Color")
		case .mutedAccentColor:
			NSLocalizedString("Muted Accent Color", comment: "Muted Accent Color")
		case .gray:
			NSLocalizedString("Gray", comment: "Gray")
		}
	}
}

extension UICollectionViewCell {

	/// Nil when the cell isn’t selected, when its list isn’t focused, and for the standard system selection.
	func focusedSelectionColor(_ state: UICellConfigurationState) -> UIColor? {
		guard state.isSelected else {
			return nil
		}
		let isExpanded = isInExpandedSplitView
		// When collapsed, only one list shows, so there’s no unfocused style.
		if isExpanded && enclosingViewController?.isFirstResponder != true {
			return nil
		}
		return AppDefaults.selectionColor.backgroundColor(isExpanded: isExpanded)
	}
}
