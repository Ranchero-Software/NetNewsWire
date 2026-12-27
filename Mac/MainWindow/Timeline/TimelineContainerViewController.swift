//
//  TimelineContainerViewController.swift
//  NetNewsWire
//
//  Created by Brent Simmons on 2/14/19.
//  Copyright © 2019 Ranchero Software. All rights reserved.
//

import AppKit
import Account
import Articles

@MainActor protocol TimelineContainerViewControllerDelegate: AnyObject {
	func timelineSelectionDidChange(_: TimelineContainerViewController, articles: [Article]?, mode: TimelineSourceMode)
	func timelineRequestedFeedSelection(_: TimelineContainerViewController, feed: Feed)
	func timelineInvalidatedRestorationState(_: TimelineContainerViewController)
}

final class TimelineContainerViewController: NSViewController {

	@IBOutlet var viewOptionsPopUpButton: NSPopUpButton!
	@IBOutlet var readFilteredButton: NSButton!
	@IBOutlet var headerSeparator: NSBox?
	@IBOutlet var containerViewTopToHeaderConstraint: NSLayoutConstraint?
	@IBOutlet var containerView: TimelineContainerView!

	private var layout = AppDefaults.timelineLayout {
		didSet {
			if layout != oldValue {
				layoutDidChange()
			}
		}
	}
	// Column layout hides the sort/filter header, and this pins the timeline to the top instead.
	private lazy var containerViewTopToViewConstraint = containerView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor)
	// Under a translucent toolbar, the timeline starts at the top and scrolls under it.
	// Its automatic content insets, which follow the safe area, start the rows below the toolbar.
	private lazy var containerViewTopToEdgeConstraint = containerView.topAnchor.constraint(equalTo: view.topAnchor)

	var currentTimelineViewController: TimelineViewController? {
		didSet {
			let view = currentTimelineViewController?.view
			if containerView.contentView === view {
				return
			}
			containerView.contentView = view
			view?.window?.recalculateKeyViewLoop()
		}
	}

	var windowState: TimelineWindowState? {
		currentTimelineViewController?.windowState
	}

	/// This window’s sort. Both timelines (regular and search) follow it.
	private(set) var sortParameters = TimelineContainerViewController.seedSortParameters {
		didSet {
			if sortParameters == oldValue {
				return
			}
			regularTimelineViewController.sortParameters = sortParameters
			searchTimelineViewController.sortParameters = sortParameters
			updateViewOptionsPopUpButton()
			delegate?.timelineInvalidatedRestorationState(self)
		}
	}

	/// Its saved choices for each sidebar item go back into the window state, whichever timeline is showing.
	private var legacyReadArticlesFilterState = MainWindowState.savedInUserDefaults?.timelineWindowState {
		didSet {
			regularTimelineViewController.legacyReadArticlesFilterState = legacyReadArticlesFilterState
			searchTimelineViewController.legacyReadArticlesFilterState = legacyReadArticlesFilterState
		}
	}

	weak var delegate: TimelineContainerViewControllerDelegate?

	/// Nil when searching, or when the sidebar selection doesn’t have exactly one place.
	var hideReadArticlesPlace: HideReadArticlesPlace? {
		guard let currentTimelineViewController, mode(for: currentTimelineViewController) == .regular else {
			return nil
		}
		return regularTimelineViewController.hideReadArticlesPlace
	}

	var isReadFiltered: Bool? {
		guard let currentTimelineViewController = currentTimelineViewController, mode(for: currentTimelineViewController) == .regular else { return nil }
		return regularTimelineViewController.isReadFiltered
	}

	var alwaysHidesReadArticles: Bool {
		guard let currentTimelineViewController, mode(for: currentTimelineViewController) == .regular else {
			return false
		}
		return regularTimelineViewController.alwaysHidesReadArticles
	}

	var isCleanUpAvailable: Bool {
		guard let currentTimelineViewController = currentTimelineViewController, mode(for: currentTimelineViewController) == .regular else { return false }
		return regularTimelineViewController.isCleanUpAvailable
	}

	lazy var regularTimelineViewController = {
		let viewController = TimelineViewController(delegate: self)
		viewController.sortParameters = sortParameters
		viewController.layout = layout
		viewController.legacyReadArticlesFilterState = legacyReadArticlesFilterState
		return viewController
	}()
	private lazy var searchTimelineViewController: TimelineViewController = {
		let viewController = TimelineViewController(delegate: self)
		viewController.showsSearchResults = true
		viewController.sortParameters = sortParameters
		viewController.layout = layout
		viewController.legacyReadArticlesFilterState = legacyReadArticlesFilterState
		return viewController
	}()

	convenience init() {
		self.init(nibName: "TimelineContainerView", bundle: nil)
	}

    override func viewDidLoad() {
        super.viewDidLoad()
		view.pinTopAndBottomConstraintsToSafeArea()
        setRepresentedObjects(nil, mode: .regular)
		showTimeline(for: .regular)

		// The first item is the pop-up’s hidden title.
		for menuItem in viewOptionsPopUpButton.itemArray.dropFirst() where !menuItem.isSeparatorItem {
			makeMenuItemTitleLarger(menuItem)
		}
		updateViewOptionsPopUpButton()
		updateHeaderVisibility()

		NotificationCenter.default.addObserver(self, selector: #selector(handleUserDefaultsDidChange(_:)), name: UserDefaults.didChangeNotification, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(handleHideReadArticlesDidChange(_:)), name: .hideReadArticlesDidChange, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(handleToolbarBackgroundDidChange(_:)), name: .toolbarBackgroundDidChange, object: nil)
    }

	// MARK: - Notifications

	@objc nonisolated func handleUserDefaultsDidChange(_ note: Notification) {
		Task { @MainActor in
			self.userDefaultsDidChange()
		}
	}

	private func userDefaultsDidChange() {
		layout = AppDefaults.timelineLayout
	}

	@objc func handleHideReadArticlesDidChange(_ notification: Notification) {
		updateReadFilterButton()
	}

	@objc func handleToolbarBackgroundDidChange(_ notification: Notification) {
		updateHeaderVisibility()
	}

	// MARK: - API

	/// Choosing the current field keeps its direction. Choosing another starts with that field’s natural direction.
	func sortBy(key: ArticleSortKey) {
		if key == sortParameters.key {
			return
		}
		sortParameters = ArticleSortParameters(key: key, direction: key.firstDirection)
	}

	func setSortDirection(_ direction: ComparisonResult) {
		sortParameters = sortParameters.withDirection(direction)
	}

	func setRepresentedObjects(_ objects: [AnyObject]?, mode: TimelineSourceMode) {
		timelineViewController(for: mode).representedObjects = objects
		updateReadFilterButton()
	}

	func showTimeline(for mode: TimelineSourceMode) {
		currentTimelineViewController = timelineViewController(for: mode)
	}

	func regularTimelineViewControllerHasRepresentedObjects(_ representedObjects: [AnyObject]?) -> Bool {
		// Use this to find out if the regular timeline view already has the specified representedObjects.
		// This is used in determining whether a search should end.
		// The sidebar may think that the selection has changed, and therefore search should end —
		// but it could be that the regular timeline already has these representedObjects,
		// and therefore the selection hasn’t actually changed,
		// and therefore search shouldn’t end.
		// https://github.com/brentsimmons/NetNewsWire/issues/791
		if representedObjects == nil && regularTimelineViewController.representedObjects == nil {
			return true
		}
		guard let currentObjects = regularTimelineViewController.representedObjects, let representedObjects = representedObjects else {
			return false
		}
		if currentObjects.count != representedObjects.count {
			return false
		}
		for object in representedObjects {
			if currentObjects.firstIndex(where: { $0 === object }) == nil {
				return false
			}
		}
		return true
	}

	func cleanUp() {
		regularTimelineViewController.cleanUp()
	}

	// MARK: State Restoration

	func restoreState(from state: TimelineWindowState?) {
		guard let state else { return }

		// Sort first so the restored selection lands in the right row.
		if let savedSortParameters = state.sortParameters {
			sortParameters = savedSortParameters
		}
		// Keep the current choices when a window was saved without any.
		if !state.readArticlesFilterStateKeys.isEmpty {
			legacyReadArticlesFilterState = state
		}
		regularTimelineViewController.restoreState(from: state)
		updateReadFilterButton()
	}
}

extension TimelineContainerViewController: TimelineDelegate {

	func timelineSelectionDidChange(_ timelineViewController: TimelineViewController, selectedArticles: [Article]?) {
		delegate?.timelineSelectionDidChange(self, articles: selectedArticles, mode: mode(for: timelineViewController))
	}

	func timelineRequestedFeedSelection(_: TimelineViewController, feed: Feed) {
		delegate?.timelineRequestedFeedSelection(self, feed: feed)
	}

	func timelineInvalidatedRestorationState(_: TimelineViewController) {
		delegate?.timelineInvalidatedRestorationState(self)
	}

	func timelineRequestedSortChange(_: TimelineViewController, parameters: ArticleSortParameters) {
		sortParameters = parameters
	}
}

private extension TimelineContainerViewController {

	func makeMenuItemTitleLarger(_ menuItem: NSMenuItem) {
		menuItem.attributedTitle = NSAttributedString(string: menuItem.title,
													  attributes: [NSAttributedString.Key.font: NSFont.controlContentFont(ofSize: NSFont.systemFontSize)])
	}

	func timelineViewController(for mode: TimelineSourceMode) -> TimelineViewController {
		switch mode {
		case .regular:
			return regularTimelineViewController
		case .search:
			return searchTimelineViewController
		}
	}

	func mode(for timelineViewController: TimelineViewController) -> TimelineSourceMode {
		if timelineViewController === regularTimelineViewController {
			return .regular
		} else if timelineViewController === searchTimelineViewController {
			return .search
		}
		assertionFailure("Expected timelineViewController to match either regular or search timelineViewController, but it doesn’t.")
		return .regular // Should never get here.
	}

	// The pop-up’s items share the View menu’s actions, so their checkmarks and direction titles come from
	// MainWindowController’s validation. Only the button title is set here.
	func updateViewOptionsPopUpButton() {
		guard isViewLoaded else {
			return
		}
		viewOptionsPopUpButton.setTitle(sortParameters.key.localizedName)
	}

	/// For a window with no saved sort. Group By Feed, from before sorting was per window, became sorting by feed.
	static var seedSortParameters: ArticleSortParameters {
		if AppDefaults.timelineGroupByFeed {
			return ArticleSortParameters(key: .feed, direction: .orderedAscending)
		}
		return ArticleSortParameters(key: .date, direction: AppDefaults.timelineSortDirection)
	}

	func layoutDidChange() {
		regularTimelineViewController.layout = layout
		searchTimelineViewController.layout = layout
		updateHeaderVisibility()
	}

	func updateHeaderVisibility() {
		let isHeaderHidden = layout == .column
		viewOptionsPopUpButton.isHidden = isHeaderHidden
		// The custom toolbar is directly above the timeline, so the timeline starts at the top, with no separator.
		headerSeparator?.isHidden = true
		containerViewTopToHeaderConstraint?.isActive = false
		let scrollsUnderToolbar = AppDefaults.toolbarBackground == .translucent
		// Deactivate before activating so the two never conflict.
		(scrollsUnderToolbar ? containerViewTopToViewConstraint : containerViewTopToEdgeConstraint).isActive = false
		(scrollsUnderToolbar ? containerViewTopToEdgeConstraint : containerViewTopToViewConstraint).isActive = true
		updateReadFilterButton()
	}

	func updateReadFilterButton() {
		guard layout == .standard else {
			readFilteredButton.isHidden = true
			return
		}

		guard currentTimelineViewController == regularTimelineViewController else {
			readFilteredButton.isHidden = true
			return
		}

		guard let isReadFiltered = regularTimelineViewController.isReadFiltered else {
			readFilteredButton.isHidden = true
			return
		}

		readFilteredButton.isHidden = false

		if isReadFiltered {
			readFilteredButton.image = Assets.Images.filterActive
		} else {
			readFilteredButton.image = Assets.Images.filterInactive
		}
	}

}
