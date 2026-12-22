//
//  CustomizeToolbarWindowController.swift
//  NetNewsWire
//
//  Created by Brent Simmons on 12/17/26.
//

import AppKit
import SwiftUI

/// Which buttons the main window toolbar shows, their colors, and how the toolbar looks. Changes apply as they’re made.
final class CustomizeToolbarWindowController: NSWindowController {

	private static let initialContentWidth: CGFloat = 640
	// Replaced by the form’s full height once it’s laid out.
	private static let provisionalContentHeight: CGFloat = 900

	init() {
		let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: Self.initialContentWidth, height: Self.provisionalContentHeight), styleMask: [.titled, .closable, .resizable], backing: .buffered, defer: true)
		window.title = NSLocalizedString("Customize Toolbar", comment: "Customize Toolbar")
		window.isReleasedWhenClosed = false

		let hostingController = NSHostingController(rootView: CustomizeToolbarView { [weak window] contentHeight in
			guard let window else {
				return
			}
			Self.fit(window, toContentHeight: contentHeight)
		})
		// The window takes its minimum and maximum sizes from the form: no narrower than it gets without wrapping, no taller than its content.
		hostingController.sizingOptions = [.minSize, .maxSize]
		window.contentViewController = hostingController
		window.setContentSize(NSSize(width: Self.initialContentWidth, height: Self.provisionalContentHeight))
		super.init(window: window)
	}

	required init?(coder: NSCoder) {
		return nil
	}
}

// MARK: - Private

private extension CustomizeToolbarWindowController {

	/// Starts the window as tall as the form, or as tall as the screen allows.
	static func fit(_ window: NSWindow, toContentHeight contentHeight: CGFloat) {
		let contentWidth = window.contentRect(forFrameRect: window.frame).width
		window.setContentSize(NSSize(width: contentWidth, height: ceil(contentHeight)))
		if let screen = window.screen ?? NSScreen.main {
			window.setFrame(window.constrainFrameRect(window.frame, to: screen), display: true)
		}
		window.center()
	}
}
