//
//  DetailContainerView.swift
//  NetNewsWire
//
//  Created by Brent Simmons on 2/12/19.
//  Copyright © 2019 Ranchero Software. All rights reserved.
//

import AppKit

final class DetailContainerView: NSView {

	@IBOutlet var linkOverlayView: DetailLinkOverlayView!

	var contentViewConstraints: [NSLayoutConstraint]?
	private var contentViewTopToSafeAreaConstraint: NSLayoutConstraint?
	private var contentViewTopToEdgeConstraint: NSLayoutConstraint?

	/// Under a translucent toolbar, the web view starts at the top and scrolls under it. It insets its content for the toolbar itself,
	/// which takes macOS 26. Earlier, it stays below the toolbar.
	var contentScrollsUnderToolbar: Bool {
		guard #available(macOS 26, *) else {
			return false
		}
		return AppDefaults.toolbarBackground == .translucent
	}

	func updateContentViewTop() {
		// Deactivate before activating so the two never conflict.
		(contentScrollsUnderToolbar ? contentViewTopToSafeAreaConstraint : contentViewTopToEdgeConstraint)?.isActive = false
		(contentScrollsUnderToolbar ? contentViewTopToEdgeConstraint : contentViewTopToSafeAreaConstraint)?.isActive = true
	}

	var contentView: NSView? {
		didSet {
			if contentView == oldValue {
				return
			}

			if let currentConstraints = contentViewConstraints {
				NSLayoutConstraint.deactivate(currentConstraints)
			}
			contentViewConstraints = nil
			contentViewTopToSafeAreaConstraint?.isActive = false
			contentViewTopToEdgeConstraint?.isActive = false
			contentViewTopToSafeAreaConstraint = nil
			contentViewTopToEdgeConstraint = nil
			oldValue?.removeFromSuperviewWithoutNeedingDisplay()

			if let contentView = contentView {
				contentView.translatesAutoresizingMaskIntoConstraints = false
				addSubview(contentView, positioned: .below, relativeTo: linkOverlayView)
				// The safe area keeps the article view from extending under the sidebar in column layout on macOS 26,
				// and under the toolbar and status bar when the split view extends under them.
				contentViewTopToSafeAreaConstraint = contentView.topAnchor.constraint(equalTo: safeAreaLayoutGuide.topAnchor)
				contentViewTopToEdgeConstraint = contentView.topAnchor.constraint(equalTo: topAnchor)
				updateContentViewTop()
				let constraints = [
					contentView.bottomAnchor.constraint(equalTo: safeAreaLayoutGuide.bottomAnchor),
					contentView.leadingAnchor.constraint(equalTo: safeAreaLayoutGuide.leadingAnchor),
					contentView.trailingAnchor.constraint(equalTo: safeAreaLayoutGuide.trailingAnchor)
				]
				NSLayoutConstraint.activate(constraints)
				contentViewConstraints = constraints
			}
		}
	}

	override func draw(_ dirtyRect: NSRect) {
		NSColor.controlBackgroundColor.set()
		let r = dirtyRect.intersection(bounds)
		r.fill()
	}
}
