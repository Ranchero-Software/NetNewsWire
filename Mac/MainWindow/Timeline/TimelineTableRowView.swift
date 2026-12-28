//
//  TimelineTableRowView.swift
//  NetNewsWire
//
//  Created by Brent Simmons on 8/31/15.
//  Copyright © 2015 Ranchero Software, LLC. All rights reserved.
//

import AppKit

final class TimelineTableRowView: CustomSelectionTableRowView {

	/// The last row has no separator below it.
	var isLastRow = false {
		didSet {
			if isLastRow != oldValue {
				needsDisplay = true
			}
		}
	}

	private static let textFieldPaddingLeft: CGFloat = 2.0 // NSTextField draws its text inset from its frame
	private static let separatorInsetRight: CGFloat = 4.0
	private static let separatorHeight: CGFloat = 1.0

	override var isOpaque: Bool {
		return true
	}

	override var isEmphasized: Bool {
		didSet {
			cellView?.isEmphasized = isEmphasized
		}
	}

	override var isSelected: Bool {
		didSet {
			cellView?.isSelected = isSelected
		}
	}

	/// The table may set selection and emphasis before adding the cell view.
	override func didAddSubview(_ subview: NSView) {
		super.didAddSubview(subview)
		if let cellView = subview as? TimelineTableCellView {
			cellView.isEmphasized = isEmphasized
			cellView.isSelected = isSelected
		}
	}

	private var cellView: TimelineTableCellView? {
		for oneSubview in subviews {
			if let foundView = oneSubview as? TimelineTableCellView {
				return foundView
			}
		}
		return nil
	}

	override func drawBackground(in dirtyRect: NSRect) {
		TimelineColors.background.setFill()
		bounds.fill()
	}

	/// Called only when the table’s `gridStyleMask` includes horizontal lines. The left edge lines up with the cell’s text.
	override func drawSeparator(in dirtyRect: NSRect) {
		guard !isLastRow, !isSelected, let cellView, let cellAppearance = cellView.cellAppearance else {
			return
		}
		let separatorInsetLeft = cellAppearance.textBoxOriginX + Self.textFieldPaddingLeft
		let separatorRect = NSRect(x: cellView.frame.minX + separatorInsetLeft, y: bounds.maxY - Self.separatorHeight, width: cellView.frame.width - separatorInsetLeft - Self.separatorInsetRight, height: Self.separatorHeight)
		let gridColor = (superview as? NSTableView)?.gridColor ?? .gridColor
		gridColor.setFill()
		separatorRect.fill(using: .sourceOver)
	}
}
