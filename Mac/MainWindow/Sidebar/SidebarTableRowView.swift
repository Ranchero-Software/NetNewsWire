//
//  SidebarTableRowView.swift
//  NetNewsWire
//
//  Created by Brent Simmons on 12/18/26.
//

import AppKit

/// A source list row doesn’t call `drawSelection(in:)`: its system selection is a visual effect view,
/// hidden while the selection is custom.
final class SidebarTableRowView: CustomSelectionTableRowView {

	override func didAddSubview(_ subview: NSView) {
		super.didAddSubview(subview)
		updateSystemSelectionVisibility()
		updateCellSelection()
	}

	override func layout() {
		super.layout()
		updateSystemSelectionVisibility()
	}

	override func updateSelection() {
		super.updateSelection()
		updateSystemSelectionVisibility()
		updateCellSelection()
	}
}

private extension SidebarTableRowView {

	func updateSystemSelectionVisibility() {
		let isSystemSelectionHidden = usesCustomSelection
		for case let effectView as NSVisualEffectView in subviews where effectView.isHidden != isSystemSelectionHidden {
			effectView.isHidden = isSystemSelectionHidden
		}
	}

	/// Selected cells show their titles in bold.
	func updateCellSelection() {
		for case let cell as SidebarCell in subviews {
			cell.isSelected = isSelected
		}
	}
}
