//
//  TimelineUnreadIndicator.swift
//  NetNewsWire
//
//  Created by Brent Simmons on 12/28/26.
//

import Foundation

extension Notification.Name {
	static let timelineUnreadIndicatorDidChange = Notification.Name("TimelineUnreadIndicatorDidChangeNotification")
}

/// The color of the dot on unread articles in the timeline.
enum TimelineUnreadIndicator: Int, CaseIterable, Sendable {
	/// Muted when the selection color setting is.
	case accentColor = 0
	case gray = 1
	/// No dot, though its space stays so titles don’t shift.
	case none = 2
}
