//
//  MainWindow.swift
//  NetNewsWire
//
//  Created by Brent Simmons on 12/17/26.
//

import AppKit

/// The main window. Its key view loop starts with the toolbar, which is a plain view rather than an `NSToolbar`,
/// and Control-F5 moves focus to the toolbar.
final class MainWindow: NSWindow {

	// kVK_F5
	private static let f5KeyCode: UInt16 = 0x60
	private static let shortcutModifiers: NSEvent.ModifierFlags = [.control, .option, .command, .shift]

	private var toolbarView: MainWindowToolbarView? {
		(contentViewController as? MainWindowContentViewController)?.toolbarView
	}

	/// AppKit orders the loop by position, which can’t be relied on for the toolbar’s row, so the toolbar’s key views
	/// go first, in the toolbar’s order, followed by the rest of the loop in AppKit’s order.
	override func recalculateKeyViewLoop() {
		super.recalculateKeyViewLoop()
		guard let toolbarView else {
			return
		}

		let toolbarKeyViews = toolbarView.keyViewsInOrder
		let allToolbarKeyViews = Set(toolbarView.allKeyViews.map { ObjectIdentifier($0) })

		var otherKeyViews = [NSView]()
		var visitedViews = Set<ObjectIdentifier>()
		var nextView = toolbarView.searchField.nextKeyView
		while let view = nextView, visitedViews.insert(ObjectIdentifier(view)).inserted {
			if !allToolbarKeyViews.contains(ObjectIdentifier(view)) {
				otherKeyViews.append(view)
			}
			nextView = view.nextKeyView
		}

		for view in toolbarView.allKeyViews {
			view.nextKeyView = nil
		}
		let keyViews = toolbarKeyViews + otherKeyViews
		guard !keyViews.isEmpty else {
			return
		}
		for (index, view) in keyViews.enumerated() {
			view.nextKeyView = keyViews[(index + 1) % keyViews.count]
		}
	}

	/// Control-F5 (Move focus to the window toolbar) focuses the first toolbar button that can take focus,
	/// or the search field when Keyboard Navigation is off.
	override func performKeyEquivalent(with event: NSEvent) -> Bool {
		if event.keyCode == Self.f5KeyCode, event.modifierFlags.intersection(Self.shortcutModifiers) == .control, let toolbarView {
			if let view = toolbarView.keyViewsInOrder.first(where: { $0.canBecomeKeyView }) {
				makeFirstResponder(view)
				return true
			}
		}
		return super.performKeyEquivalent(with: event)
	}
}
