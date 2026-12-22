//
//  MainWindowToolbarSearchField.swift
//  NetNewsWire
//
//  Created by Brent Simmons on 12/21/26.
//

import AppKit

/// The toolbar’s search field. Unbezeled, as on glass, `NSSearchField` edits across its whole width,
/// so typed text and the placeholder overlap the search button. Its cell keeps editing between the search and cancel buttons.
final class MainWindowToolbarSearchField: NSSearchField {

	override static var cellClass: AnyClass? {
		get {
			MainWindowToolbarSearchFieldCell.self
		}
		set {
			super.cellClass = newValue
		}
	}
}

final class MainWindowToolbarSearchFieldCell: NSSearchFieldCell {

	override func edit(withFrame rect: NSRect, in controlView: NSView, editor textObj: NSText, delegate: Any?, event: NSEvent?) {
		super.edit(withFrame: editingRect(forBounds: rect), in: controlView, editor: textObj, delegate: delegate, event: event)
	}

	override func select(withFrame rect: NSRect, in controlView: NSView, editor textObj: NSText, delegate: Any?, start selStart: Int, length selLength: Int) {
		super.select(withFrame: editingRect(forBounds: rect), in: controlView, editor: textObj, delegate: delegate, start: selStart, length: selLength)
	}

	private func editingRect(forBounds rect: NSRect) -> NSRect {
		isBezeled ? rect : searchTextRect(forBounds: rect)
	}
}
