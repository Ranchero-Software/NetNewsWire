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

	private var toolbarHeightConstraint: NSLayoutConstraint?
	private var splitViewTopToToolbarConstraint: NSLayoutConstraint?
	private var splitViewTopToEdgeConstraint: NSLayoutConstraint?
	private var splitViewBottomToStatusBarConstraint: NSLayoutConstraint?
	private var splitViewBottomToEdgeConstraint: NSLayoutConstraint?

	/// The split view extends under a translucent toolbar, so content scrolls under it, and under both bars
	/// next to a full-height sidebar, so the sidebar itself shows through.
	static var extendsSplitViewUnderToolbar: Bool {
		AppDefaults.toolbarBackground == .translucent || AppDefaults.fullHeightSidebar
	}

	override func loadView() {
		view = NSView()

		toolbarView.translatesAutoresizingMaskIntoConstraints = false
		view.addSubview(toolbarView)
		let toolbarHeightConstraint = toolbarView.heightAnchor.constraint(equalToConstant: MainWindowToolbarView.height)
		self.toolbarHeightConstraint = toolbarHeightConstraint
		NSLayoutConstraint.activate([
			toolbarView.topAnchor.constraint(equalTo: view.topAnchor),
			toolbarView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
			toolbarView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
			toolbarHeightConstraint
		])

		statusBarView.translatesAutoresizingMaskIntoConstraints = false
		view.addSubview(statusBarView)
		NSLayoutConstraint.activate([
			statusBarView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
			statusBarView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
			statusBarView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
		])

		NotificationCenter.default.addObserver(self, selector: #selector(handleToolbarBackgroundDidChange(_:)), name: .toolbarBackgroundDidChange, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(handleFullHeightSidebarDidChange(_:)), name: .fullHeightSidebarDidChange, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(handleToolbarDisplayModeDidChange(_:)), name: .toolbarDisplayModeDidChange, object: nil)
	}

	override func viewDidLayout() {
		super.viewDidLayout()
		updateSplitViewSafeArea()
	}

	// MARK: - Notifications

	@objc func handleToolbarBackgroundDidChange(_ notification: Notification) {
		updateSplitViewExtent()
	}

	@objc func handleFullHeightSidebarDidChange(_ notification: Notification) {
		updateSplitViewExtent()
	}

	@objc func handleToolbarDisplayModeDidChange(_ notification: Notification) {
		// Icon and Text makes the toolbar taller. The split view’s safe area follows in the next layout.
		toolbarHeightConstraint?.constant = MainWindowToolbarView.height
	}
}

// MARK: - Private

private extension MainWindowContentViewController {

	func replaceSplitViewController(_ oldSplitViewController: NSSplitViewController?) {
		if let oldSplitViewController {
			oldSplitViewController.view.removeFromSuperview()
			oldSplitViewController.removeFromParent()
		}
		splitViewTopToToolbarConstraint = nil
		splitViewTopToEdgeConstraint = nil
		splitViewBottomToStatusBarConstraint = nil
		splitViewBottomToEdgeConstraint = nil

		guard let splitViewController else {
			return
		}

		addChild(splitViewController)
		let splitView = splitViewController.view
		splitView.translatesAutoresizingMaskIntoConstraints = false
		// Below the toolbar and status bar, which draw over it when it extends under them.
		view.addSubview(splitView, positioned: .below, relativeTo: toolbarView)

		splitViewTopToToolbarConstraint = splitView.topAnchor.constraint(equalTo: toolbarView.bottomAnchor)
		splitViewTopToEdgeConstraint = splitView.topAnchor.constraint(equalTo: view.topAnchor)
		splitViewBottomToStatusBarConstraint = splitView.bottomAnchor.constraint(equalTo: statusBarView.topAnchor)
		splitViewBottomToEdgeConstraint = splitView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
		NSLayoutConstraint.activate([
			splitView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
			splitView.trailingAnchor.constraint(equalTo: view.trailingAnchor)
		])
		updateStatusBarVisibility()
	}

	func updateStatusBarVisibility() {
		statusBarView.isHidden = isStatusBarHidden
		updateSplitViewExtent()
	}

	var extendsSplitViewUnderStatusBar: Bool {
		!isStatusBarHidden && AppDefaults.fullHeightSidebar
	}

	func updateSplitViewExtent() {
		// Deactivate before activating so the paired constraints never conflict.
		splitViewTopToToolbarConstraint?.isActive = false
		splitViewTopToEdgeConstraint?.isActive = false
		splitViewBottomToStatusBarConstraint?.isActive = false
		splitViewBottomToEdgeConstraint?.isActive = false

		let topConstraint = Self.extendsSplitViewUnderToolbar ? splitViewTopToEdgeConstraint : splitViewTopToToolbarConstraint
		topConstraint?.isActive = true
		let bottomConstraint = isStatusBarHidden || extendsSplitViewUnderStatusBar ? splitViewBottomToEdgeConstraint : splitViewBottomToStatusBarConstraint
		bottomConstraint?.isActive = true

		view.needsLayout = true
	}

	/// Insets the split view’s safe area by the bars it extends under, so the panes’ content stays clear of them.
	/// The safe area may already include the window’s title bar, so only the rest is added.
	func updateSplitViewSafeArea() {
		guard let splitView = splitViewController?.view else {
			return
		}
		let additionalInsets = splitView.additionalSafeAreaInsets
		let systemTopInset = splitView.safeAreaInsets.top - additionalInsets.top
		let systemBottomInset = splitView.safeAreaInsets.bottom - additionalInsets.bottom
		let topInset = Self.extendsSplitViewUnderToolbar ? max(0, toolbarView.frame.height - systemTopInset) : 0
		let bottomInset = extendsSplitViewUnderStatusBar ? max(0, statusBarView.frame.height - systemBottomInset) : 0
		let updatedInsets = NSEdgeInsets(top: topInset, left: 0, bottom: bottomInset, right: 0)
		if additionalInsets != updatedInsets {
			splitView.additionalSafeAreaInsets = updatedInsets
		}
	}
}
