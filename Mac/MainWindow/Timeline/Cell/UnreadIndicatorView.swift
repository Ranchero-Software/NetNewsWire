//
//  UnreadIndicatorView.swift
//  NetNewsWire
//
//  Created by Brent Simmons on 2/16/16.
//  Copyright © 2016 Ranchero Software, LLC. All rights reserved.
//

import AppKit

final class UnreadIndicatorView: NSView {

	static let unreadCircleDimension: CGFloat = 8.0

	var isEmphasized = false {
		didSet {
			if isEmphasized != oldValue {
				needsDisplay = true
			}
		}
	}

	var isSelected = false {
		didSet {
			if isSelected != oldValue {
				needsDisplay = true
			}
		}
	}

	static let bezierPath: NSBezierPath = {
		let r = NSRect(x: 0.0, y: 0.0, width: unreadCircleDimension, height: unreadCircleDimension)
		return NSBezierPath(ovalIn: r)
	}()

	override init(frame frameRect: NSRect) {
		super.init(frame: frameRect)
		NotificationCenter.default.addObserver(self, selector: #selector(handleTimelineUnreadIndicatorDidChange(_:)), name: .timelineUnreadIndicatorDidChange, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(handleSelectionColorDidChange(_:)), name: .selectionColorDidChange, object: nil)
	}

	required init?(coder: NSCoder) {
		super.init(coder: coder)
		NotificationCenter.default.addObserver(self, selector: #selector(handleTimelineUnreadIndicatorDidChange(_:)), name: .timelineUnreadIndicatorDidChange, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(handleSelectionColorDidChange(_:)), name: .selectionColorDidChange, object: nil)
	}

	override func draw(_ dirtyRect: NSRect) {
		guard let color = AppDefaults.timelineUnreadIndicator.color else {
			return
		}
		if isSelected && isEmphasized {
			NSColor.white.setFill()
		} else {
			color.setFill()
		}
		UnreadIndicatorView.bezierPath.fill()
	}

	@objc func handleTimelineUnreadIndicatorDidChange(_ notification: Notification) {
		needsDisplay = true
	}

	@objc func handleSelectionColorDidChange(_ notification: Notification) {
		needsDisplay = true
	}
}
