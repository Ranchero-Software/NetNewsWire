//
//  SelectionColor.swift
//  NetNewsWire
//
//  Created by Brent Simmons on 12/28/26.
//

import Foundation

extension Notification.Name {
	static let selectionColorDidChange = Notification.Name("SelectionColorDidChangeNotification")
}

/// The color of a focused selection in the sidebar and timeline.
enum SelectionColor: Int, CaseIterable, Sendable {
	case accentColor = 0
	case mutedAccentColor = 1
	case gray = 2
	#if os(iOS)
	/// Gray in compact width, accent color otherwise.
	case automatic = 3
	#endif

	#if os(iOS)
	static let defaultColor = SelectionColor.automatic
	#else
	static let defaultColor = SelectionColor.accentColor
	#endif
}
