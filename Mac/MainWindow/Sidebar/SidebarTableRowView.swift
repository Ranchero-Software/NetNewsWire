//
//  SidebarTableRowView.swift
//  NetNewsWire
//
//  Created by Brent Simmons on 12/18/26.
//

import AppKit

/// A source list row doesn’t call `drawSelection(in:)`: its system selection is a visual effect view,
/// hidden while the selection is muted.
final class SidebarTableRowView: MutedSelectionTableRowView {

	override func didAddSubview(_ subview: NSView) {
		super.didAddSubview(subview)
		updateSystemSelectionVisibility()
	}

	override func layout() {
		super.layout()
		updateSystemSelectionVisibility()
	}

	override func updateSelection() {
		super.updateSelection()
		updateSystemSelectionVisibility()
	}
}

private extension SidebarTableRowView {

	func updateSystemSelectionVisibility() {
		let isSystemSelectionHidden = usesMutedSelection
		for case let effectView as NSVisualEffectView in subviews where effectView.isHidden != isSystemSelectionHidden {
			effectView.isHidden = isSystemSelectionHidden
		}
	}
}
