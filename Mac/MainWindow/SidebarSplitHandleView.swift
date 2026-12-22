//
//  SidebarSplitHandleView.swift
//  NetNewsWire
//
//  Created by Brent Simmons on 10/11/26.
//  Copyright © 2026 Ranchero Software. All rights reserved.
//

import AppKit

@MainActor protocol SidebarSplitHandleViewDelegate: AnyObject {
	func splitHandleView(_ splitHandleView: SidebarSplitHandleView, didDragBy distance: CGFloat)
	func splitHandleViewDidBeginDragging(_ splitHandleView: SidebarSplitHandleView)
}

/// An invisible area in the status bar or toolbar straddling the sidebar’s edge. Dragging it moves the sidebar divider.
final class SidebarSplitHandleView: NSView {

	weak var delegate: SidebarSplitHandleViewDelegate?

	private var dragStartX: CGFloat = 0

	override func resetCursorRects() {
		addCursorRect(bounds, cursor: .columnResize)
	}

	override func mouseDown(with event: NSEvent) {
		dragStartX = event.locationInWindow.x
		delegate?.splitHandleViewDidBeginDragging(self)
	}

	override func mouseDragged(with event: NSEvent) {
		delegate?.splitHandleView(self, didDragBy: event.locationInWindow.x - dragStartX)
	}
}
