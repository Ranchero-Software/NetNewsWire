//
//  MainWindowController.swift
//  NetNewsWire
//
//  Created by Brent Simmons on 8/1/15.
//  Copyright © 2015 Ranchero Software, LLC. All rights reserved.
//

import AppKit
import os
import UserNotifications
import Articles
import ArticleExtractor
import Account
import RSCore
import RSCoreObjC

enum TimelineSourceMode {
	case regular, search
}

final class MainWindowController: NSWindowController, NSUserInterfaceValidations {
	static private let logger = Logger(subsystem: Logger.nnwSubsystem, category: "MainWindowController")

    private var activityManager = ActivityManager()

	private var isShowingExtractedArticle = false
	private var articleExtractor: ArticleExtractor?
	private var sharingServicePickerDelegate: SharingServicePickerDelegate?
	private var sharingServiceDelegate: SharingServiceDelegate?

	private let windowAutosaveName = NSWindow.FrameAutosaveName("MainWindow")

	private var currentFeedOrFolder: AnyObject? {
		// Nil for none or multiple selection.
		guard let selectedObjects = selectedObjectsInSidebar(), selectedObjects.count == 1 else {
			return nil
		}
		return selectedObjects.first
	}

	private static let detailViewMinimumWidth = 384
	private static let detailViewMinimumHeight: CGFloat = 200
	private static let timelineMinimumHeight: CGFloat = 120
	// Used for the timeline when column layout has no saved height.
	private static let defaultColumnLayoutTimelineHeightFraction: CGFloat = 0.4
	private static let sidebarHoldingPriority: Float = 260
	private static let timelineHoldingPriority: Float = 255
	private var splitViewController: NSSplitViewController?
	// Column layout only: the vertical split holding the timeline above the article view.
	private var contentSplitViewController: NSSplitViewController?
	private var timelineLayout = AppDefaults.timelineLayout
	// Geometry for the layout that isn’t showing, so a round trip through the other layout keeps it.
	private var rememberedStandardLayoutWidths = [Int]()
	private var rememberedColumnLayoutTimelineHeight = 0
	// Where the timeline cells’ unread indicator starts, measured from the timeline’s visible leading edge. Nil until the timeline has had rows.
	private var timelineUnreadIndicatorOffset: CGFloat?
	private var sidebarViewController: SidebarViewController?
	private var timelineContainerViewController: TimelineContainerViewController?
	private var detailViewController: DetailViewController?
	private var currentSearchField: NSSearchField?
	private var searchString: String?
	private var lastSentSearchString: String?
	private var timelineSourceMode: TimelineSourceMode = .regular {
		didSet {
			timelineContainerViewController?.showTimeline(for: timelineSourceMode)
			detailViewController?.showDetail(for: timelineSourceMode)
			updateStatusBarLink()
		}
	}
	private var searchSmartFeed: SmartFeed?
	private var restoredScrollPosition: RestoredScrollPosition?
	// Holds the split view controller and the status bar.
	private let mainWindowContentViewController = MainWindowContentViewController()
	private var mouseoverLink: String? {
		didSet {
			updateStatusBarLink()
		}
	}

	// MARK: - NSWindowController

	convenience init() {
		self.init(windowNibName: "MainWindow")
	}

	override func windowDidLoad() {
		super.windowDidLoad()

		if let window = window {
			let point = NSPoint(x: 128, y: 64)
			let size = NSSize(width: 1345, height: 900)
			let minSize = NSSize(width: 600, height: 600)
			window.setPointAndSizeAdjustingForScreen(point: point, size: size, minimumSize: minSize)

			// The custom toolbar draws the title and fills the title bar area.
			window.titleVisibility = .hidden
			window.titlebarAppearsTransparent = true
			window.titlebarSeparatorStyle = .none
		}

		// The three panes live for the window’s life. Switching layout rebuilds only the split views around them.
		let sidebarViewController = SidebarViewController()
		sidebarViewController.delegate = self
		sidebarViewController.view.translatesAutoresizingMaskIntoConstraints = false
		self.sidebarViewController = sidebarViewController

		let timelineContainerViewController = TimelineContainerViewController()
		timelineContainerViewController.delegate = self
		self.timelineContainerViewController = timelineContainerViewController

		let detailViewController = DetailViewController()
		detailViewController.delegate = self
		self.detailViewController = detailViewController

		mainWindowContentViewController.statusBarView.delegate = self
		updateStatusBarVisibility()
		configureToolbarView()

		installSplitViewController(for: timelineLayout)

		sharingServicePickerDelegate = SharingServicePickerDelegate(self.window)
		sharingServiceDelegate = SharingServiceDelegate(self.window)

		NotificationCenter.default.addObserver(self, selector: #selector(handleUserDefaultsDidChange(_:)), name: UserDefaults.didChangeNotification, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(refreshProgressDidChange(_:)), name: .AccountRefreshDidBegin, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(refreshProgressDidChange(_:)), name: .AccountRefreshDidFinish, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(refreshProgressDidChange(_:)), name: .progressInfoDidChange, object: CombinedRefreshProgress.shared)

		NotificationCenter.default.addObserver(self, selector: #selector(unreadCountDidChange(_:)), name: .UnreadCountDidChange, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(handleStatusesDidChange(_:)), name: .StatusesDidChange, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(handleHideReadArticlesDidChange(_:)), name: .hideReadArticlesDidChange, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(handleUnreadCountDisplaySettingDidChange(_:)), name: .unreadCountDisplaySettingDidChange, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(displayNameDidChange(_:)), name: .DisplayNameDidChange, object: nil)

		NotificationCenter.default.addObserver(self, selector: #selector(articleThemeNamesDidChangeNotification(_:)), name: .ArticleThemeNamesDidChangeNotification, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(currentArticleThemeDidChangeNotification(_:)), name: .CurrentArticleThemeDidChangeNotification, object: nil)

		DispatchQueue.main.async {
			self.updateWindowTitle()
		}

	}

	// MARK: - API

	func selectedObjectsInSidebar() -> [AnyObject]? {
		return sidebarViewController?.selectedObjects
	}

	/// The place that Hide Read Articles applies to now.
	var hideReadArticlesPlace: HideReadArticlesPlace? {
		timelineContainerViewController?.hideReadArticlesPlace
	}

	func selectedContainerInSidebar() -> Container? {
		sidebarViewController?.selectedContainer
	}

	func selectFeedInSidebar(_ feed: Feed) {
		sidebarViewController?.selectFeed(feed)
	}

	func handle(_ response: UNNotificationResponse) {
		let userInfo = response.notification.request.content.userInfo
		guard let articlePathUserInfo = userInfo[UserInfoKey.articlePath] as? [AnyHashable: Any] else { return }
		sidebarViewController?.deepLinkRevealAndSelect(for: articlePathUserInfo)
		currentTimelineViewController?.goToDeepLink(for: articlePathUserInfo)
	}

	func handle(_ activity: NSUserActivity) {
		guard let userInfo = activity.userInfo else { return }
		guard let articlePathUserInfo = userInfo[UserInfoKey.articlePath] as? [AnyHashable: Any] else { return }
		sidebarViewController?.deepLinkRevealAndSelect(for: articlePathUserInfo)
		currentTimelineViewController?.goToDeepLink(for: articlePathUserInfo)
	}

	func saveStateToUserDefaults() {
		let state = savableState()
		Self.logger.debug("MainWindowController: Saving state to UserDefaults: \(state)")
		let data = try? NSKeyedArchiver.archivedData(withRootObject: state, requiringSecureCoding: true)
		AppDefaults.secureWindowState = data
		// Don't save the frame in full screen — it would replace the saved windowed frame with the screen's frame.
		if let window, !window.styleMask.contains(.fullScreen) {
			window.saveFrame(usingName: windowAutosaveName)
		}
	}

	func restoreStateFromUserDefaults() {
		if let state = MainWindowState.savedInUserDefaults {
			Self.logger.debug("MainWindowController: restoring state from UserDefaults: \(state)")
			window?.setFrameUsingName(windowAutosaveName, force: true)
			restoreState(from: state)
		}
	}

	// MARK: - Notifications

	@objc nonisolated func handleUserDefaultsDidChange(_ note: Notification) {
		Task { @MainActor in
			self.userDefaultsDidChange()
		}
	}

	private func userDefaultsDidChange() {
		let layout = AppDefaults.timelineLayout
		if layout != timelineLayout {
			installSplitViewController(for: layout)
		}
		updateStatusBarVisibility()
	}

	@objc func refreshProgressDidChange(_ note: Notification) {
		CoalescingQueue.standard.add(self, #selector(makeToolbarValidate))
	}

	/// Read and starred statuses change after the click that changes them has been handled, so the window’s update
	/// after that event comes too soon for the Mark Read and Star buttons.
	@objc func handleStatusesDidChange(_ notification: Notification) {
		CoalescingQueue.standard.add(self, #selector(makeToolbarValidate))
	}

	@objc func handleHideReadArticlesDidChange(_ notification: Notification) {
		makeToolbarValidate()
	}

	@objc func unreadCountDidChange(_ note: Notification) {
		CoalescingQueue.standard.add(self, #selector(coalescedUpdateWindowTitle))
	}

	@objc func handleUnreadCountDisplaySettingDidChange(_ notification: Notification) {
		updateWindowTitle()
	}

	@objc func coalescedUpdateWindowTitle() {
		updateWindowTitle()
	}

	@objc func displayNameDidChange(_ note: Notification) {
		updateWindowTitleIfNecessary(note.object)
	}

	@objc func articleThemeNamesDidChangeNotification(_ note: Notification) {
		updateArticleThemeMenu()
	}

	@objc func currentArticleThemeDidChangeNotification(_ note: Notification) {
		updateArticleThemeMenu()
	}

	private func updateWindowTitleIfNecessary(_ noteObject: Any?) {

		if let folder = currentFeedOrFolder as? Folder, let noteObject = noteObject as? Folder {
			if folder == noteObject {
				updateWindowTitle()
				return
			}
		}

		if let feed = currentFeedOrFolder as? Feed, let noteObject = noteObject as? Feed {
			if feed == noteObject {
				updateWindowTitle()
				return
			}
		}

		// If we don't recognize the changed object, we will test it for identity instead
		// of equality.  This works well for us if the window title is displaying a
		// PsuedoFeed object.
		if let currentObject = currentFeedOrFolder, let noteObject = noteObject {
			if currentObject === noteObject as AnyObject {
				updateWindowTitle()
			}
		}

	}

	// MARK: - Toolbar

	@objc func makeToolbarValidate() {

		mainWindowContentViewController.toolbarView.validateButtons()
	}

	// MARK: - NSUserInterfaceValidations

	public func validateUserInterfaceItem(_ item: NSValidatedUserInterfaceItem) -> Bool {

		if item.action == #selector(copyArticleURL(_:)) {
			return canCopyArticleURL()
		}

		if item.action == #selector(copyExternalURL(_:)) {
			return canCopyExternalURL()
		}

		if item.action == #selector(openArticleInBrowser(_:)) {
			if let item = item as? NSMenuItem, item.keyEquivalentModifierMask.contains(.shift) {
				item.title = Browser.titleForOpenInBrowserInverted
			}

			return selectedArticles?.contains { $0.preferredLink != nil } ?? false
		}

		if item.action == #selector(nextUnread(_:)) {
			return canGoToNextUnread(wrappingToTop: true)
		}

		if item.action == #selector(markAllAsRead(_:)) {
			return canMarkAllAsRead()
		}

		if item.action == #selector(toggleRead(_:)) {
			return validateToggleRead(item)
		}

		if item.action == #selector(toggleStarred(_:)) {
			return validateToggleStarred(item)
		}

		if item.action == #selector(markAboveArticlesAsRead(_:)) {
			return canMarkAboveArticlesAsRead()
		}

		if item.action == #selector(markBelowArticlesAsRead(_:)) {
			return canMarkBelowArticlesAsRead()
		}

		if item.action == #selector(toggleArticleExtractor(_:)) {
			return validateToggleArticleExtractor(item)
		}

		if item.action == #selector(toolbarShowShareMenu(_:)) {
			return canShowShareMenu()
		}

		if item.action == #selector(moveFocusToSearchField(_:)) {
			return currentSearchField != nil
		}

		if item.action == #selector(cleanUp(_:)) {
			return validateCleanUp(item)
		}

		if item.action == #selector(toggleReadFeedsFilter(_:)) {
			return validateToggleReadFeeds(item)
		}

		if item.action == #selector(toggleReadArticlesFilter(_:)) {
			return validateToggleReadArticles(item)
		}

		if item.action == #selector(sortArticlesByField(_:)) {
			return validateSortArticlesByField(item)
		}

		if item.action == #selector(sortArticlesAscending(_:)) {
			return validateSortDirection(item, direction: .orderedAscending)
		}

		if item.action == #selector(sortArticlesDescending(_:)) {
			return validateSortDirection(item, direction: .orderedDescending)
		}

		if let isShown = SidebarViewController.smartFeedIsShown(forGoToAction: item.action) {
			return isShown
		}

		return true
	}

	// MARK: - Actions

	@IBAction func scrollOrGoToNextUnread(_ sender: Any?) {
		guard let detailViewController else {
			return
		}
		Task { @MainActor in
			let canScroll = await detailViewController.canScrollDown()
			NSCursor.setHiddenUntilMouseMoves(true)
			if canScroll {
				detailViewController.scrollPageDown(sender)
			} else {
				nextUnread(sender)
			}
		}
	}

	@IBAction func scrollUp(_ sender: Any?) {
		guard let detailViewController else {
			return
		}
		Task { @MainActor in
			let canScroll = await detailViewController.canScrollUp()
			if canScroll {
				NSCursor.setHiddenUntilMouseMoves(true)
				detailViewController.scrollPageUp(sender)
			}
		}
	}

	@IBAction func copyArticleURL(_ sender: Any?) {
		guard let articles = selectedArticles else {
			assertionFailure("Expected selectedArticles to be non-nil")
			return
		}
		let links = articles.compactMap { $0.preferredLink }
		if links.isEmpty {
			assertionFailure("Expected at least one link")
			return
		}

		URLPasteboardWriter.write(urlStrings: links, to: .general)
	}

	@IBAction func copyExternalURL(_ sender: Any?) {
		guard let articles = selectedArticles else {
			assertionFailure("Expected selectedArticles to be non-nil")
			return
		}
		let links = articles.compactMap { $0.externalLink }
		if links.isEmpty {
			assertionFailure("Expected at least one link")
			return
		}

		URLPasteboardWriter.write(urlStrings: links, to: .general)
	}

	@IBAction func openArticleInBrowser(_ sender: Any?) {
		guard let window else {
			return
		}
		let invertPreference = NSApp.currentEvent?.modifierFlags.contains(.shift) ?? false
		let inBackground = invertPreference ? !AppDefaults.openInBrowserInBackground : AppDefaults.openInBrowserInBackground
		Browser.open(selectedLinks, inBackground: inBackground, window: window)
	}

	@IBAction func openInBrowser(_ sender: Any?) {
		if AppDefaults.openInBrowserInBackground {
			window?.makeKeyAndOrderFront(self)
		}
		openArticleInBrowser(sender)
	}

	@objc func openInAppBrowser(_ sender: Any?) {
		// There is no In-App Browser for mac - so we use safari
		openArticleInBrowser(sender)
	}

	@IBAction func openInBrowserUsingOppositeOfSettings(_ sender: Any?) {
		guard let window else {
			return
		}
		if !AppDefaults.openInBrowserInBackground {
			window.makeKeyAndOrderFront(self)
		}
		Browser.open(selectedLinks, inBackground: !AppDefaults.openInBrowserInBackground, window: window)
	}

	@IBAction func nextUnread(_ sender: Any?) {
		guard let timelineViewController = currentTimelineViewController, let sidebarViewController = sidebarViewController else {
			return
		}

		// Flush coalesced unread-count updates so folder counts are current.
		CoalescingQueue.standard.performCallsImmediately()

		NSCursor.setHiddenUntilMouseMoves(true)

		// TODO: handle search mode
		if timelineViewController.canGoToNextUnread(wrappingToTop: false) {
			goToNextUnreadInTimeline(wrappingToTop: false)
		} else if sidebarViewController.canGoToNextUnread(wrappingToTop: true) {
			sidebarViewController.goToNextUnread(wrappingToTop: true)

			// If we ended up on the same timelineViewController, we may need to wrap
			// around to the top of its contents.
			if timelineViewController.canGoToNextUnread(wrappingToTop: true) {
				goToNextUnreadInTimeline(wrappingToTop: true)
			}
		}
	}

	@IBAction func markAllAsRead(_ sender: Any?) {
		currentTimelineViewController?.markAllAsRead()
	}

	@IBAction func toggleRead(_ sender: Any?) {
		currentTimelineViewController?.toggleReadStatusForSelectedArticles()
	}

	@IBAction func markRead(_ sender: Any?) {
		currentTimelineViewController?.markSelectedArticlesAsRead(sender)
	}

	@IBAction func markUnread(_ sender: Any?) {
		currentTimelineViewController?.markSelectedArticlesAsUnread(sender)
	}

	@IBAction func toggleStarred(_ sender: Any?) {
		currentTimelineViewController?.toggleStarredStatusForSelectedArticles()
	}

	@IBAction func toggleArticleExtractor(_ sender: Any?) {

		guard let currentLink = currentLink, let article = oneSelectedArticle else {
			return
		}

		defer {
			makeToolbarValidate()
		}

		if articleExtractor?.state == .failedToParse {
			startArticleExtractorForCurrentLink()
			return
		}

		guard articleExtractor?.state != .processing else {
			articleExtractor?.cancel()
			articleExtractor = nil
			isShowingExtractedArticle = false
			detailViewController?.setState(DetailState.article(article, nil), mode: timelineSourceMode)
			return
		}

		guard !isShowingExtractedArticle else {
			isShowingExtractedArticle = false
			detailViewController?.setState(DetailState.article(article, nil), mode: timelineSourceMode)
			return
		}

		if let articleExtractor = articleExtractor, let extractedArticle = articleExtractor.article {
			if currentLink == articleExtractor.articleLink {
				isShowingExtractedArticle = true
				let detailState = DetailState.extracted(article, extractedArticle, nil)
				detailViewController?.setState(detailState, mode: timelineSourceMode)
			}
		} else {
			startArticleExtractorForCurrentLink()
		}

	}

	@IBAction func markAllAsReadAndGoToNextUnread(_ sender: Any?) {
		currentTimelineViewController?.markAllAsRead {
			self.nextUnread(sender)
		}
	}

	@IBAction func markUnreadAndGoToNextUnread(_ sender: Any?) {
		markUnread(sender)
		nextUnread(sender)
	}

	@IBAction func markReadAndGoToNextUnread(_ sender: Any?) {
		markUnread(sender)
		nextUnread(sender)
	}

	@IBAction func markOlderArticlesAsRead(_ sender: Any?) {
		currentTimelineViewController?.markOlderArticlesRead()
	}

	@IBAction func markAboveArticlesAsRead(_ sender: Any?) {
		currentTimelineViewController?.markAboveArticlesRead()
	}

	@IBAction func markBelowArticlesAsRead(_ sender: Any?) {
		currentTimelineViewController?.markBelowArticlesRead()
	}

	@IBAction func navigateToTimeline(_ sender: Any?) {
		currentTimelineViewController?.focus()
	}

	@IBAction func navigateToSidebar(_ sender: Any?) {
		sidebarViewController?.focus()
	}

	@IBAction func navigateToDetail(_ sender: Any?) {
		detailViewController?.focus()
	}

	@IBAction func goToPreviousSubscription(_ sender: Any?) {
		sidebarViewController?.outlineView.selectPreviousRow(sender)
	}

	@IBAction func goToNextSubscription(_ sender: Any?) {
		sidebarViewController?.outlineView.selectNextRow(sender)
	}

	@IBAction func gotoToday(_ sender: Any?) {
		sidebarViewController?.gotoToday(sender)
		focusTimelineIfSidebarIsCollapsed()
	}

	@IBAction func gotoAllUnread(_ sender: Any?) {
		sidebarViewController?.gotoAllUnread(sender)
		focusTimelineIfSidebarIsCollapsed()
	}

	@IBAction func gotoStarred(_ sender: Any?) {
		sidebarViewController?.gotoStarred(sender)
		focusTimelineIfSidebarIsCollapsed()
	}

	@IBAction func toolbarShowShareMenu(_ sender: Any?) {
		guard let selectedArticles = selectedArticles, !selectedArticles.isEmpty else {
			assertionFailure("Expected toolbarShowShareMenu to be called only when there are selected articles.")
			return
		}
		// Anchor the picker to the Share button. Without one on-window, anchor it to the window instead.
		let anchorView: NSView
		let anchorRect: NSRect
		if let view = sender as? NSView, view.window != nil {
			anchorView = view
			anchorRect = view.bounds
		} else if let contentView = window?.contentView {
			anchorView = contentView
			anchorRect = NSRect(x: contentView.frame.width / 2.0, y: contentView.frame.height - 4, width: 1, height: 1)
		} else {
			return
		}

		let items = pasteboardWriters(for: selectedArticles)

		detailViewController?.fetchSelectedHTML { selectedHTML in
			self.sharingServicePickerDelegate?.selectedHTML = selectedHTML
			let sharingServicePicker = NSSharingServicePicker(items: items)
			sharingServicePicker.delegate = self.sharingServicePickerDelegate
			sharingServicePicker.show(relativeTo: anchorRect, of: anchorView, preferredEdge: .minY)
		}
	}

	/// Items for the File ▸ Share submenu: sharing services for the selected articles. Empty when nothing is selected.
	func shareMenuItems() -> [NSMenuItem] {
		guard let selectedArticles, !selectedArticles.isEmpty else {
			return []
		}

		let items = pasteboardWriters(for: selectedArticles)
		let standardServices = NSSharingService.sharingServices(forItems_noDeprecationWarning: items) as? [NSSharingService] ?? []
		let services = SharingServicePickerDelegate.filteredSharingServices(standardServices) + SharingServicePickerDelegate.customSharingServices(for: items)
		return services.map { service in
			service.delegate = sharingServiceDelegate
			let menuItem = NSMenuItem(title: service.menuItemTitle, action: #selector(performSharingService(_:)), keyEquivalent: "")
			menuItem.target = self
			menuItem.rs_shouldShowImage = true
			menuItem.image = service.image
			#if compiler(>=6.4)
			// preferredImageVisibility is new in macOS 27, which hides menu item images by default.
			if #available(macOS 27, *) {
				menuItem.preferredImageVisibility = .visible
			}
			#endif
			menuItem.representedObject = SharingServiceMenuItemInfo(service: service, items: items)
			return menuItem
		}
	}

	@objc func performSharingService(_ sender: Any?) {
		guard let menuItem = sender as? NSMenuItem, let info = menuItem.representedObject as? SharingServiceMenuItemInfo else {
			return
		}
		info.service.perform(withItems: info.items)
	}

	@IBAction func moveFocusToSearchField(_ sender: Any?) {
		guard let searchField = currentSearchField else {
			return
		}
		window?.makeFirstResponder(searchField)
	}

	@IBAction func cleanUp(_ sender: Any?) {
		timelineContainerViewController?.cleanUp()
	}

	@IBAction func toggleReadFeedsFilter(_ sender: Any?) {
		sidebarViewController?.toggleReadFilter()
	}

	@IBAction func toggleReadArticlesFilter(_ sender: Any?) {
		guard let hideReadArticlesPlace else {
			return
		}
		AppDefaults.toggleHidesReadArticles(in: hideReadArticlesPlace)
	}

	@IBAction func sortArticlesByField(_ sender: NSMenuItem) {
		// The menu item’s identifier is the ArticleSortKey raw value.
		guard let identifier = sender.identifier, let key = ArticleSortKey(rawValue: identifier.rawValue) else {
			return
		}
		timelineContainerViewController?.sortBy(key: key)
	}

	@IBAction func sortArticlesAscending(_ sender: Any?) {
		timelineContainerViewController?.setSortDirection(.orderedAscending)
	}

	@IBAction func sortArticlesDescending(_ sender: Any?) {
		timelineContainerViewController?.setSortDirection(.orderedDescending)
	}

	@objc func selectArticleTheme(_ menuItem: NSMenuItem) {
		guard let themeName = menuItem.representedObject as? String else {
			return
		}
		ArticleThemesManager.shared.currentThemeName = themeName
	}
}

// MARK: NSWindowDelegate

extension MainWindowController: NSWindowDelegate {

	func window(_ window: NSWindow, willEncodeRestorableState coder: NSCoder) {
		let state = savableState()
		Self.logger.debug("MainWindowController: willEncodeRestorableState: \(state)")
		coder.encode(state, forKey: UserInfoKey.windowState)
	}

	func window(_ window: NSWindow, didDecodeRestorableState coder: NSCoder) {
		guard let state = coder.decodeObject(of: MainWindowState.self, forKey: UserInfoKey.windowState) else {
			Self.logger.debug("MainWindowController: failed to decode restorable state")
			return
		}
		Self.logger.debug("MainWindowController: didDecodeRestorableState: \(state)")
		restoreState(from: state)
	}

	func windowWillClose(_ notification: Notification) {
		Self.logger.debug("MainWindowController: windowWillClose")
		detailViewController?.stopMediaPlayback()
		appDelegate.removeMainWindow(self)
	}
}

// MARK: - SidebarDelegate

extension MainWindowController: SidebarDelegate {

	func sidebarSelectionDidChange(_: SidebarViewController, selectedObjects: [AnyObject]?) {
		// Don’t update the timeline if it already has those objects.
		let representedObjectsAreTheSame = timelineContainerViewController?.regularTimelineViewControllerHasRepresentedObjects(selectedObjects) ?? false
		if !representedObjectsAreTheSame {
			timelineContainerViewController?.setRepresentedObjects(selectedObjects, mode: .regular)
			forceSearchToEnd()
		}
		updateWindowTitle()
		updateToolbarDividers()
		NotificationCenter.default.post(name: .InspectableObjectsDidChange, object: nil)
	}

	func unreadCount(for representedObject: AnyObject) -> Int {
		guard let timelineViewController = regularTimelineViewController else {
			return 0
		}
		guard timelineViewController.representsThisObjectOnly(representedObject) else {
			return 0
		}
		return timelineViewController.unreadCount
	}

	func sidebarInvalidatedRestorationState(_: SidebarViewController) {
		Self.logger.debug("MainWindowController: sidebarInvalidatedRestorationState")
		invalidateRestorableState()
	}

	func sidebar(_: SidebarViewController, markAllAsRead articles: [Article], in objects: [AnyObject]) {
		regularTimelineViewController?.markAllAsRead(articles, in: objects)
	}
}

// MARK: - TimelineContainerViewControllerDelegate

extension MainWindowController: TimelineContainerViewControllerDelegate {

	func timelineSelectionDidChange(_: TimelineContainerViewController, articles: [Article]?, mode: TimelineSourceMode) {
		activityManager.invalidateReading()

		articleExtractor?.cancel()
		articleExtractor = nil
		isShowingExtractedArticle = false
		makeToolbarValidate()

		let detailState: DetailState
		if let articles = articles {
			if articles.count == 1 {
				activityManager.reading(feed: nil, article: articles.first)
				if articles.first?.feed?.readerViewAlwaysEnabled == true {
					detailState = .loading
					startArticleExtractorForCurrentLink()
				} else {
					detailState = .article(articles.first!, takeRestoredScrollY(for: articles.first!))
				}
			} else {
				detailState = .multipleSelection
			}
		} else {
			detailState = .noSelection
		}

		detailViewController?.setState(detailState, mode: mode)
		updateStatusBarLink()
		updateToolbarDividers()
	}

	func timelineRequestedFeedSelection(_: TimelineContainerViewController, feed: Feed) {
		sidebarViewController?.selectFeed(feed)
	}

	func timelineInvalidatedRestorationState(_: TimelineContainerViewController) {
		invalidateRestorableState()
	}

}

// MARK: - NSSearchFieldDelegate

extension MainWindowController: NSSearchFieldDelegate {

	func searchFieldDidStartSearching(_ sender: NSSearchField) {
		startSearchingIfNeeded()
	}

	func searchFieldDidEndSearching(_ sender: NSSearchField) {
		stopSearchingIfNeeded()
	}

	@IBAction func runSearch(_ sender: NSSearchField) {
		if sender.stringValue == "" {
			return
		}
		startSearchingIfNeeded()
		handleSearchFieldTextChange(sender)
	}

	private func handleSearchFieldTextChange(_ searchField: NSSearchField) {
		let s = searchField.stringValue
		if s == searchString {
			return
		}
		searchString = s
		updateSmartFeed()
	}

	func updateSmartFeed() {
		guard timelineSourceMode == .search, let searchString = searchString else {
			return
		}
		if searchString == lastSentSearchString {
			return
		}
		lastSentSearchString = searchString
		let smartFeed = SmartFeed(delegate: SearchFeedDelegate(searchString: searchString))
		timelineContainerViewController?.setRepresentedObjects([smartFeed], mode: .search)
		searchSmartFeed = smartFeed
		updateWindowTitle()
	}

	func forceSearchToEnd() {
		timelineSourceMode = .regular
		searchString = nil
		lastSentSearchString = nil
		if let searchField = currentSearchField {
			searchField.stringValue = ""
		}
		updateWindowTitle()
	}

	private func startSearchingIfNeeded() {
		timelineSourceMode = .search
		updateWindowTitle()
	}

	private func stopSearchingIfNeeded() {
		searchString = nil
		lastSentSearchString = nil
		timelineSourceMode = .regular
		timelineContainerViewController?.setRepresentedObjects(nil, mode: .search)
		updateWindowTitle()
	}
}

// MARK: - ArticleExtractorDelegate

extension MainWindowController: ArticleExtractorDelegate {

	func articleExtractionDidFail(with: Error) {
		// Replace the Loading page with the article’s own content.
		// <https://github.com/Ranchero-Software/NetNewsWire/issues/5429>
		if let article = oneSelectedArticle, articleExtractor?.state != .cancelled, detailViewController?.state(for: timelineSourceMode) == .loading {
			let detailState = DetailState.article(article, takeRestoredScrollY(for: article))
			detailViewController?.setState(detailState, mode: timelineSourceMode)
		}
		makeToolbarValidate()
	}

	func articleExtractionDidComplete(extractedArticle: ExtractedArticle) {
		if let article = oneSelectedArticle, articleExtractor?.state != .cancelled {
			isShowingExtractedArticle = true
			let detailState = DetailState.extracted(article, extractedArticle, takeRestoredScrollY(for: article))
			detailViewController?.setState(detailState, mode: timelineSourceMode)
			makeToolbarValidate()
		}
	}

}

// MARK: - Scripting Access

/*
    the ScriptingMainWindowController protocol exposes a narrow set of accessors with
    internal visibility which are very similar to some private vars.

    These would be unnecessary if the similar accessors were marked internal rather than private,
    but for now, we'll keep the stratification of visibility
*/

extension MainWindowController: ScriptingMainWindowController {
    var scriptingCurrentArticle: Article? {
        oneSelectedArticle
    }

    var scriptingSelectedArticles: [Article] {
        selectedArticles ?? []
    }

    var scriptingSelectedFeeds: [Feed] {
        selectedObjectsInSidebar()?.compactMap { $0 as? Feed } ?? []
    }
}

// MARK: - DetailViewControllerDelegate

extension MainWindowController: DetailViewControllerDelegate {

	func detailViewController(_ detailViewController: DetailViewController, mouseoverLinkDidChange link: String?) {
		mouseoverLink = link
	}
}

// MARK: - MainWindowStatusBarViewDelegate

extension MainWindowController: MainWindowStatusBarViewDelegate {

	func statusBarViewGearMenu(_ statusBarView: MainWindowStatusBarView) -> NSMenu? {
		guard let menu = sidebarViewController?.statusBarMenu() else {
			return nil
		}

		var index = 0
		if AccountManager.shared.canRefresh {
			menu.insertItem(withTitle: NSLocalizedString("Refresh", comment: "Refresh"), action: #selector(AppDelegate.refreshAll(_:)), keyEquivalent: "", at: index)
			index += 1
		}

		let isSidebarHidden = sidebarSplitViewItem?.isCollapsed ?? false
		let sidebarTitle = isSidebarHidden ? NSLocalizedString("Show Sidebar", comment: "Show Sidebar") : NSLocalizedString("Hide Sidebar", comment: "Hide Sidebar")
		menu.insertItem(withTitle: sidebarTitle, action: #selector(NSSplitViewController.toggleSidebar(_:)), keyEquivalent: "", at: index)
		menu.insertItem(NSMenuItem.separator(), at: index + 1)

		return menu
	}

	func statusBarView(_ statusBarView: MainWindowStatusBarView, moveSidebarDividerTo position: CGFloat) {
		guard let splitView = splitViewController?.splitView else {
			return
		}
		let positionInWindow = statusBarView.convert(NSPoint(x: position, y: 0), to: nil)
		let positionInSplitView = splitView.convert(positionInWindow, from: nil)
		splitView.setPosition(positionInSplitView.x, ofDividerAt: 0)
	}
}

// MARK: - SharingServiceMenuItemInfo

private final class SharingServiceMenuItemInfo {
	let service: NSSharingService
	let items: [Any]

	init(service: NSSharingService, items: [Any]) {
		self.service = service
		self.items = items
	}
}

// MARK: - Private

private extension MainWindowController {

	// MARK: - Layout

	/// Builds the split views for `layout` around the existing panes, replacing any current ones.
	/// Selection, loaded articles, and the article view’s web view all survive, since the panes are reparented, not recreated.
	func installSplitViewController(for layout: TimelineLayout) {
		guard let window, let sidebarViewController, let timelineContainerViewController, let detailViewController else {
			return
		}

		rememberCurrentLayoutGeometry()
		let savedFrame = window.frame
		let isSidebarHidden = sidebarSplitViewItem?.isCollapsed ?? false
		let firstResponderView = window.firstResponder as? NSView

		detachSplitViewControllers()

		let newSplitViewController: NSSplitViewController
		switch layout {
		case .standard:
			newSplitViewController = makeStandardSplitViewController(sidebar: sidebarViewController, timeline: timelineContainerViewController, detail: detailViewController)
		case .column:
			let columnLayoutSplitViewControllers = makeColumnLayoutSplitViewControllers(sidebar: sidebarViewController, timeline: timelineContainerViewController, detail: detailViewController)
			newSplitViewController = columnLayoutSplitViewControllers.split
			contentSplitViewController = columnLayoutSplitViewControllers.content
		}
		splitViewController = newSplitViewController
		timelineLayout = layout
		if window.contentViewController !== mainWindowContentViewController {
			window.contentViewController = mainWindowContentViewController
		}
		mainWindowContentViewController.splitViewController = newSplitViewController
		if window.frame != savedFrame && !window.styleMask.contains(.fullScreen) {
			window.setFrame(savedFrame, display: false)
		}

		window.contentView?.layoutSubtreeIfNeeded()
		applyRememberedGeometry(isSidebarHidden: isSidebarHidden)

		if let firstResponderView, firstResponderView.window === window {
			window.makeFirstResponder(firstResponderView)
		} else {
			currentTimelineViewController?.focus()
		}
		window.recalculateKeyViewLoop()
		observeSplitViewForStatusBar()
		invalidateRestorableState()
	}

	func detachSplitViewControllers() {
		// NSSplitViewItem requires a parentless view controller, so remove the panes from the old split views first.
		if let contentSplitViewController {
			for item in contentSplitViewController.splitViewItems.reversed() {
				contentSplitViewController.removeSplitViewItem(item)
			}
		}
		if let splitViewController {
			for item in splitViewController.splitViewItems.reversed() {
				splitViewController.removeSplitViewItem(item)
			}
		}
		contentSplitViewController = nil
		splitViewController = nil
	}

	func makeStandardSplitViewController(sidebar: SidebarViewController, timeline: TimelineContainerViewController, detail: DetailViewController) -> NSSplitViewController {
		let splitViewController = makeEmptySplitViewController(isVertical: true)

		let sidebarItem = NSSplitViewItem(sidebarWithViewController: sidebar)
		sidebarItem.holdingPriority = NSLayoutConstraint.Priority(Self.sidebarHoldingPriority)
		if let window {
			sidebarItem.minimumThickness = MainWindowToolbarView.sidebarMinimumWidth(in: window)
		}

		let timelineItem = NSSplitViewItem(contentListWithViewController: timeline)
		timelineItem.holdingPriority = NSLayoutConstraint.Priority(Self.timelineHoldingPriority)
		timelineItem.minimumThickness = MainWindowToolbarView.timelineMinimumWidth

		let detailItem = NSSplitViewItem(viewController: detail)
		detailItem.minimumThickness = CGFloat(Self.detailViewMinimumWidth)
		if #unavailable(macOS 26.0) {
			detailItem.titlebarSeparatorStyle = .line
		}

		splitViewController.splitViewItems = [sidebarItem, timelineItem, detailItem]
		sidebar.splitViewItem = sidebarItem
		return splitViewController
	}

	/// Returns the outer split (sidebar and content) and the content split (timeline above detail) it contains.
	func makeColumnLayoutSplitViewControllers(sidebar: SidebarViewController, timeline: TimelineContainerViewController, detail: DetailViewController) -> (split: NSSplitViewController, content: NSSplitViewController) {
		let contentSplitViewController = makeEmptySplitViewController(isVertical: false, splitView: ColumnLayoutSplitView())
		contentSplitViewController.splitView.dividerStyle = .paneSplitter

		let timelineItem = NSSplitViewItem(viewController: timeline)
		timelineItem.holdingPriority = NSLayoutConstraint.Priority(Self.timelineHoldingPriority)
		timelineItem.minimumThickness = Self.timelineMinimumHeight
		timelineItem.canCollapse = false

		let detailItem = NSSplitViewItem(viewController: detail)
		detailItem.minimumThickness = Self.detailViewMinimumHeight
		detailItem.canCollapse = false

		contentSplitViewController.splitViewItems = [timelineItem, detailItem]

		let splitViewController = makeEmptySplitViewController(isVertical: true)

		let sidebarItem = NSSplitViewItem(sidebarWithViewController: sidebar)
		sidebarItem.holdingPriority = NSLayoutConstraint.Priority(Self.sidebarHoldingPriority)
		if let window {
			sidebarItem.minimumThickness = MainWindowToolbarView.sidebarMinimumWidth(in: window)
		}

		let contentItem = NSSplitViewItem(viewController: contentSplitViewController)
		if #unavailable(macOS 26.0) {
			contentItem.titlebarSeparatorStyle = .line
		}

		splitViewController.splitViewItems = [sidebarItem, contentItem]
		sidebar.splitViewItem = sidebarItem
		return (splitViewController, contentSplitViewController)
	}

	func makeEmptySplitViewController(isVertical: Bool, splitView: NSSplitView = MainWindowSplitView()) -> NSSplitViewController {
		let splitViewController = NSSplitViewController()
		splitViewController.splitView = splitView
		splitViewController.splitView.isVertical = isVertical
		splitViewController.splitView.dividerStyle = .thin
		splitViewController.splitView.wantsLayer = true
		return splitViewController
	}

	var currentTimelineViewController: TimelineViewController? {
		return timelineContainerViewController?.currentTimelineViewController
	}

	var regularTimelineViewController: TimelineViewController? {
		return timelineContainerViewController?.regularTimelineViewController
	}

	var sidebarSplitViewItem: NSSplitViewItem? {
		splitViewController?.splitViewItems.first
	}

	var selectedArticles: [Article]? {
		return currentTimelineViewController?.selectedArticles
	}

	var oneSelectedArticle: Article? {
		if let articles = selectedArticles {
			return articles.count == 1 ? articles[0] : nil
		}
		return nil
	}

	var currentLink: String? {
		return oneSelectedArticle?.preferredLink
	}

	var selectedLinks: [String] {
		selectedArticles?.compactMap { $0.preferredLink } ?? []
	}

	// MARK: - State Restoration

	func savableState() -> MainWindowState {
		let isFullScreen = window?.styleMask.contains(.fullScreen) ?? false
		let isSidebarHidden = sidebarSplitViewItem?.isCollapsed ?? false

		rememberCurrentLayoutGeometry()

		return MainWindowState(isFullScreen: isFullScreen,
							   splitViewWidths: rememberedStandardLayoutWidths,
							   columnLayoutTimelineHeight: rememberedColumnLayoutTimelineHeight,
							   isSidebarHidden: isSidebarHidden,
							   sidebarWindowState: sidebarViewController?.windowState,
							   timelineWindowState: timelineContainerViewController?.windowState,
							   detailWindowState: detailViewController?.windowState)
	}

	/// Reads the live split view positions into the remembered geometry for the current layout.
	/// The sidebar is shared by both layouts, so its width is always refreshed.
	func rememberCurrentLayoutGeometry() {
		guard let splitView = splitViewController?.splitView, let window, let sidebarView = splitView.arrangedSubviews.first else {
			return
		}
		let dividerThickness = splitView.dividerThickness
		let isSidebarHidden = sidebarSplitViewItem?.isCollapsed ?? false
		let visibleSidebarWidth = isSidebarHidden ? 0.0 : sidebarView.frame.width
		// While collapsed, keep the last visible width so a rebuilt split view can reopen the sidebar at that width.
		let previousSidebarWidth = rememberedStandardLayoutWidths.count == 3 ? rememberedStandardLayoutWidths[0] : 0
		let sidebarWidth = isSidebarHidden ? previousSidebarWidth : Int(floor(visibleSidebarWidth))

		switch timelineLayout {
		case .standard:
			guard splitView.arrangedSubviews.count == 3 else {
				return
			}
			let detailWidth = splitView.arrangedSubviews[2].frame.width
			// Starting with macOS 26, timelineWidth has to be calculated —
			// because its width is greater than its apparent width,
			// so that things can slide under the sidebar.
			let dividerCount: CGFloat = isSidebarHidden ? 1.0 : 2.0
			let timelineWidth = window.frame.width - (visibleSidebarWidth + detailWidth + (dividerThickness * dividerCount))
			rememberedStandardLayoutWidths = [sidebarWidth, Int(floor(timelineWidth)), Int(floor(detailWidth))]

		case .column:
			if rememberedStandardLayoutWidths.count == 3 {
				rememberedStandardLayoutWidths[0] = sidebarWidth
			} else {
				rememberedStandardLayoutWidths = [sidebarWidth, 0, 0]
			}
			if let timelineView = contentSplitViewController?.splitView.arrangedSubviews.first {
				rememberedColumnLayoutTimelineHeight = Int(floor(timelineView.frame.height))
			}
		}
	}

	/// Applies the remembered geometry, then hides or shows the sidebar.
	func applyRememberedGeometry(isSidebarHidden: Bool) {
		applyRememberedGeometry()
		sidebarSplitViewItem?.isCollapsed = isSidebarHidden

		// In a narrow window, the timeline’s full width may not have fit while the sidebar was expanded.
		// <https://github.com/Ranchero-Software/NetNewsWire/issues/5590>
		if isSidebarHidden, timelineLayout == .standard, rememberedStandardLayoutWidths.count == 3, rememberedStandardLayoutWidths[1] > 0 {
			splitViewController?.splitView.setPosition(CGFloat(rememberedStandardLayoutWidths[1]), ofDividerAt: 1)
		}
	}

	func applyRememberedGeometry() {
		guard let splitView = splitViewController?.splitView else {
			return
		}
		let widths = rememberedStandardLayoutWidths

		switch timelineLayout {
		case .standard:
			guard widths.count == 3 else {
				return
			}
			let sidebarWidth = CGFloat(widths[0])
			let timelineWidth = CGFloat(widths[1])
			// The sidebar is positioned expanded here and collapsed by the caller afterward. A zero sidebar width
			// comes from state saved before the collapsed width was kept (7.1.x) — keep the default width.
			if sidebarWidth > 0 {
				splitView.setPosition(sidebarWidth, ofDividerAt: 0)
			}
			// A zero timeline width means the standard layout has never been laid out — leave it to the holding priorities.
			if timelineWidth > 0 {
				let secondDividerPosition = sidebarWidth > 0 ? sidebarWidth + splitView.dividerThickness + timelineWidth : timelineWidth
				splitView.setPosition(secondDividerPosition, ofDividerAt: 1)
			}

		case .column:
			if widths.count == 3 && widths[0] > 0 {
				splitView.setPosition(CGFloat(widths[0]), ofDividerAt: 0)
			}
			guard let contentSplitView = contentSplitViewController?.splitView else {
				return
			}
			let timelineHeight: CGFloat
			if rememberedColumnLayoutTimelineHeight > 0 {
				timelineHeight = CGFloat(rememberedColumnLayoutTimelineHeight)
			} else {
				timelineHeight = floor(contentSplitView.bounds.height * Self.defaultColumnLayoutTimelineHeightFraction)
			}
			contentSplitView.setPosition(timelineHeight, ofDividerAt: 0)
		}
	}

	func restoreState(from state: MainWindowState) {
		if state.isFullScreen {
			// Defer the toggle — during launch the window isn't on screen yet,
			// and AppKit ignores toggleFullScreen for windows not yet on screen.
			Task { @MainActor in
				guard let window = self.window, !window.styleMask.contains(.fullScreen) else {
					return
				}
				window.toggleFullScreen(nil)
			}
		}
		restoreSplitViewState(from: state)

		sidebarViewController?.restoreState(from: state.sidebarWindowState)

		let isShowingExtractedArticle = state.detailWindowState?.isShowingExtractedArticle ?? false
		let scrollPosition = RestoredScrollPosition(state)

		// Restoring the timeline selects the article, which uses the scroll position right away.
		// <https://github.com/Ranchero-Software/NetNewsWire/issues/5653>
		if !isShowingExtractedArticle {
			restoredScrollPosition = scrollPosition
		}
		timelineContainerViewController?.restoreState(from: state.timelineWindowState)
		focusTimelineIfSidebarIsCollapsed()

		// The scroll position is for the extracted article, not the regular article that shows first.
		if isShowingExtractedArticle {
			restoredScrollPosition = scrollPosition
			startArticleExtractorForCurrentLink()
		}
	}

	/// The restored scroll position, if it’s for this article. Clears it either way, so it’s used at most once.
	func takeRestoredScrollY(for article: Article) -> CGFloat? {
		defer {
			restoredScrollPosition = nil
		}
		guard let restoredScrollPosition, restoredScrollPosition.articleKey == ArticleIdentityKey(article) else {
			return nil
		}
		return restoredScrollPosition.scrollY
	}

	// MARK: - Command Validation

	func canCopyArticleURL() -> Bool {
		guard let selectedArticles else {
			return false
		}

		for article in selectedArticles {
			if article.preferredLink != nil {
				return true
			}
		}
		return false
	}

	func canCopyExternalURL() -> Bool {
		guard let selectedArticles else {
			return false
		}

		for article in selectedArticles {
			if article.externalLink != nil {
				return true
			}
		}
		return false
	}

	func canGoToNextUnread(wrappingToTop wrapping: Bool = false) -> Bool {

		guard let timelineViewController = currentTimelineViewController, let sidebarViewController = sidebarViewController else {
			return false
		}

		// When the only unread article in the account is the one already selected, Next Unread has nowhere to go.
		// This state persists on Mac when the selected article is marked read on selection and then manually marked unread again.
		// <https://github.com/Ranchero-Software/NetNewsWire/issues/5008>
		if AccountManager.shared.unreadCount == 1, timelineViewController.selectedArticles.count == 1, let article = timelineViewController.selectedArticles.first, !article.status.read {
			return false
		}

		// TODO: handle search mode
		return timelineViewController.canGoToNextUnread(wrappingToTop: wrapping) || sidebarViewController.canGoToNextUnread(wrappingToTop: wrapping)
	}

	func canMarkAllAsRead() -> Bool {

		return currentTimelineViewController?.canMarkAllAsRead() ?? false
	}

	func validateToggleRead(_ item: NSValidatedUserInterfaceItem) -> Bool {

		let validationStatus = currentTimelineViewController?.markReadCommandStatus() ?? .canDoNothing
		let markingRead: Bool
		let result: Bool

		switch validationStatus {
		case .canMark:
			markingRead = true
			result = true
		case .canUnmark:
			markingRead = false
			result = true
		case .canDoNothing:
			markingRead = true
			result = false
		}

		let commandName = markingRead ? NSLocalizedString("Mark as Read", comment: "Mark as Read") : NSLocalizedString("Mark as Unread", comment: "Mark as Unread")

		if let menuItem = item as? NSMenuItem {
			menuItem.title = commandName
		}

		if let button = item as? MainWindowToolbarButton {
			button.image = markingRead ? Assets.Images.readClosed : Assets.Images.readOpen
			button.toolTip = commandName
			let shortName = markingRead ? MainWindowToolbarItem.markRead.title : MainWindowToolbarItem.markUnreadLabel
			button.label = shortName
			button.setAccessibilityLabel(shortName)
		}

		return result
	}

	func validateToggleArticleExtractor(_ item: NSValidatedUserInterfaceItem) -> Bool {
		guard !AppDefaults.isDeveloperBuild else {
			return false
		}

		guard let toolbarButton = item as? ArticleExtractorButton else {
			if let menuItem = item as? NSMenuItem {
				menuItem.state = isShowingExtractedArticle ? .on : .off
			}
			return currentLink != nil
		}

		if currentTimelineViewController?.selectedArticles.first?.feed != nil {
			toolbarButton.isEnabled = true
		}

		guard let state = articleExtractor?.state else {
			toolbarButton.buttonState = .off
			return currentLink != nil
		}

		switch state {
		case .processing:
			toolbarButton.buttonState = .animated
		case .failedToParse:
			toolbarButton.buttonState = .error
		case .ready, .cancelled, .complete:
			toolbarButton.buttonState = isShowingExtractedArticle ? .on : .off
		}

		return state != .processing
	}

	func canMarkAboveArticlesAsRead() -> Bool {
		return currentTimelineViewController?.canMarkAboveArticlesAsRead() ?? false
	}

	func canMarkBelowArticlesAsRead() -> Bool {
		return currentTimelineViewController?.canMarkBelowArticlesAsRead() ?? false
	}

	func pasteboardWriters(for articles: [Article]) -> [ArticlePasteboardWriter] {
		articles.sortedByDate(.orderedAscending).map { ArticlePasteboardWriter(article: $0) }
	}

	func canShowShareMenu() -> Bool {

		guard let selectedArticles = selectedArticles else {
			return false
		}
		return !selectedArticles.isEmpty
	}

	func validateToggleStarred(_ item: NSValidatedUserInterfaceItem) -> Bool {

		let validationStatus = currentTimelineViewController?.markStarredCommandStatus() ?? .canDoNothing
		let starring: Bool
		let result: Bool

		switch validationStatus {
		case .canMark:
			starring = true
			result = true
		case .canUnmark:
			starring = false
			result = true
		case .canDoNothing:
			starring = true
			result = false
		}

		let commandName = starring ? NSLocalizedString("Mark as Starred", comment: "Mark as Starred") : NSLocalizedString("Mark as Unstarred", comment: "Mark as Unstarred")

		if let menuItem = item as? NSMenuItem {
			menuItem.title = commandName
		}

		if let button = item as? MainWindowToolbarButton {
			button.image = starring ? Assets.Images.starOpen : Assets.Images.starClosed
			button.toolTip = commandName
			button.label = starring ? MainWindowToolbarItem.star.title : MainWindowToolbarItem.unstarLabel
			button.isToggledOn = !starring
		}

		return result
	}

	func validateCleanUp(_ item: NSValidatedUserInterfaceItem) -> Bool {
		return timelineContainerViewController?.isCleanUpAvailable ?? false
	}

	func validateToggleReadFeeds(_ item: NSValidatedUserInterfaceItem) -> Bool {
		guard let menuItem = item as? NSMenuItem else { return false }

		let showCommand = NSLocalizedString("Show Read Feeds", comment: "Show Read Feeds")
		let hideCommand = NSLocalizedString("Hide Read Feeds", comment: "Hide Read Feeds")
		menuItem.title = sidebarViewController?.isReadFiltered ?? false ? showCommand : hideCommand
		return true
	}

	func validateSortArticlesByField(_ item: NSValidatedUserInterfaceItem) -> Bool {
		guard let sortParameters = timelineContainerViewController?.sortParameters, let menuItem = item as? NSMenuItem, let identifier = menuItem.identifier, let key = ArticleSortKey(rawValue: identifier.rawValue) else {
			return false
		}
		menuItem.state = sortParameters.key == key ? .on : .off
		return true
	}

	/// The direction items are worded for the current field: Oldest/Newest for date, A to Z for text, Ascending/Descending for flags.
	func validateSortDirection(_ item: NSValidatedUserInterfaceItem, direction: ComparisonResult) -> Bool {
		guard let sortParameters = timelineContainerViewController?.sortParameters, let menuItem = item as? NSMenuItem else {
			return false
		}
		menuItem.title = sortParameters.key.localizedDirectionTitle(ascending: direction == .orderedAscending)
		menuItem.state = sortParameters.direction == direction ? .on : .off
		return true
	}

	func validateToggleReadArticles(_ item: NSValidatedUserInterfaceItem) -> Bool {
		let place = hideReadArticlesPlace
		let isReadFiltered = timelineContainerViewController?.isReadFiltered ?? false

		if let button = item as? MainWindowToolbarButton {
			if let place {
				button.toolTip = isReadFiltered ? place.localizedShowCommand : place.localizedHideCommand
			} else {
				button.toolTip = NSLocalizedString("Hide Read Articles", comment: "Hide Read Articles")
			}
			let isFilterOn = isReadFiltered || (timelineContainerViewController?.alwaysHidesReadArticles ?? false)
			button.image = isFilterOn ? Assets.Images.filterActive : Assets.Images.filterInactive
			button.textOnlyLabel = isFilterOn ? MainWindowToolbarItem.readArticlesFilterOnLabel : MainWindowToolbarItem.readArticlesFilterOffLabel
			button.isToggledOn = isFilterOn
		}

		return place != nil
	}

	// MARK: - Misc.

	func goToNextUnreadInTimeline(wrappingToTop wrapping: Bool) {

		guard let timelineViewController = currentTimelineViewController else {
			return
		}

		if timelineViewController.canGoToNextUnread(wrappingToTop: wrapping) {
			timelineViewController.goToNextUnread(wrappingToTop: wrapping)
			makeTimelineViewFirstResponder()
		}
	}

	func makeTimelineViewFirstResponder() {

		guard let window = window, let timelineViewController = currentTimelineViewController else {
			return
		}
		window.makeFirstResponderUnlessDescendantIsFirstResponder(timelineViewController.tableView)
	}

	/// The sidebar can’t take focus while collapsed, so the timeline takes it instead.
	func focusTimelineIfSidebarIsCollapsed() {
		guard sidebarSplitViewItem?.isCollapsed == true else {
			return
		}
		makeTimelineViewFirstResponder()
	}

	func updateWindowTitle() {
		guard timelineSourceMode != .search else {
			let localizedLabel = NSLocalizedString("Search: %@", comment: "Search")
			window?.title = NSString.localizedStringWithFormat(localizedLabel as NSString, searchString ?? "") as String
			window?.subtitle = ""
			return
		}

		func setSubtitle(_ count: Int) {
			guard AppDefaults.unreadCountDisplay == .count else {
				window?.subtitle = ""
				return
			}
			let localizedLabel = NSLocalizedString("%d unread", comment: "Unread")
			let formattedLabel = NSString.localizedStringWithFormat(localizedLabel as NSString, count)
			window?.subtitle = formattedLabel as String
		}

		guard let selectedObjects = selectedObjectsInSidebar(), selectedObjects.count > 0 else {
			window?.title = appName
			setSubtitle(AccountManager.shared.unreadCount)
			return
		}

		guard selectedObjects.count == 1 else {
			window?.title = NSLocalizedString("Multiple", comment: "Multiple")
			let unreadCount = selectedObjects.reduce(0, { result, selectedObject in
				if let unreadCountProvider = selectedObject as? UnreadCountProvider {
					return result + unreadCountProvider.unreadCount
				} else {
					return result
				}
			})
			setSubtitle(unreadCount)

			return
		}

		if let displayNameProvider = currentFeedOrFolder as? DisplayNameProvider {
			window?.title = displayNameProvider.nameForDisplay
			if let unreadCountProvider = currentFeedOrFolder as? UnreadCountProvider {
				setSubtitle(unreadCountProvider.unreadCount)
			}
		}
	}

	func startArticleExtractorForCurrentLink() {
		articleExtractor?.cancel()
		if let link = currentLink, let extractor = ArticleExtractor(link, delegate: self) {
			extractor.process()
			articleExtractor = extractor
		}
	}

	func restoreSplitViewState(from state: MainWindowState) {
		if state.splitViewWidths.count == 3 {
			rememberedStandardLayoutWidths = state.splitViewWidths
		}
		rememberedColumnLayoutTimelineHeight = state.columnLayoutTimelineHeight
		applyRememberedGeometry(isSidebarHidden: state.isSidebarHidden)
	}

	func configureToolbarView() {
		let toolbarView = mainWindowContentViewController.toolbarView
		toolbarView.newSidebarItemMenu = buildNewSidebarItemMenu()
		toolbarView.articleThemeMenu = ArticleThemesManager.shared.makeArticleThemeMenu()
		toolbarView.searchField.delegate = self
		toolbarView.searchField.target = self
		toolbarView.searchField.action = #selector(runSearch(_:))
		currentSearchField = toolbarView.searchField
	}

	func buildNewSidebarItemMenu() -> NSMenu {
		let menu = NSMenu()

		let newFeedItem = NSMenuItem()
		newFeedItem.title = NSLocalizedString("New Feed…", comment: "New Feed…")
		newFeedItem.action = #selector(AppDelegate.showAddFeedWindow(_:))
		menu.addItem(newFeedItem)

		let newFolderFeedItem = NSMenuItem()
		newFolderFeedItem.title = NSLocalizedString("New Folder…", comment: "New Folder…")
		newFolderFeedItem.action = #selector(AppDelegate.showAddFolderWindow(_:))
		menu.addItem(newFolderFeedItem)

		return menu
	}

	func updateArticleThemeMenu() {
		mainWindowContentViewController.toolbarView.articleThemeMenu = ArticleThemesManager.shared.makeArticleThemeMenu()
	}

	// MARK: - Status Bar

	/// The status bar, when showing, takes the place of the detail view’s floating link overlay and the sidebar’s progress view.
	func updateStatusBarVisibility() {
		let showStatusBar = AppDefaults.showStatusBar
		mainWindowContentViewController.isStatusBarHidden = !showStatusBar
		detailViewController?.showsMouseoverLinkOverlay = !showStatusBar
		sidebarViewController?.showsProgressView = !showStatusBar
	}

	func updateStatusBarLink() {
		mainWindowContentViewController.statusBarView.link = mouseoverLink ?? currentLink
	}

	/// Tracks the sidebar divider in the status bar. Call after the split view controller is replaced.
	func observeSplitViewForStatusBar() {
		NotificationCenter.default.removeObserver(self, name: NSSplitView.didResizeSubviewsNotification, object: nil)
		if let splitView = splitViewController?.splitView {
			NotificationCenter.default.addObserver(self, selector: #selector(handleSplitViewDidResizeSubviews(_:)), name: NSSplitView.didResizeSubviewsNotification, object: splitView)
		}
		updateStatusBarSidebarDivider()
		updateToolbarDividers()
	}

	@objc func handleSplitViewDidResizeSubviews(_ notification: Notification) {
		updateStatusBarSidebarDivider()
		updateToolbarDividers()
	}

	func updateStatusBarSidebarDivider() {
		let statusBarView = mainWindowContentViewController.statusBarView
		guard let sidebarSplitViewItem, !sidebarSplitViewItem.isCollapsed, let splitView = splitViewController?.splitView, let sidebarPane = splitView.arrangedSubviews.first else {
			statusBarView.sidebarDividerPosition = nil
			return
		}
		// Use the split view’s sidebar pane, not the sidebar view: while the sidebar slides in,
		// the sidebar view’s position lags a step behind the pane and isn’t updated after the last resize.
		let dividerPositionInStatusBar = statusBarView.convert(NSPoint(x: sidebarPane.frame.maxX, y: 0), from: splitView)
		statusBarView.sidebarDividerPosition = dividerPositionInStatusBar.x
	}

	func updateToolbarDividers() {
		let toolbarView = mainWindowContentViewController.toolbarView
		guard let splitView = splitViewController?.splitView else {
			toolbarView.sidebarDividerPosition = nil
			toolbarView.timelineDividerPosition = nil
			return
		}
		let arrangedSubviews = splitView.arrangedSubviews

		// The split view’s sidebar pane, not the sidebar view, for the same reason as in the status bar.
		if let sidebarSplitViewItem, !sidebarSplitViewItem.isCollapsed, let sidebarPane = arrangedSubviews.first {
			toolbarView.sidebarDividerPosition = toolbarView.convert(NSPoint(x: sidebarPane.frame.maxX, y: 0), from: splitView).x
		} else {
			toolbarView.sidebarDividerPosition = nil
		}

		// Only the standard layout has the timeline beside the article view.
		if timelineLayout == .standard, arrangedSubviews.count == 3 {
			toolbarView.timelineDividerPosition = toolbarView.convert(NSPoint(x: arrangedSubviews[1].frame.maxX, y: 0), from: splitView).x
		} else {
			toolbarView.timelineDividerPosition = nil
		}

		// The offset from the timeline’s visible leading edge stays the same from feed to feed, so it’s kept for when the timeline is empty.
		let timelineLeadingEdge = toolbarView.sidebarDividerPosition ?? 0
		if let unreadIndicatorLeadingEdge = currentTimelineViewController?.unreadIndicatorLeadingEdge(in: toolbarView) {
			timelineUnreadIndicatorOffset = unreadIndicatorLeadingEdge - timelineLeadingEdge
		}
		if let timelineUnreadIndicatorOffset {
			toolbarView.timelineUnreadIndicatorPosition = timelineLeadingEdge + timelineUnreadIndicatorOffset
		} else {
			toolbarView.timelineUnreadIndicatorPosition = nil
		}
	}
}

// MARK: - RestoredScrollPosition

/// The article view scroll position from state restoration, and the article it belongs to.
private struct RestoredScrollPosition {

	let articleKey: ArticleIdentityKey
	let scrollY: CGFloat

	init?(_ state: MainWindowState) {
		guard let accountID = state.timelineWindowState?.selectedAccountID, let articleID = state.timelineWindowState?.selectedArticleID, let scrollY = state.detailWindowState?.windowScrollY else {
			return nil
		}
		self.articleKey = ArticleIdentityKey(accountID: accountID, articleID: articleID)
		self.scrollY = scrollY
	}
}
