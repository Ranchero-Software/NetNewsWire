//
//  MainWindowContentViewController.swift
//  NetNewsWire
//
//  Created by Brent Simmons on 10/11/26.
//  Copyright © 2026 Ranchero Software. All rights reserved.
//

import AppKit

/// The main window’s content: the toolbar, then the split view controller, then the status bar.
/// The split view controller is swapped when the timeline layout changes. The status bar stays.
final class MainWindowContentViewController: NSViewController {

	let toolbarView = MainWindowToolbarView()
	let statusBarView = MainWindowStatusBarView()

	var splitViewController: NSSplitViewController? {
		didSet {
			if splitViewController !== oldValue {
				toolbarView.sidebarToggleTarget = splitViewController
				replaceSplitViewController(oldValue)
			}
		}
	}

	var isStatusBarHidden = false {
		didSet {
			if isStatusBarHidden != oldValue {
				updateStatusBarVisibility()
			}
		}
	}

	private var splitViewBottomToStatusBarConstraint: NSLayoutConstraint?
	private var splitViewBottomToEdgeConstraint: NSLayoutConstraint?

	override func loadView() {
		view = NSView()

		toolbarView.translatesAutoresizingMaskIntoConstraints = false
		view.addSubview(toolbarView)
		NSLayoutConstraint.activate([
			toolbarView.topAnchor.constraint(equalTo: view.topAnchor),
			toolbarView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
			toolbarView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
			toolbarView.heightAnchor.constraint(equalToConstant: MainWindowToolbarView.height)
		])

		statusBarView.translatesAutoresizingMaskIntoConstraints = false
		view.addSubview(statusBarView)
		NSLayoutConstraint.activate([
			statusBarView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
			statusBarView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
			statusBarView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
		])
	}
}

// MARK: - Private

private extension MainWindowContentViewController {

	func replaceSplitViewController(_ oldSplitViewController: NSSplitViewController?) {
		if let oldSplitViewController {
			oldSplitViewController.view.removeFromSuperview()
			oldSplitViewController.removeFromParent()
		}
		splitViewBottomToStatusBarConstraint = nil
		splitViewBottomToEdgeConstraint = nil

		guard let splitViewController else {
			return
		}

		addChild(splitViewController)
		let splitView = splitViewController.view
		splitView.translatesAutoresizingMaskIntoConstraints = false
		view.addSubview(splitView, positioned: .below, relativeTo: statusBarView)

		splitViewBottomToStatusBarConstraint = splitView.bottomAnchor.constraint(equalTo: statusBarView.topAnchor)
		splitViewBottomToEdgeConstraint = splitView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
		NSLayoutConstraint.activate([
			splitView.topAnchor.constraint(equalTo: toolbarView.bottomAnchor),
			splitView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
			splitView.trailingAnchor.constraint(equalTo: view.trailingAnchor)
		])
		updateStatusBarVisibility()
	}

	func updateStatusBarVisibility() {
		statusBarView.isHidden = isStatusBarHidden
		// Deactivate before activating so the two bottom constraints never conflict.
		splitViewBottomToStatusBarConstraint?.isActive = false
		splitViewBottomToEdgeConstraint?.isActive = false
		let activeConstraint = isStatusBarHidden ? splitViewBottomToEdgeConstraint : splitViewBottomToStatusBarConstraint
		activeConstraint?.isActive = true
	}
}
