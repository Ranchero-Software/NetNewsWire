//
//  NavigationModelController.swift
//  NetNewsWire-iOS
//
//  Created by Maurice Parker on 4/21/19.
//  Copyright © 2019 Ranchero Software. All rights reserved.
//

import UIKit
import os
import UserNotifications
import Account
import Articles
import ErrorLog
import RSCore
import RSTree
import SafariServices
import SwiftUI
import Images

enum SearchScope: Int {
	case timeline = 0
	case global = 1
}

enum ShowFeedName {
	case none
	case byline
	case feed
}

struct SidebarItemNode: Hashable, Sendable {
	let node: Node
	let sidebarItemID: SidebarItemIdentifier
	let folderID: Int? // Identifies this folder (nil if not a folder)
	let parentFolderID: Int?

	@MainActor init(_ node: Node) {
		self.node = node
		self.sidebarItemID = (node.representedObject as! SidebarItem).sidebarItemID!
		self.folderID = (node.representedObject as? Folder)?.folderID
		self.parentFolderID = (node.parent?.representedObject as? Folder)?.folderID
	}

	nonisolated func hash(into hasher: inout Hasher) {
		hasher.combine(sidebarItemID)
		hasher.combine(folderID)
		hasher.combine(parentFolderID)
	}

	nonisolated static func == (lhs: SidebarItemNode, rhs: SidebarItemNode) -> Bool {
		lhs.sidebarItemID == rhs.sidebarItemID && lhs.folderID == rhs.folderID && lhs.parentFolderID == rhs.parentFolderID
	}
}

@MainActor final class SceneCoordinator: NSObject, UndoableCommandRunner {
	var undoableCommands = [UndoableCommand]()
	var undoManager: UndoManager? {
		return rootSplitViewController.undoManager
	}

	private var activityManager = ActivityManager()

	private(set) var rootSplitViewController: RootSplitViewController!

	/// Holds the feeds list, timeline, and article view when the split view is collapsed.
	private let compactNavigationController = UINavigationController()
	/// The latest column requested during a transition, to show when the transition ends.
	private var pendingCompactColumn: UISplitViewController.Column?
	/// Hold the same view controllers, one each, when the split view is expanded.
	private let columnNavigationControllers: [UISplitViewController.Column: UINavigationController] = [
		.primary: UINavigationController(),
		.supplementary: UINavigationController(),
		.secondary: UINavigationController()
	]

	private var mainFeedCollectionViewController: MainFeedCollectionViewController!
	private var mainTimelineViewController: MainTimelineViewController?
	private var articleViewController: ArticleViewController?

	private let fetchAndMergeArticlesQueue = CoalescingQueue(name: "Fetch and Merge Articles", interval: 0.5)
	private let rebuildBackingStoresQueue = CoalescingQueue(name: "Rebuild The Backing Stores", interval: 0.5)
	private let saveColumnWidthsQueue = CoalescingQueue(name: "Save Column Widths", interval: 0.5)
	private var fetchSerialNumber = 0
	private let fetchRequestQueue = FetchRequestQueue()

	private static let logger = Logger(subsystem: Logger.nnwSubsystem, category: "SceneCoordinator")

	// Which Containers are expanded
	private var expandedContainers = Set<ContainerIdentifier>()

	// Which Containers used to be expanded. Reset by rebuilding the sidebar.
	private var lastExpandedContainers = Set<ContainerIdentifier>()

	/// Kept to tell which places changed.
	private var placesHidingReadArticles = AppDefaults.placesHidingReadArticles {
		didSet {
			let changedPlaces = placesHidingReadArticles.symmetricDifference(oldValue)
			if !changedPlaces.isEmpty {
				hideReadArticlesSettingDidChange(in: changedPlaces)
			}
		}
	}

	private(set) var preSearchTimelineFeed: SidebarItem?
	private var lastSearchString = ""
	private var lastSearchScope: SearchScope?
	private(set) var isSearching: Bool = false
	private var savedSearchArticles: ArticleArray?
	private var savedSearchArticleIDs: Set<String>?
	/// True when Hide Read Articles changed for the timeline that comes back when searching ends.
	private var needsRefreshAfterSearching = false
	private var isRestoringState = false

	/// `Bool` to track whether a refresh is scheduled.
	private var isNavigationBarSubtitleRefreshScheduled: Bool = false

	private(set) var sortDirection = AppDefaults.timelineSortDirection {
		didSet {
			if sortDirection != oldValue {
				sortParametersDidChange()
			}
		}
	}

	private(set) var groupByFeed = AppDefaults.timelineGroupByFeed {
		didSet {
			if groupByFeed != oldValue {
				sortParametersDidChange()
			}
		}
	}

	var prefersStatusBarHidden = false

	private let treeControllerDelegate = SidebarTreeControllerDelegate()
	private let treeController: TreeController

	var stateRestorationActivity: NSUserActivity {
		activityManager.stateRestorationActivity
	}

	var isNavigationDisabled = false

	var isRootSplitCollapsed: Bool {
		return rootSplitViewController.isCollapsed
	}

	/// True when the feeds list, timeline, and article view are in the compact navigation controller.
	var isUsingCompactNavigation: Bool {
		mainFeedCollectionViewController?.navigationController === compactNavigationController
	}

	/// The selected feed or folder. Searching sets `timelineFeed` to nil until it ends, but doesn’t change this.
	var selectedSidebarItemID: SidebarItemIdentifier? {
		(preSearchTimelineFeed ?? timelineFeed)?.sidebarItemID
	}

	/// Nil when the timeline isn’t showing.
	var markAllAsReadButton: UIBarButtonItem? {
		guard let mainTimelineViewController, mainTimelineViewController.viewIfLoaded?.window != nil else {
			return nil
		}
		return mainTimelineViewController.markAllAsReadButton
	}

	// In collapsed mode, the article view is in the window only while it’s on top of the navigation stack.
	var isArticleViewControllerShowing: Bool {
		articleViewController?.viewIfLoaded?.window != nil
	}

	var isReadFeedsFiltered: Bool {
		return treeControllerDelegate.isReadFiltered
	}

	var isReadArticlesFiltered: Bool {
		timelineFeed?.hidesReadArticles(placesHidingReadArticles: AppDefaults.placesHidingReadArticles) ?? false
	}

	/// The place that Hide Read Articles applies to now.
	var hideReadArticlesPlace: HideReadArticlesPlace? {
		timelineFeed?.hideReadArticlesPlace
	}

	var timelineDefaultReadFilterType: ReadFilterType {
		return timelineFeed?.defaultReadFilterType ?? .none
	}

	var rootNode: Node {
		return treeController.rootNode
	}

	// At some point we should refactor the current Feed IndexPath out and only use the timeline feed
	private(set) var currentFeedIndexPath: IndexPath?

	var timelineIconImage: IconImage? {
		guard let timelineFeed = timelineFeed else {
			return nil
		}
		return IconImageCache.shared.imageForFeed(timelineFeed)
	}

	private var exceptionArticleFetcher: ArticleFetcher?
	private(set) var timelineFeed: SidebarItem? {
		didSet {
			mainTimelineViewController?.updateNavigationBarTitle(timelineFeed?.nameForDisplay ?? "")
			updateNavigationBarSubtitles(nil)
		}
	}

	private(set) var showFeedNames = ShowFeedName.none
	private(set) var showIcons = false

	var prevFeedIndexPath: IndexPath? {
		guard let indexPath = currentFeedIndexPath else {
			return nil
		}

		let snapshot = mainFeedCollectionViewController.currentSidebarSnapshot

		let prevIndexPath: IndexPath? = {
			if indexPath.row - 1 < 0 {
				for i in (0..<indexPath.section).reversed() {
					let numberOfItems = snapshot.numberOfItems(inSection: snapshot.sectionIdentifiers[i])
					if numberOfItems > 0 {
						return IndexPath(row: numberOfItems - 1, section: i)
					}
				}
				return nil
			} else {
				return IndexPath(row: indexPath.row - 1, section: indexPath.section)
			}
		}()

		return prevIndexPath
	}

	var nextFeedIndexPath: IndexPath? {
		guard let indexPath = currentFeedIndexPath else {
			return nil
		}

		let snapshot = mainFeedCollectionViewController.currentSidebarSnapshot
		let numberOfSections = snapshot.numberOfSections

		let nextIndexPath: IndexPath? = {
			let numberOfItems = snapshot.numberOfItems(inSection: snapshot.sectionIdentifiers[indexPath.section])
			if indexPath.row + 1 >= numberOfItems {
				for i in indexPath.section + 1..<numberOfSections {
					let count = snapshot.numberOfItems(inSection: snapshot.sectionIdentifiers[i])
					if count > 0 {
						return IndexPath(row: 0, section: i)
					}
				}
				return nil
			} else {
				return IndexPath(row: indexPath.row + 1, section: indexPath.section)
			}
		}()

		return nextIndexPath
	}

	var isPrevArticleAvailable: Bool {
		guard let articleRow = currentArticleRow else {
			return false
		}
		return articleRow > 0
	}

	var isNextArticleAvailable: Bool {
		guard let articleRow = currentArticleRow else {
			return false
		}
		return articleRow + 1 < articles.count
	}

	var prevArticle: Article? {
		guard isPrevArticleAvailable, let articleRow = currentArticleRow else {
			return nil
		}
		return articles[articleRow - 1]
	}

	var nextArticle: Article? {
		guard isNextArticleAvailable, let articleRow = currentArticleRow else {
			return nil
		}
		return articles[articleRow + 1]
	}

	var firstUnreadArticleIndexPath: IndexPath? {
		for (row, article) in articles.enumerated() {
			if !article.status.read {
				return IndexPath(row: row, section: 0)
			}
		}
		return nil
	}

	var currentArticle: Article? {
		didSet {
			if let article = currentArticle {
				AppDefaults.selectedArticle = ArticleSpecifier(article: article)
			} else {
				AppDefaults.selectedArticle = nil
			}
		}
	}

	/// False from when the timeline is emptied for a new fetch until that fetch, or a later one, finishes.
	private(set) var didFetchTimelineArticles = false

	private(set) var articles = ArticleArray() {
		didSet {
			articleDictionaryNeedsUpdate = true
		}
	}

	private var articleDictionaryNeedsUpdate = true
	private var _idToArticleDictionary = [String: Article]()
	private var idToArticleDictionary: [String: Article] {
		if articleDictionaryNeedsUpdate {
			rebuildArticleDictionaries()
		}
		return _idToArticleDictionary
	}

	private var currentArticleRow: Int? {
		guard let article = currentArticle else {
			return nil
		}
		return articles.row(for: article)
	}

	var isTimelineUnreadAvailable: Bool {
		return timelineUnreadCount > 0
	}

	var isNextUnreadAvailable: Bool {
		// Return false when the only unread article is the selected article.
		// With nothing selected — e.g. the collapsed timeline — this falls through to "is there any unread at all".
		// <https://github.com/Ranchero-Software/NetNewsWire/issues/5008>
		if AccountManager.shared.unreadCount == 1, let article = currentArticle, !article.status.read {
			return false
		}
		return AccountManager.shared.unreadCount > 0
	}

	var timelineUnreadCount: Int = 0 {
		didSet {
			updateNavigationBarSubtitles(nil)
		}
	}

	private var isTimelineUnreadCountSubtitleShown: Bool {
		timelineFeed != nil && timelineUnreadCount > 0 && AppDefaults.unreadCountDisplay == .count
	}

	private static let minimumTimelineWidth: CGFloat = 280
	private static let maximumTimelineWidth: CGFloat = 440

	private static func clampTimelineWidth(_ width: CGFloat) -> CGFloat {
		if width < minimumTimelineWidth {
			return minimumTimelineWidth
		}
		if width > maximumTimelineWidth {
			return maximumTimelineWidth
		}
		return width
	}

	private static let minimumSidebarWidth: CGFloat = 300
	private static let maximumSidebarWidth: CGFloat = 500

	private static func clampSidebarWidth(_ width: CGFloat) -> CGFloat {
		if width < minimumSidebarWidth {
			return minimumSidebarWidth
		}
		if width > maximumSidebarWidth {
			return maximumSidebarWidth
		}
		return width
	}

	init(rootSplitViewController: RootSplitViewController) {
		self.rootSplitViewController = rootSplitViewController
		self.rootSplitViewController.minimumPrimaryColumnWidth = SceneCoordinator.minimumSidebarWidth
		self.rootSplitViewController.maximumPrimaryColumnWidth = SceneCoordinator.maximumSidebarWidth
		self.rootSplitViewController.minimumSupplementaryColumnWidth = SceneCoordinator.minimumTimelineWidth
		self.rootSplitViewController.maximumSupplementaryColumnWidth = SceneCoordinator.maximumTimelineWidth
		let restoredTimelineWidth: CGFloat
		if let savedTimelineWidth = AppDefaults.timelineWidth {
			restoredTimelineWidth = CGFloat(savedTimelineWidth)
		} else {
			restoredTimelineWidth = 320
		}
		self.rootSplitViewController.preferredSupplementaryColumnWidth = Self.clampTimelineWidth(restoredTimelineWidth)
		if let savedSidebarWidth = AppDefaults.sidebarWidth {
			self.rootSplitViewController.preferredPrimaryColumnWidth = Self.clampSidebarWidth(CGFloat(savedSidebarWidth))
		}
		self.rootSplitViewController.preferredSplitBehavior = .tile

		self.treeController = TreeController(delegate: treeControllerDelegate)

		super.init()

		self.mainFeedCollectionViewController = rootSplitViewController.viewController(for: .primary) as? MainFeedCollectionViewController
		self.mainFeedCollectionViewController.coordinator = self
		updateNavigationBarSubtitles(nil)

		self.mainTimelineViewController = rootSplitViewController.viewController(for: .supplementary) as? MainTimelineViewController
		self.mainTimelineViewController?.coordinator = self

		self.articleViewController = rootSplitViewController.viewController(for: .secondary) as? ArticleViewController
		self.articleViewController?.coordinator = self

		// Without these, the split view would create its own navigation controllers later, and we couldn’t move view controllers out of them.
		for (column, navigationController) in columnNavigationControllers {
			if let viewController = rootSplitViewController.viewController(for: column) {
				navigationController.setViewControllers([viewController], animated: false)
				rootSplitViewController.setViewController(navigationController, for: column)
			}
		}
		self.rootSplitViewController.setViewController(compactNavigationController, for: .compact)

		for sectionNode in treeController.rootNode.childNodes {
			markExpanded(sectionNode)
		}

		NotificationCenter.default.addObserver(self, selector: #selector(unreadCountDidInitialize(_:)), name: .UnreadCountDidInitialize, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(unreadCountDidChange(_:)), name: .UnreadCountDidChange, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(statusesDidChange(_:)), name: .StatusesDidChange, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(containerChildrenDidChange(_:)), name: .ChildrenDidChange, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(displayNameDidChange(_:)), name: .DisplayNameDidChange, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(accountStateDidChange(_:)), name: .AccountStateDidChange, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(userDidAddAccount(_:)), name: .UserDidAddAccount, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(userDidDeleteAccount(_:)), name: .UserDidDeleteAccount, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(userDidAddFeed(_:)), name: .UserDidAddFeed, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(accountDidDownloadArticles(_:)), name: .AccountDidDownloadArticles, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(willEnterForeground(_:)), name: UIApplication.willEnterForegroundNotification, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(importDownloadedTheme(_:)), name: .didEndDownloadingTheme, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(themeDownloadDidFail(_:)), name: .didFailToImportThemeWithError, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(updateNavigationBarSubtitles(_:)), name: .progressInfoDidChange, object: CombinedRefreshProgress.shared)
		NotificationCenter.default.addObserver(self, selector: #selector(handleUnreadCountDisplaySettingDidChange(_:)), name: .unreadCountDisplaySettingDidChange, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(handleTimelineFeedIconsDisplayDidChange(_:)), name: .timelineFeedIconsDisplayDidChange, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(handleSidebarSmartFeedsVisibilityDidChange(_:)), name: .sidebarSmartFeedsVisibilityDidChange, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(handleHideReadArticlesDidChange(_:)), name: .hideReadArticlesDidChange, object: nil)

		NotificationCenter.default.addObserver(forName: UserDefaults.didChangeNotification, object: nil, queue: .main) { [weak self] _ in
			Task { @MainActor in
				self?.userDefaultsDidChange()
			}
		}
	}

	func restoreWindowState(restoreSelection: Bool) {
		Self.logger.debug("SceneCoordinator: restoreWindowState")

		let stateInfo = StateRestorationInfo()

		isRestoringState = true

		if AppDefaults.isFirstRun {
			// Expand top-level items on first run.
			for sectionNode in treeController.rootNode.childNodes {
				markExpanded(sectionNode)
			}
			saveExpandedContainers()
		} else {
			expandedContainers = stateInfo.expandedContainers
		}

		// Ensure the view is loaded so dataSource is initialized before rebuilding
		_ = mainFeedCollectionViewController.view

		rebuildBackingStores(initialLoad: true)

		// You can’t assign the Feeds Read Filter until we’ve built the backing stores at least once or there is nothing
		// for state restoration to work with while we are waiting for the unread counts to initialize.
		treeControllerDelegate.isReadFiltered = stateInfo.hideReadFeeds

		guard restoreSelection else {
			isRestoringState = false
			return
		}

		restoreSelectedSidebarItemAndArticle(stateInfo)
	}

	private func restoreSelectedSidebarItemAndArticle(_ stateInfo: StateRestorationInfo) {
		guard let selectedSidebarItem = stateInfo.selectedSidebarItem else {
			isRestoringState = false
			return
		}

		guard let sidebarItemNode = nodeFor(sidebarItemID: selectedSidebarItem),
			  let indexPath = indexPathFor(sidebarItemNode) else {
			isRestoringState = false
			return
		}
		selectSidebarItem(indexPath: indexPath, animations: []) {
			self.restoreSelectedArticle(stateInfo)
		}
	}

	private func restoreSelectedArticle(_ stateInfo: StateRestorationInfo) {
		defer {
			isRestoringState = false
		}

		guard let articleSpecifier = stateInfo.selectedArticle else {
			return
		}

		let article = articles.article(matching: articleSpecifier) ??
		AccountManager.shared.fetchArticle(accountID: articleSpecifier.accountID,
										   articleID: articleSpecifier.articleID)

		if let article {
			// Disable animation since this function runs only during state restoration on launch.
			UIView.performWithoutAnimation {
				selectArticle(article, isShowingExtractedArticle: stateInfo.isShowingExtractedArticle, articleWindowScrollY: stateInfo.articleWindowScrollY)
			}
		}
	}

	func handle(_ activity: NSUserActivity) {
		guard let activityType = ActivityType(rawValue: activity.activityType) else {
			return
		}

		// Add Feed just presents a sheet — unlike the activities below, it doesn’t navigate,
		// so it must not clear the current selection.
		// <https://github.com/Ranchero-Software/NetNewsWire/issues/4352>
		if activityType == .addFeedIntent {
			showAddFeed()
			return
		}

		selectSidebarItem(indexPath: nil) {
			switch activityType {
			case .selectFeed:
				self.handleSelectFeed(activity.userInfo)
			case .nextUnread:
				self.selectFirstUnreadInAllUnread()
			case .readArticle:
				self.handleReadArticle(activity.userInfo)
			case .restoration, .addFeedIntent:
				break
			}
		}
	}

	func handle(_ response: UNNotificationResponse) {
		let userInfo = response.notification.request.content.userInfo
		handleReadArticle(userInfo)
	}

	func resetFocus() {
		if currentArticle != nil {
			mainTimelineViewController?.focus()
		} else {
			mainFeedCollectionViewController?.focus()
		}
	}

	func selectFirstUnreadInAllUnread() {
		guard SmartFeedsController.shared.isShown(SmartFeedsController.shared.unreadFeed) else {
			return
		}
		markExpanded(SmartFeedsController.shared)
		self.ensureFeedIsAvailableToSelect(SmartFeedsController.shared.unreadFeed) {
			self.selectFeed(SmartFeedsController.shared.unreadFeed) {
				self.selectFirstUnreadArticleInTimeline()
			}
		}
	}

	func showSearch() {
		// Clearing the feed selection would also clear the search results.
		guard !isSearching else {
			revealColumn(.supplementary) { [weak self] in
				self?.mainTimelineViewController?.focusSearch()
			}
			return
		}
		selectSidebarItem(indexPath: nil) {
			self.rootSplitViewController.showColumn(.supplementary)
			DispatchQueue.main.asyncAfter(deadline: .now()) {
				self.mainTimelineViewController!.showSearchAll()
			}
		}
	}

	// MARK: Notifications

	@objc func unreadCountDidInitialize(_ notification: Notification) {
		Self.logger.debug("SceneCoordinator: unreadCountDidInitialize")

		guard notification.object is AccountManager else {
			return
		}

		if isReadFeedsFiltered {
			rebuildBackingStores()
		}
	}

	@objc func unreadCountDidChange(_ note: Notification) {
		// We will handle the filtering of unread feeds in unreadCountDidInitialize after they have all be calculated
		guard AccountManager.shared.areUnreadCountsInitialized else {
			return
		}
		queueRebuildBackingStores()
	}

	@objc func statusesDidChange(_ note: Notification) {
		updateUnreadCount()

		if isTimelineStarredFeed, let statusKey = note.userInfo?[Account.UserInfoKey.statusKey] as? ArticleStatus.Key, statusKey == .starred, let starred = note.userInfo?[Account.UserInfoKey.statusFlag] as? Bool, starred {
			queueFetchAndMergeArticles()
		}
	}

	@objc func containerChildrenDidChange(_ note: Notification) {
		Self.logger.debug("SceneCoordinator: containerChildrenDidChange")
		if timelineFetcherContainsAnyPseudoFeed() || timelineFetcherContainsAnyFolder() {
			fetchAndMergeArticlesAsync(animated: true) {
				self.mainTimelineViewController?.reinitializeArticles(resetScroll: false)
				self.queueRebuildBackingStores()
			}
		} else {
			queueRebuildBackingStores()
		}
	}

	@objc func displayNameDidChange(_ note: Notification) {
		Self.logger.debug("SceneCoordinator: displayNameDidChange")

		if let sidebarItem = note.object as? SidebarItem {
			reconfigureSidebarItem(sidebarItem)
		}
		queueRebuildBackingStores()
	}

	@objc func accountStateDidChange(_ note: Notification) {
		Self.logger.debug("SceneCoordinator: accountStateDidChange")

		if timelineFetcherContainsAnyPseudoFeed() {
			fetchAndMergeArticlesAsync(animated: true) {
				self.mainTimelineViewController?.reinitializeArticles(resetScroll: false)
				self.rebuildBackingStores()
			}
		} else {
			self.rebuildBackingStores()
		}
	}

	@objc func userDidAddAccount(_ note: Notification) {
		Self.logger.debug("SceneCoordinator: userDidAddAccount")

		let expandNewAccount = {
			if let account = note.userInfo?[Account.UserInfoKey.account] as? Account,
				let node = self.treeController.rootNode.childNodeRepresentingObject(account) {
				self.markExpanded(node)
			}
		}

		if timelineFetcherContainsAnyPseudoFeed() {
			fetchAndMergeArticlesAsync(animated: true) {
				self.mainTimelineViewController?.reinitializeArticles(resetScroll: false)
				self.rebuildBackingStores(updateExpandedNodes: expandNewAccount)
			}
		} else {
			self.rebuildBackingStores(updateExpandedNodes: expandNewAccount)
		}
	}

	@objc func userDidDeleteAccount(_ note: Notification) {
		Self.logger.debug("SceneCoordinator: userDidDeleteAccount")

		undoManager?.removeAllActions() // Undo stack may contain actions for the deleted account.

		let cleanupAccount = {
			if let account = note.userInfo?[Account.UserInfoKey.account] as? Account,
				let node = self.treeController.rootNode.childNodeRepresentingObject(account) {
				self.unmarkExpanded(node)
			}
		}

		if timelineFetcherContainsAnyPseudoFeed() {
			fetchAndMergeArticlesAsync(animated: true) {
				self.mainTimelineViewController?.reinitializeArticles(resetScroll: false)
				self.rebuildBackingStores(updateExpandedNodes: cleanupAccount)
			}
		} else {
			self.rebuildBackingStores(updateExpandedNodes: cleanupAccount)
		}
	}

	@objc func userDidAddFeed(_ notification: Notification) {
		guard let feed = notification.userInfo?[UserInfoKey.feed] as? Feed else {
			return
		}

		// Disclosing navigates away from whatever the user was reading, so do it only when
		// nothing is selected — otherwise adding a feed would cost them their place.
		// <https://github.com/Ranchero-Software/NetNewsWire/issues/4352>
		guard timelineFeed == nil else {
			return
		}

		discloseFeed(feed, animations: [.scroll, .navigation])
	}

	func userDefaultsDidChange() {
		sortDirection = AppDefaults.timelineSortDirection
		groupByFeed = AppDefaults.timelineGroupByFeed
	}

	@objc func accountDidDownloadArticles(_ note: Notification) {
		guard let feeds = note.userInfo?[Account.UserInfoKey.feeds] as? Set<Feed> else {
			return
		}

		let shouldFetchAndMergeArticles = timelineFetcherContainsAnyFeed(feeds) || timelineFetcherContainsAnyPseudoFeed()
		if shouldFetchAndMergeArticles {
			queueFetchAndMergeArticles()
		}
	}

	@objc func willEnterForeground(_ note: Notification) {
		// Don’t interfere with any fetch requests that we may have initiated before the app was returned to the foreground.
		// For example if you select Next Unread from the Home Screen Quick actions, you can start a request before we are
		// in the foreground.
		if !fetchRequestQueue.isAnyCurrentRequest {
			queueFetchAndMergeArticles()
		}
		AccountManager.shared.repairStatusesIfNeeded()
	}

	@objc func importDownloadedTheme(_ note: Notification) {
		guard let userInfo = note.userInfo,
			let url = userInfo["url"] as? URL else {
			return
		}

		DispatchQueue.main.async {
			self.importTheme(filename: url.path)
		}
	}

	@objc func themeDownloadDidFail(_ note: Notification) {
		guard let userInfo = note.userInfo,
			  let error = userInfo["error"] as? Error else {
				  return
			  }
		DispatchQueue.main.async {
			self.withFrontmostController { controller in
				let title = NSLocalizedString("Theme Error", comment: "Theme download error")
				controller.presentError(title: title, message: ArticleThemesManager.importErrorMessage(for: error))
			}
		}
	}

	@objc func handleUnreadCountDisplaySettingDidChange(_ notification: Notification) {
		updateNavigationBarSubtitles(nil)
	}

	/// Clears the selection when the selected smart feed is hidden, the same as on Mac.
	@objc func handleHideReadArticlesDidChange(_ notification: Notification) {
		placesHidingReadArticles = AppDefaults.placesHidingReadArticles
	}

	@objc func handleSidebarSmartFeedsVisibilityDidChange(_ notification: Notification) {
		rebuildBackingStores(completion: {
			guard let timelineFeed = self.timelineFeed, let sidebarItemID = timelineFeed.sidebarItemID, SmartFeedsController.shared.find(by: sidebarItemID) != nil, !SmartFeedsController.shared.isShown(timelineFeed) else {
				return
			}
			self.selectSidebarItem(indexPath: nil)
		})
	}

	@objc func handleTimelineFeedIconsDisplayDidChange(_ notification: Notification) {
		updateShowNamesAndIcons()
		// Showing the icon changes the text width, and so the height of every row.
		mainTimelineViewController?.reloadAllCells()
	}

	/// Updates navigation bar subtitles in response to feed selection, unread count changes,
	/// `progressInfoDidChange` notifications, and a timed refresh every
	/// 60s.
	///
	/// Subtitles are handled differently on iPhone and iPad.
	///
	/// `MainFeedViewController`
	/// - When refreshing: Feeds will display "Updating..." on both iPhone and iPad.
	/// - When refreshed: Feeds will display "Updated <#relative_time#>" on both iPhone and iPad.
	///
	/// `MainTimelineViewController`
	/// - Where the unread count for the timeline is > 0 and the Unread Counts setting is Show, this is displayed on both iPhone and iPad.
	/// - If the timeline count is 0, the iPhone follows the same logic as `MainFeedViewController`
	/// - Specific to iPad, if the unread count is 0, the iPad will not display a subtitle. The refresh text
	/// will generally be visible in the sidebar and there’s no need to display it twice.
	///
	/// - Parameter note: Optional `Notification`
	@objc func updateNavigationBarSubtitles(_ note: Notification?) {
		let progressInfo = CombinedRefreshProgress.shared.progressInfo

		if progressInfo.isComplete {
			if let accountLastArticleFetchEndTime = AccountManager.shared.lastRefreshCompletedDate {
				if Date.now > accountLastArticleFetchEndTime.addingTimeInterval(60) {
					let relativeDateTimeFormatter = RelativeDateTimeFormatter()
					relativeDateTimeFormatter.dateTimeStyle = .named
					let refreshed = relativeDateTimeFormatter.localizedString(for: accountLastArticleFetchEndTime, relativeTo: Date())
					let localizedRefreshText = NSLocalizedString("Updated %@", comment: "Updated")
					let refreshText = NSString.localizedStringWithFormat(localizedRefreshText as NSString, refreshed) as String

					// Update Feeds with Updated text
					if #available(iOS 26, *) {
						self.mainFeedCollectionViewController?.navigationItem.subtitle = refreshText
					}

					// If unread count > 0, add unread string to timeline
					if isTimelineUnreadCountSubtitleShown {
						let localizedUnreadCount = NSLocalizedString("%i Unread", comment: "14 Unread")
						let unreadCount = NSString.localizedStringWithFormat(localizedUnreadCount as NSString, timelineUnreadCount) as String
						self.mainTimelineViewController?.updateNavigationBarSubtitle(unreadCount)
					} else {
						// When unread count == 0, iPhone timeline displays Updated Just Now; iPad is blank
						if UIDevice.current.userInterfaceIdiom == .phone {
							self.mainTimelineViewController?.updateNavigationBarSubtitle(refreshText)
						} else {
							self.mainTimelineViewController?.updateNavigationBarSubtitle("")
						}
					}
				} else {
					// Use 'Updated Just Now' while <60s have passed since refresh.
					if #available(iOS 26, *) {
						self.mainFeedCollectionViewController?.navigationItem.subtitle = NSLocalizedString("Updated Just Now", comment: "Updated Just Now")
					}

					// If unread count > 0, add unread string to timeline
					if isTimelineUnreadCountSubtitleShown {
						let localizedUnreadCount = NSLocalizedString("%i Unread", comment: "14 Unread")
						let refreshTextWithUnreadCount = NSString.localizedStringWithFormat(localizedUnreadCount as NSString, timelineUnreadCount) as String
						self.mainTimelineViewController?.updateNavigationBarSubtitle(refreshTextWithUnreadCount)
					} else {
						// When unread count == 0, iPhone timeline displays Updated Just Now; iPad is blank
						if UIDevice.current.userInterfaceIdiom == .phone {
							self.mainTimelineViewController?.updateNavigationBarSubtitle(NSLocalizedString("Updated Just Now", comment: "Updated Just Now"))
						} else {
							self.mainTimelineViewController?.updateNavigationBarSubtitle("")
						}
					}
				}
			} else {
				if #available(iOS 26, *) {
					self.mainFeedCollectionViewController?.navigationItem.subtitle = ""
				}
				// If unread count > 0, add unread string to timeline
				if isTimelineUnreadCountSubtitleShown {
					let localizedUnreadCount = NSLocalizedString("%i Unread", comment: "14 Unread")
					let refreshTextWithUnreadCount = NSString.localizedStringWithFormat(localizedUnreadCount as NSString, timelineUnreadCount) as String
					self.mainTimelineViewController?.updateNavigationBarSubtitle(refreshTextWithUnreadCount)
				} else {
					// When unread count == 0, iPhone timeline displays Updated Just Now; iPad is blank
					if UIDevice.current.userInterfaceIdiom == .phone {
						self.mainTimelineViewController?.updateNavigationBarSubtitle(NSLocalizedString("Updated Just Now", comment: "Updated Just Now"))
					} else {
						self.mainTimelineViewController?.updateNavigationBarSubtitle("")
					}
				}
			}
		} else {
			// Updating in progress, apply to both iPhone and iPad Feeds.
			if #available(iOS 26, *) {
				self.mainFeedCollectionViewController?.navigationItem.subtitle = NSLocalizedString("Updating…", comment: "Updating…")
			}
		}

		scheduleNavigationBarSubtitleUpdate()
	}

	func scheduleNavigationBarSubtitleUpdate() {
		if isNavigationBarSubtitleRefreshScheduled {
			return
		}
		isNavigationBarSubtitleRefreshScheduled = true
		DispatchQueue.main.asyncAfter(deadline: .now() + 60) { [weak self] in
			self?.isNavigationBarSubtitleRefreshScheduled = false
			self?.updateNavigationBarSubtitles(nil)
		}
	}

	// MARK: API

	func didEnterBackground() {
		saveExpandedContainers()
	}

	func timelineDidLayout() {
		saveColumnWidthsQueue.add(self, #selector(saveTimelineWidth))
	}

	@objc private func saveTimelineWidth() {
		guard !rootSplitViewController.isCollapsed, rootSplitViewController.displayMode != .secondaryOnly else {
			return
		}
		// The timeline view extends under the sidebar, so its bounds are wider than the column looks.
		// <https://github.com/Ranchero-Software/NetNewsWire/issues/5401>
		let width = mainTimelineViewController?.view.safeAreaLayoutGuide.layoutFrame.width ?? 0
		guard width > 0 else {
			return
		}
		AppDefaults.timelineWidth = Int(SceneCoordinator.clampTimelineWidth(width))
	}

	func sidebarDidLayout() {
		saveColumnWidthsQueue.add(self, #selector(saveSidebarWidth))
	}

	@objc private func saveSidebarWidth() {
		// The sidebar is only on screen in the "two" display modes. In the others, a layout pass
		// during a hide animation could measure a transient width that the clamp would floor to the minimum.
		let displayMode = rootSplitViewController.displayMode
		let sidebarIsVisible = displayMode == .twoBesideSecondary || displayMode == .twoOverSecondary || displayMode == .twoDisplaceSecondary
		guard !rootSplitViewController.isCollapsed, sidebarIsVisible else {
			return
		}
		let width = mainFeedCollectionViewController?.view.safeAreaLayoutGuide.layoutFrame.width ?? 0
		guard width > 0 else {
			return
		}
		AppDefaults.sidebarWidth = Int(SceneCoordinator.clampSidebarWidth(width))
	}

	func suspend() {
		fetchAndMergeArticlesQueue.performCallsImmediately()
		rebuildBackingStoresQueue.performCallsImmediately()
		fetchRequestQueue.cancelAllRequests()
	}

	func saveExpandedContainers() {
		AppDefaults.expandedContainers = expandedContainers
	}

	func cleanUp(conditional: Bool) {
		Self.logger.debug("SceneCoordinator: cleanUp: conditional \(conditional ? "true" : "false")")
		if isReadFeedsFiltered {
			rebuildBackingStores()
		}
		if AppDefaults.refreshClearsReadArticles || !conditional {
			// Unstarred articles stay in the Starred feed until the user does Clean Up.
			removeArticlesHiddenByFilters(includingUnstarredArticles: !conditional, keepingCurrentArticle: keepsCurrentArticleInTimeline)
		}
	}

	func removeArticlesHiddenByFilters(includingUnstarredArticles: Bool, keepingCurrentArticle: Bool) {
		removeArticles(isTimelineEligible: self.isReadArticlesFiltered || self.isTimelineStarredFeed, keepingCurrentArticle: keepingCurrentArticle) { article in
			if self.isReadArticlesFiltered && article.status.read {
				return true
			}
			return includingUnstarredArticles && self.isTimelineStarredFeed && !article.status.starred
		}
	}

	// Marking one feed read shouldn’t make another feed’s already-read rows disappear.
	func removeArticlesHiddenByReadFilter(among articleKeys: Set<ArticleIdentityKey>, keepingCurrentArticle: Bool) {
		removeArticles(isTimelineEligible: self.isReadArticlesFiltered, keepingCurrentArticle: keepingCurrentArticle) { article in
			article.status.read && articleKeys.contains(ArticleIdentityKey(article))
		}
	}

	// Cleanup dropped the marked articles, so fetching is the only way to get the rows back.
	// The article that was open comes back open, unless another is open now.
	// If a newer fetch supersedes this one, its completion doesn’t run, and the article stays closed.
	func restoreArticlesToTimeline(selecting articleToSelect: Article?, sidebarItemID markedSidebarItemID: SidebarItemIdentifier?) {
		guard isReadArticlesFiltered else {
			return
		}
		guard let articleToSelect, let account = articleToSelect.account, currentArticle == nil, timelineFeed?.sidebarItemID == markedSidebarItemID else {
			queueFetchAndMergeArticles()
			return
		}

		// An already-read article isn’t in the filtered fetch, so fetch it individually.
		let articleFetcher = SingleArticleFetcher(account: account, articleID: articleToSelect.articleID)
		let articleKey = ArticleIdentityKey(articleToSelect)
		fetchAndMergeArticlesAsync(animated: true, including: [articleFetcher]) {
			self.mainTimelineViewController?.reinitializeArticles(resetScroll: false)
			// In a collapsed layout, reopening would push the article view over the timeline.
			guard self.currentArticle == nil, !self.isRootSplitCollapsed, let article = self.articles.first(where: { ArticleIdentityKey($0) == articleKey }) else {
				self.mainTimelineViewController?.restoreSelectionIfNecessary(adjustScroll: false)
				return
			}
			// Restoring isn’t the user opening the article, so it doesn’t mark it read.
			self.selectArticle(article, markingRead: false, changingColumns: false)
		}
	}

	private func removeArticles(isTimelineEligible: @autoclosure @escaping () -> Bool, keepingCurrentArticle: Bool, where shouldRemove: @escaping (Article) -> Bool) {
		let sidebarItemID = timelineFeed?.sidebarItemID

		// A snapshot applied during a UIKit transition gets dropped, so wait it out.
		Task { @MainActor in
			// If the timeline moved on while we waited, it’s not the one the user acted on.
			guard sidebarItemID == self.timelineFeed?.sidebarItemID, isTimelineEligible() else {
				return
			}

			let remainingArticles = self.articles.filter { article in
				!shouldRemove(article) || (keepingCurrentArticle && self.isCurrentArticle(article))
			}
			guard remainingArticles.count != self.articles.count else {
				return
			}
			let oldArticles = self.articles
			self.replaceArticles(with: remainingArticles, animated: true)
			if oldArticles.contains(where: self.isCurrentArticle), !self.articles.contains(where: self.isCurrentArticle) {
				self.selectArticleAfterRemovingCurrentArticle(from: oldArticles)
			}
		}
	}

	/// Selects the next article, so the user keeps a place in the list. The timeline is already showing, so the columns stay as they are.
	private func selectArticleAfterRemovingCurrentArticle(from oldArticles: ArticleArray) {
		guard let currentArticle else {
			return
		}
		// In a collapsed layout, selecting would push the article view over the timeline.
		let nextArticle = isRootSplitCollapsed ? nil : oldArticles.nextArticle(afterRemoved: [ArticleIdentityKey(currentArticle)], in: articles)
		selectArticle(nextArticle, changingColumns: false)
	}

	/// When only the article view is showing — iPhone layout, or full-screen on iPad — the article stays open, and in the timeline, whatever the setting.
	/// During navigation, changing the selection would collide with the push that’s underway.
	private var keepsCurrentArticleInTimeline: Bool {
		if AppDefaults.timelineKeepSelectedArticles || isNavigationDisabled || isRootSplitCollapsed {
			return true
		}
		return rootSplitViewController.displayMode == .secondaryOnly
	}

	private var isTimelineStarredFeed: Bool {
		timelineFeed?.sidebarItemID == SmartFeedsController.shared.starredFeed.sidebarItemID
	}

	private func isCurrentArticle(_ article: Article) -> Bool {
		guard let currentArticle else {
			return false
		}
		return ArticleIdentityKey(article) == ArticleIdentityKey(currentArticle)
	}

	func toggleReadFeedsFilter() {
		Self.logger.debug("SceneCoordinator: toggleReadFeedsFilter")

		let newValue = !isReadFeedsFiltered
		treeControllerDelegate.isReadFiltered = newValue
		AppDefaults.hideReadFeeds = newValue
		rebuildBackingStores()
		mainFeedCollectionViewController?.updateUI()
	}

	func toggleReadArticlesFilter() {
		guard let hideReadArticlesPlace else {
			return
		}
		AppDefaults.toggleHidesReadArticles(in: hideReadArticlesPlace)
	}

	private func hideReadArticlesSettingDidChange(in changedPlaces: Set<HideReadArticlesPlace>) {
		if isSearching, let preSearchPlace = preSearchTimelineFeed?.hideReadArticlesPlace, changedPlaces.contains(preSearchPlace) {
			needsRefreshAfterSearching = true
		}
		if let hideReadArticlesPlace, changedPlaces.contains(hideReadArticlesPlace) {
			// Behind Settings, selecting the next article would mark an unseen article read.
			refreshTimeline(resetScroll: false, keepingCurrentArticle: keepsCurrentArticleInTimeline || isSettingsPresented)
		}
	}

	private var isSettingsPresented: Bool {
		rootSplitViewController.presentedViewController is UIHostingController<SettingsView>
	}

	func nodeFor(sidebarItemID: SidebarItemIdentifier) -> Node? {
		return treeController.rootNode.descendantNode(where: { node in
			if let sidebarItem = node.representedObject as? SidebarItem {
				return sidebarItem.sidebarItemID == sidebarItemID
			} else {
				return false
			}
		})
	}

	func nodeFor(_ indexPath: IndexPath) -> Node? {
		guard let sidebarItemNode = mainFeedCollectionViewController.sidebarItemNode(for: indexPath) else {
			return nil
		}
		return sidebarItemNode.node
	}

	func indexPathFor(_ node: Node) -> IndexPath? {
		let sidebarItemNode = SidebarItemNode(node)
		return mainFeedCollectionViewController.indexPath(for: sidebarItemNode)
	}

	func articleFor(_ articleID: String) -> Article? {
		// Check if it’s the currently displayed article
		if let currentArticle, currentArticle.articleID == articleID {
			return currentArticle
		}
		return idToArticleDictionary[articleID]
	}

	func unreadCountFor(_ node: Node) -> Int {
		// The coordinator supplies the unread count for the currently selected feed
		if node.representedObject === timelineFeed as AnyObject {
			return timelineUnreadCount
		}
		if let unreadCountProvider = node.representedObject as? UnreadCountProvider {
			return unreadCountProvider.unreadCount
		}
		assertionFailure("This method should only be called for nodes that have an UnreadCountProvider as the represented object.")
		return 0
	}

	func refreshTimeline(resetScroll: Bool, keepingCurrentArticle keepsCurrentArticle: Bool) {
		let oldArticles = articles
		fetchAndReplaceArticlesAsync(animated: true, emptyFirst: false, keepingCurrentArticle: keepsCurrentArticle) {
			self.mainTimelineViewController?.reinitializeArticles(resetScroll: resetScroll)
			if !keepsCurrentArticle, !self.articles.contains(where: self.isCurrentArticle) {
				self.selectArticleAfterRemovingCurrentArticle(from: oldArticles)
			}
		}
	}

	func isExpanded(_ containerID: ContainerIdentifier) -> Bool {
		return expandedContainers.contains(containerID)
	}

	func isExpanded(_ containerIdentifiable: ContainerIdentifiable) -> Bool {
		if let containerID = containerIdentifiable.containerID {
			return isExpanded(containerID)
		}
		return false
	}

	func isExpanded(_ node: Node) -> Bool {
		if let containerIdentifiable = node.representedObject as? ContainerIdentifiable {
			return isExpanded(containerIdentifiable)
		}
		return false
	}

	func expand(_ containerID: ContainerIdentifier) {
		Self.logger.debug("SceneCoordinator: expand")

		markExpanded(containerID)
		rebuildBackingStores()
		saveExpandedContainers()
	}

	/// This is a special function that expects the caller to change the disclosure arrow state outside this function.
	/// Failure to do so will get the Sidebar into an invalid state.
	func expand(_ node: Node) {
		guard let containerID = (node.representedObject as? ContainerIdentifiable)?.containerID else {
			return
		}
		lastExpandedContainers.insert(containerID)
		expand(containerID)
	}

	func expandAllSectionsAndFolders() {
		Self.logger.debug("SceneCoordinator: expandAllSectionsAndFolders")

		for sectionNode in treeController.rootNode.childNodes {
			markExpanded(sectionNode)
			for topLevelNode in sectionNode.childNodes {
				if topLevelNode.representedObject is Folder {
					markExpanded(topLevelNode)
				}
			}
		}
		rebuildBackingStores()
		saveExpandedContainers()
	}

	func collapse(_ containerID: ContainerIdentifier) {
		Self.logger.debug("SceneCoordinator: collapse")
		unmarkExpanded(containerID)
		rebuildBackingStores()
		clearTimelineIfNoLongerAvailable()
		saveExpandedContainers()
	}

	/// This is a special function that expects the caller to change the disclosure arrow state outside this function.
	/// Failure to do so will get the Sidebar into an invalid state.
	func collapse(_ node: Node) {
		guard let containerID = (node.representedObject as? ContainerIdentifiable)?.containerID else {
			return
		}
		lastExpandedContainers.remove(containerID)
		collapse(containerID)
	}

	func collapseAllFolders() {
		Self.logger.debug("SceneCoordinator: collapseAllFolders")
		for sectionNode in treeController.rootNode.childNodes {
			for topLevelNode in sectionNode.childNodes {
				if topLevelNode.representedObject is Folder {
					unmarkExpanded(topLevelNode)
				}
			}
		}
		rebuildBackingStores()
		clearTimelineIfNoLongerAvailable()
		saveExpandedContainers()
	}

	func mainFeedIndexPathForCurrentTimeline() -> IndexPath? {
		guard let node = treeController.rootNode.descendantNodeRepresentingObject(timelineFeed as AnyObject) else {
			return nil
		}
		return indexPathFor(node)
	}

	func selectFeed(_ sidebarItem: SidebarItem?, animations: Animations = [], deselectArticle: Bool = true, completion: (() -> Void)? = nil) {
		let indexPath: IndexPath? = {
			if let sidebarItem, let indexPath = indexPathFor(sidebarItem as AnyObject) {
				return indexPath
			} else {
				return nil
			}
		}()
		selectSidebarItem(indexPath: indexPath, animations: animations, deselectArticle: deselectArticle, completion: completion)
		updateNavigationBarSubtitles(nil)
	}

	func selectSidebarItem(indexPath: IndexPath?, animations: Animations = [], deselectArticle: Bool = true, completion: (() -> Void)? = nil) {
		Self.logger.debug("SceneCoordinator: selectSidebarItem")

		// Compare by feed identity, not indexPath — indexPath can change when feeds are added/removed
		var tappedFeed: AnyObject?
		if let indexPath {
			tappedFeed = nodeFor(indexPath)?.representedObject as AnyObject?
		}
		guard tappedFeed !== timelineFeed as AnyObject? else {
			// Same feed — just make sure the timeline is showing.
			if indexPath != nil {
				rootSplitViewController.showColumn(.supplementary)
			}
			completion?()
			return
		}

		currentFeedIndexPath = indexPath
		mainFeedCollectionViewController.updateFeedSelection(animations: animations)

		if deselectArticle {
			selectArticle(nil)
		}

		if let ip = indexPath, let node = nodeFor(ip), let sidebarItem = node.representedObject as? SidebarItem {

			self.activityManager.selecting(sidebarItem: sidebarItem)
			self.rootSplitViewController.showColumn(.supplementary)
			setTimelineFeed(sidebarItem, animated: false) {
				if self.isReadFeedsFiltered {
					self.rebuildBackingStores()
				}
				AppDefaults.selectedSidebarItem = sidebarItem.sidebarItemID
				completion?()
			}

		} else {

			setTimelineFeed(nil, animated: false) {
				if self.isReadFeedsFiltered {
					self.rebuildBackingStores()
				}
				self.activityManager.invalidateSelecting()
				self.rootSplitViewController.showColumn(.primary)
				AppDefaults.selectedSidebarItem = nil
				completion?()
			}

		}
		updateNavigationBarSubtitles(nil)
	}

	func selectPrevFeed() {
		if let indexPath = prevFeedIndexPath {
			selectSidebarItem(indexPath: indexPath, animations: [.navigation, .scroll])
		}
	}

	func selectNextFeed() {
		if let indexPath = nextFeedIndexPath {
			selectSidebarItem(indexPath: indexPath, animations: [.navigation, .scroll])
		}
	}

	func selectTodayFeed(completion: (() -> Void)? = nil) {
		selectSmartFeed(SmartFeedsController.shared.todayFeed, completion: completion)
	}

	func selectAllUnreadFeed(completion: (() -> Void)? = nil) {
		selectSmartFeed(SmartFeedsController.shared.unreadFeed, completion: completion)
	}

	func selectStarredFeed(completion: (() -> Void)? = nil) {
		selectSmartFeed(SmartFeedsController.shared.starredFeed, completion: completion)
	}

	/// Does nothing when the smart feed is hidden, since it isn’t in the sidebar to select.
	private func selectSmartFeed(_ smartFeed: SidebarItem, completion: (() -> Void)?) {
		guard SmartFeedsController.shared.isShown(smartFeed) else {
			return
		}
		// Ending a search restores the feed from before the search, so end it before selecting.
		hideSearch {
			self.markExpanded(SmartFeedsController.shared)
			self.ensureFeedIsAvailableToSelect(smartFeed) {
				self.selectFeed(smartFeed, animations: [.navigation, .scroll], completion: completion)
			}
		}
	}

	func selectArticle(_ article: Article?, animations: Animations = [], markingRead: Bool = true, changingColumns: Bool = true, isShowingExtractedArticle: Bool? = nil, articleWindowScrollY: Int? = nil) {
		guard article != currentArticle || isReselectingHiddenArticle(article) else {
			return
		}
		if article == currentArticle {
			reportReselectedHiddenArticle(article)
		}

		currentArticle = article
		activityManager.reading(feed: timelineFeed, article: article)

		if article == nil {
			articleViewController?.article = nil
			if changingColumns {
				rootSplitViewController.showColumn(.supplementary)
			}
			mainTimelineViewController?.updateArticleSelection(animations: animations)
			return
		}

		if changingColumns {
			rootSplitViewController.showColumn(.secondary)
		}

		// Mark article as read before navigating to it, so the read status does not flash unread/read on display
		if markingRead, AppDefaults.markReadBehavior != .manual, let article {
			markArticles(Set([article]), statusKey: .read, flag: true)
		}

		mainTimelineViewController?.updateArticleSelection(animations: animations)
		articleViewController?.article = article
		if let isShowingExtractedArticle = isShowingExtractedArticle, let articleWindowScrollY = articleWindowScrollY {
			articleViewController?.restoreScrollPosition = (isShowingExtractedArticle, articleWindowScrollY)
		}
	}

	/// Clears the article the user navigated back from, unless another article was selected during the transition.
	/// <https://github.com/Ranchero-Software/NetNewsWire/issues/5417>
	func didReturnToTimeline(from previousArticle: Article?) {
		guard UIApplication.shared.applicationState != .background, !isRestoringState else {
			return
		}
		guard compactNavigationController.topViewController === mainTimelineViewController else {
			return
		}
		guard currentArticle?.articleID == previousArticle?.articleID, currentArticle?.accountID == previousArticle?.accountID else {
			return
		}

		selectArticle(nil, animations: [.scroll, .select, .navigation], changingColumns: false)

		// Restore any bars hidden by the article view.
		showStatusBar()
		mainTimelineViewController?.navigationController?.setNavigationBarHidden(false, animated: true)
		mainTimelineViewController?.navigationController?.setToolbarHidden(false, animated: true)
	}

	/// Clears the feed the user navigated back from, unless another feed was selected during the transition.
	/// <https://github.com/Ranchero-Software/NetNewsWire/issues/5417>
	func didReturnToFeeds(from previousSidebarItemID: SidebarItemIdentifier?) {
		guard UIApplication.shared.applicationState != .background, !isRestoringState else {
			return
		}
		guard compactNavigationController.topViewController === mainFeedCollectionViewController else {
			return
		}
		guard selectedSidebarItemID == previousSidebarItemID else {
			return
		}

		activityManager.invalidateCurrentActivities()
		// The article is still selected when going back past the timeline. Clear it without showing the timeline.
		selectArticle(nil, changingColumns: false)
		selectFeed(nil, animations: [.scroll, .select, .navigation])
	}

	/// Selecting the current article while the article view isn’t showing should show it again.
	/// <https://github.com/Ranchero-Software/NetNewsWire/issues/5516>
	private func isReselectingHiddenArticle(_ article: Article?) -> Bool {
		article != nil && isRootSplitCollapsed && !isArticleViewControllerShowing
	}

	/// The current article should have been cleared on returning to the timeline, so log the state for diagnosis.
	/// <https://github.com/Ranchero-Software/NetNewsWire/issues/5516>
	private func reportReselectedHiddenArticle(_ article: Article?, fileName: String = #fileID, functionName: String = #function, lineNumber: Int = #line) {
		guard let article else {
			return
		}

		let selectedItemCount = mainTimelineViewController?.collectionView?.indexPathsForSelectedItems?.count ?? 0
		let navigationStackDepth = mainTimelineViewController?.navigationController?.viewControllers.count ?? 0
		let message = """
		Reselected the current article while the article view was hidden. Showing it again.
		Article: \(article.title ?? "(no title)") [\(article.articleID)]
		Feed: \(article.feed?.nameForDisplay ?? "(unknown)")
		Timeline: \(timelineFeed?.nameForDisplay ?? "(none)")
		isRestoringState: \(isRestoringState)
		isNavigationDisabled: \(isNavigationDisabled)
		Navigation stack depth: \(navigationStackDepth)
		Selected item count: \(selectedItemCount)
		"""
		let userInfo = ErrorLogUserInfoKey.userInfo(sourceName: "Timeline", sourceID: 102, operation: "Selecting article", errorMessage: message, fileName: fileName, functionName: functionName, lineNumber: lineNumber)
		NotificationCenter.default.post(name: .appDidEncounterError, object: nil, userInfo: userInfo)
	}

	func beginSearching() {
		isSearching = true
		needsRefreshAfterSearching = false
		preSearchTimelineFeed = timelineFeed
		savedSearchArticles = articles
		savedSearchArticleIDs = Set(articles.map { $0.articleID })
		setTimelineFeed(nil, animated: true)
		selectArticle(nil)
	}

	func endSearching() {
		// Cleared first, so the restored timeline’s footer sees that searching has ended.
		isSearching = false
		if let oldTimelineFeed = preSearchTimelineFeed {
			emptyTheTimeline()
			timelineFeed = oldTimelineFeed
			mainTimelineViewController?.reinitializeArticles(resetScroll: true)
			didFetchTimelineArticles = true
			replaceArticles(with: savedSearchArticles!, animated: true)
		} else {
			setTimelineFeed(nil, animated: true)
		}

		lastSearchString = ""
		lastSearchScope = nil
		preSearchTimelineFeed = nil
		savedSearchArticleIDs = nil
		savedSearchArticles = nil
		selectArticle(nil)
		if needsRefreshAfterSearching {
			needsRefreshAfterSearching = false
			refreshTimeline(resetScroll: false, keepingCurrentArticle: keepsCurrentArticleInTimeline)
		}
		mainTimelineViewController?.focus()
	}

	func searchArticles(_ searchString: String, _ searchScope: SearchScope) {

		guard isSearching else {
			return
		}

		if searchString.count < 3 {
			setTimelineFeed(nil, animated: true)
			return
		}

		if searchString != lastSearchString || searchScope != lastSearchScope {

			switch searchScope {
			case .global:
				setTimelineFeed(SmartFeed(delegate: SearchFeedDelegate(searchString: searchString)), animated: true)
			case .timeline:
				setTimelineFeed(SmartFeed(delegate: SearchTimelineFeedDelegate(searchString: searchString, articleIDs: savedSearchArticleIDs!)), animated: true)
			}

			lastSearchString = searchString
			lastSearchScope = searchScope
		}

	}

	func findPrevArticle(_ article: Article) -> Article? {
		guard let index = articles.row(for: article), index > 0 else {
			return nil
		}
		return articles[index - 1]
	}

	func findNextArticle(_ article: Article) -> Article? {
		guard let index = articles.row(for: article), index + 1 != articles.count else {
			return nil
		}
		return articles[index + 1]
	}

	func selectPrevArticle() {
		if let article = prevArticle {
			selectArticle(article, animations: [.navigation, .scroll])
		}
	}

	func selectNextArticle() {
		if let article = nextArticle {
			selectArticle(article, animations: [.navigation, .scroll])
		}
	}

	func selectPrevUnread() {

		// This should never happen, but I don’t want to risk throwing us
		// into an infinite loop searching for an unread that isn’t there.
		if AccountManager.shared.unreadCount < 1 {
			return
		}

		if selectPrevUnreadArticleInTimeline() {
			return
		}

		// Disable navigation only while hopping to another feed, so the intermediate
		// timeline isn’t pushed. Selecting within the current timeline must be able to
		// push the article view controller.
		isNavigationDisabled = true
		defer {
			isNavigationDisabled = false
		}

		selectPrevUnreadFeedFetcher()
		selectPrevUnreadArticleInTimeline()
	}

	func selectNextUnread() {

		// Flush coalesced unread-count updates so folder counts are current.
		CoalescingQueue.standard.performCallsImmediately()

		// This should never happen, but I don’t want to risk throwing us
		// into an infinite loop searching for an unread that isn’t there.
		if AccountManager.shared.unreadCount < 1 {
			return
		}

		if selectNextUnreadArticleInTimeline() {
			return
		}

		// Disable navigation only while hopping to another feed, so the intermediate
		// timeline isn’t pushed. Selecting within the current timeline must be able to
		// push the article view controller.
		isNavigationDisabled = true
		defer {
			isNavigationDisabled = false
		}

		if self.isSearching {
			self.mainTimelineViewController?.hideSearch()
		}

		selectNextUnreadFeed {
			// The supplementary push from selectSidebarItem may still be animating when
			// this completion fires — the async data fetch can outrun the push animation
			// in compact mode. Wait for the in-flight transition before pushing the
			// article view controller, or UIKit aborts with NSInternalInconsistencyException
			// from -[UINavigationController pushViewController:transition:forceImmediate:].
			if let coordinator = self.mainTimelineViewController?.navigationController?.transitionCoordinator {
				coordinator.animate(alongsideTransition: nil) { _ in
					self.selectNextUnreadArticleInTimeline()
				}
			} else {
				self.selectNextUnreadArticleInTimeline()
			}
		}
	}

	func scrollOrGoToNextUnread() {
		if articleViewController?.canScrollDown() ?? false {
			articleViewController?.scrollPageDown()
		} else {
			selectNextUnread()
		}
	}

	func scrollUp() {
		if articleViewController?.canScrollUp() ?? false {
			articleViewController?.scrollPageUp()
		}
	}

	func markAllAsRead(_ articles: [Article], completion: (() -> Void)? = nil) {
		markArticlesWithUndo(articles, statusKey: .read, flag: true, completion: completion)
	}

	// The marked articles are in the timeline. Remove them. Undo brings them back.
	func markAllAsReadInTimeline(_ articlesToMark: [Article], completion: (() -> Void)? = nil) {
		let articleKeys = articlesToMark.articleIdentityKeys()
		// Decided once, so removal and undo agree.
		let keepsCurrentArticle = keepsCurrentArticleInTimeline
		// An open article that isn’t removed gives undo nothing to reopen.
		let markedCurrentArticle: Article? = if let currentArticle, !keepsCurrentArticle, articleKeys.contains(ArticleIdentityKey(currentArticle)) {
			currentArticle
		} else {
			nil
		}
		let markedSidebarItemID = timelineFeed?.sidebarItemID

		markArticlesWithUndo(articlesToMark, statusKey: .read, flag: true, completion: completion) { [weak self] markedAsRead in
			if markedAsRead {
				self?.removeArticlesHiddenByReadFilter(among: articleKeys, keepingCurrentArticle: keepsCurrentArticle)
			} else {
				self?.restoreArticlesToTimeline(selecting: markedCurrentArticle, sidebarItemID: markedSidebarItemID)
			}
		}
	}

	// From the sidebar: clean up only when the marked item is the one the timeline is showing.
	func markAllAsRead(_ articlesToMark: [Article], in sidebarItem: SidebarItem, completion: (() -> Void)? = nil) {
		if sidebarItem.sidebarItemID == timelineFeed?.sidebarItemID {
			markAllAsReadInTimeline(articlesToMark, completion: completion)
		} else {
			markAllAsRead(articlesToMark, completion: completion)
		}
	}

	func markAsReadAndShowSidebar(_ articlesToMark: [Article], completion: (() -> Void)? = nil) {
		markAllAsReadInTimeline(articlesToMark) {
			self.rootSplitViewController.preferredDisplayMode = .twoBesideSecondary
			self.rootSplitViewController.showColumn(.primary, bypassDisplayModeRestriction: true)
			completion?()
		}
	}

	func canMarkAboveAsRead(for article: Article) -> Bool {
		let articlesAboveArray = articles.articlesAbove(article: article)
		return articlesAboveArray.canMarkAllAsRead()
	}

	func markAboveAsRead() {
		guard let currentArticle = currentArticle else {
			return
		}

		markAboveAsRead(currentArticle)
	}

	func markAboveAsRead(_ article: Article) {
		let articlesAboveArray = articles.articlesAbove(article: article)
		markAllAsReadInTimeline(articlesAboveArray)
	}

	func canMarkBelowAsRead(for article: Article) -> Bool {
		let articleBelowArray = articles.articlesBelow(article: article)
		return articleBelowArray.canMarkAllAsRead()
	}

	func markBelowAsRead() {
		guard let currentArticle = currentArticle else {
			return
		}

		markBelowAsRead(currentArticle)
	}

	func markBelowAsRead(_ article: Article) {
		let articleBelowArray = articles.articlesBelow(article: article)
		markAllAsReadInTimeline(articleBelowArray)
	}

	func markAsReadForCurrentArticle() {
		if let article = currentArticle {
			markArticlesWithUndo([article], statusKey: .read, flag: true)
		}
	}

	func markAsUnreadForCurrentArticle() {
		if let article = currentArticle {
			markArticlesWithUndo([article], statusKey: .read, flag: false)
		}
	}

	func toggleReadForCurrentArticle() {
		if let article = currentArticle {
			toggleRead(article)
		}
	}

	var isShowingReaderView: Bool {
		articleViewController?.currentState?.isShowingExtractedArticle ?? false
	}

	func toggleReaderViewForCurrentArticle() {
		guard currentArticle != nil else {
			return
		}
		articleViewController?.toggleArticleExtractor(self)
	}

	func toggleRead(_ article: Article) {
		guard !article.status.read || article.isAvailableToMarkUnread else {
			return
		}
		markArticlesWithUndo([article], statusKey: .read, flag: !article.status.read)
	}

	func toggleStarredForCurrentArticle() {
		if let article = currentArticle {
			toggleStar(article)
		}
	}

	func toggleStar(_ article: Article) {
		markArticlesWithUndo([article], statusKey: .starred, flag: !article.status.starred)
	}

	func timelineFeedIsEqualTo(_ feed: Feed) -> Bool {
		guard let timelineFeed = timelineFeed as? Feed else {
			return false
		}

		return timelineFeed == feed
	}

	func discloseFeed(_ feed: Feed, initialLoad: Bool = false, animations: Animations = [], completion: (() -> Void)? = nil) {
		Self.logger.debug("SceneCoordinator: discloseFeed")

		if isSearching {
			mainTimelineViewController?.hideSearch()
		}

		guard let account = feed.account else {
			completion?()
			return
		}

		let parentFolder = account.sortedFolders?.first(where: { $0.objectIsChild(feed) })

		markExpanded(account)
		if let parentFolder = parentFolder {
			markExpanded(parentFolder)
		}

		if let feedSidebarItemID = feed.sidebarItemID {
			self.treeControllerDelegate.addFilterException(feedSidebarItemID)
		}
		if let parentFolderSidebarItemID = parentFolder?.sidebarItemID {
			self.treeControllerDelegate.addFilterException(parentFolderSidebarItemID)
		}

		rebuildBackingStores(initialLoad: initialLoad, completion: {
			self.selectFeed(nil) {
				// Deselecting rebuilds the sidebar, which can hide the feed when
				// read feeds are filtered — put it back right before selecting it.
				let ensureAndSelect: @MainActor () -> Void = {
					if self.isReadFeedsFiltered {
						self.ensureFeedIsAvailableToSelect(feed) {
							self.selectFeed(feed, animations: animations, completion: completion)
						}
					} else {
						self.selectFeed(feed, animations: animations, completion: completion)
					}
				}
				if self.rootSplitViewController.traitCollection.horizontalSizeClass == .compact {
					DispatchQueue.main.asyncAfter(deadline: .now() + 1, execute: ensureAndSelect)
				} else {
					ensureAndSelect()
				}
			}
		})
	}

	func showStatusBar() {
		prefersStatusBarHidden = false
		UIView.animate(withDuration: 0.15) {
			self.rootSplitViewController.setNeedsStatusBarAppearanceUpdate()
		}
	}

	func hideStatusBar() {
		prefersStatusBarHidden = true
		UIView.animate(withDuration: 0.15) {
			self.rootSplitViewController.setNeedsStatusBarAppearanceUpdate()
		}
	}

	func showSettings() {
		let settingsView = SettingsView(presentingParentController: rootSplitViewController)
		let hostingController = UIHostingController(rootView: settingsView)
		hostingController.modalPresentationStyle = .formSheet
		rootSplitViewController.present(hostingController, animated: true)
	}

	func showCurrentActivity() {
		let hostingController = UIHostingController(rootView: NavigationStack { CurrentActivityView() })
		if let sheet = hostingController.sheetPresentationController {
			sheet.detents = [.medium(), .large()]
			sheet.prefersGrabberVisible = true
		}
		rootSplitViewController.present(hostingController, animated: true)
	}

	func showAccountInspector(for account: Account) {
		let hostingController = UIHostingController(rootView: NavigationStack { AccountInspectorView(account: account, isModal: true) })
		hostingController.modalPresentationStyle = .formSheet
		hostingController.preferredContentSize = UIViewController.formSheetSize
		rootSplitViewController.present(hostingController, animated: true)
	}

	func showNotificationInspector(for account: Account) {
		let hostingController = UIHostingController(rootView: AccountNotificationInspectorView(account: account))
		hostingController.modalPresentationStyle = .formSheet
		rootSplitViewController.present(hostingController, animated: true)
	}

	func showFeedInspector() {
		guard let feed = timelineFeed as? Feed ?? currentArticle?.feed else {
			return
		}
		// Ending a search clears the current article, so the feed has to be found first.
		hideSearch {
			self.showFeedInspector(for: feed)
		}
	}

	func showFeedInspector(for feed: Feed) {
		let feedInspectorNavController =
			UIStoryboard.inspector.instantiateViewController(identifier: "FeedInspectorNavigationViewController") as! UINavigationController
		let feedInspectorController = feedInspectorNavController.topViewController as! FeedInspectorViewController
		feedInspectorNavController.modalPresentationStyle = .formSheet
		feedInspectorNavController.preferredContentSize = FeedInspectorViewController.preferredContentSizeForFormSheetDisplay
		feedInspectorController.feed = feed
		rootSplitViewController.present(feedInspectorNavController, animated: true)
	}

	func showAddFeed(initialFeed: String? = nil, initialFeedName: String? = nil) {

		// The sheet appears over the current screen, so the feed and article selection stay as they are.
		// <https://github.com/Ranchero-Software/NetNewsWire/issues/4352>

		let addFeedView = AddFeedView(initialFeed: initialFeed, initialFeedName: initialFeedName)
		let hostingController = UIHostingController(rootView: addFeedView)
		hostingController.modalPresentationStyle = .formSheet
		hostingController.preferredContentSize = UIViewController.formSheetSize

		hideSearch {
			self.rootSplitViewController.present(hostingController, animated: true)
		}
	}

	func showAddFolder() {
		let hostingController = UIHostingController(rootView: AddFolderView())
		hostingController.modalPresentationStyle = .formSheet
		hostingController.preferredContentSize = UIViewController.formSheetSize
		hideSearch {
			self.mainFeedCollectionViewController.present(hostingController, animated: true)
		}
	}

	/// Ends any active search, then calls `completion`.
	/// Use this before presenting a sheet, because presenting over an active nav-bar-hosted search bar crashes inside UIKit.
	private func hideSearch(completion: @escaping () -> Void) {
		guard let mainTimelineViewController else {
			completion()
			return
		}
		mainTimelineViewController.hideSearch(completion: completion)
	}

	func showFullScreenImage(image: UIImage, imageTitle: String?, transition: ImageTransition) {
		let imageVC = UIStoryboard.main.instantiateController(ofType: ImageViewController.self)
		imageVC.image = image
		imageVC.imageTitle = imageTitle
		imageVC.transition = transition
		let navController = UINavigationController(rootViewController: imageVC)
		navController.modalPresentationStyle = .currentContext
		navController.transitioningDelegate = transition
		rootSplitViewController.present(navController, animated: true)
	}

	func homePageURLForFeed(_ indexPath: IndexPath) -> URL? {
		guard let node = nodeFor(indexPath),
			let feed = node.representedObject as? Feed,
			let homePageURL = feed.homePageURL,
			let url = URL(string: homePageURL) else {
				return nil
		}
		return url
	}

	func showBrowserForCurrentFeed() {
		if let ip = currentFeedIndexPath, let url = homePageURLForFeed(ip) {
			UIApplication.shared.open(url, options: [:])
		}
	}

	func showBrowserForArticle(_ article: Article) {
		guard let url = article.preferredURL else {
			return
		}
		UIApplication.shared.open(url, options: [:])
	}

	func showBrowserForCurrentArticle() {
		guard let url = currentArticle?.preferredURL else {
			return
		}
		UIApplication.shared.open(url, options: [:])
	}

	/// Opens the current article where the Open Links in NetNewsWire setting says,
	/// or the other way when `invertingBrowserPreference` is true.
	func openCurrentArticleLink(invertingBrowserPreference: Bool = false) {
		if AppDefaults.useSystemBrowser != invertingBrowserPreference {
			showBrowserForCurrentArticle()
		} else {
			articleViewController?.openInSafariViewController()
		}
	}

	func findInArticle() {
		articleViewController?.find(nil)
	}

	func findNextInArticle() {
		articleViewController?.findNext(nil)
	}

	func findPreviousInArticle() {
		articleViewController?.findPrevious(nil)
	}

	func showInAppBrowser() {
		if currentArticle != nil {
			articleViewController?.openInAppBrowser()
		} else {
			mainFeedCollectionViewController.openInAppBrowser()
		}
	}

	func beganBrowsing(url: URL) {
		activityManager.browsing(url: url)
	}

	func endedBrowsing() {
		activityManager.invalidateBrowsing()
	}

	func navigateToFeeds() {
		revealColumn(.primary) { [weak self] in
			self?.mainFeedCollectionViewController?.focus()
		}
	}

	func navigateToTimeline() {
		// Only auto-select the first article in three-pane mode, where it populates the
		// detail pane without hiding the timeline.
		let displayMode = rootSplitViewController.displayMode
		let isThreePane = !isRootSplitCollapsed && displayMode != .oneBesideSecondary && displayMode != .secondaryOnly
		if isThreePane && currentArticle == nil && articles.count > 0 {
			selectArticle(articles[0])
		}
		revealColumn(.supplementary) { [weak self] in
			self?.mainTimelineViewController?.focus()
		}
	}

	func navigateToDetail() {
		// If nothing is selected, open the first article so right-arrow reveals the detail even in
		// collapsed and two-pane layouts. selectArticle reveals/pushes the detail column itself.
		if currentArticle == nil {
			guard articles.count > 0 else {
				return
			}
			selectArticle(articles[0])
		}
		revealColumn(.secondary) { [weak self] in
			self?.articleViewController?.focus()
		}
	}

	// Widget deep links have no account ID, so a nil accountID matches any account.
	func selectArticleInCurrentFeed(_ articleID: String, accountID: String?, isShowingExtractedArticle: Bool? = nil, articleWindowScrollY: Int? = nil) {
		if let article = self.articles.first(where: { $0.articleID == articleID && (accountID == nil || $0.accountID == accountID) }) {
			self.selectArticle(article, isShowingExtractedArticle: isShowingExtractedArticle, articleWindowScrollY: articleWindowScrollY)
		}
	}

	func importTheme(filename: String) {
		withFrontmostController { controller in
			do {
				try ArticleThemeImporter.importTheme(controller: controller, url: URL(fileURLWithPath: filename))
			} catch {
				NotificationCenter.default.post(name: .didFailToImportThemeWithError, object: nil, userInfo: ["error": error])
			}
		}
	}

	/// This will dismiss the foremost view controller if the user
	/// has launched from an external action (i.e., a widget tap, or
	/// selecting an article via a notification).
	///
	/// The dismiss is only applicable if the view controller is a
	/// `SFSafariViewController` or Settings,
	/// otherwise, this function does nothing.
	func dismissIfLaunchingFromExternalAction() {
		guard let presentedController = mainFeedCollectionViewController.presentedViewController else {
			return
		}

		if presentedController.isKind(of: SFSafariViewController.self) {
			presentedController.dismiss(animated: true, completion: nil)
		}
		guard presentedController is UIHostingController<SettingsView> else {
			return
		}
		presentedController.dismiss(animated: true, completion: nil)
	}

}

// MARK: Compact Navigation

extension SceneCoordinator {

	/// Shows the column by pushing or popping in the compact navigation controller.
	func showCompactColumn(_ column: UISplitViewController.Column) {
		// Pushing during a transition can trigger a UIKit assertion.
		if let transitionCoordinator = compactNavigationController.transitionCoordinator {
			pendingCompactColumn = column
			transitionCoordinator.animate(alongsideTransition: nil) { _ in
				// Only the first completion finds a pending column, so the stack changes just once.
				guard let pendingColumn = self.pendingCompactColumn else {
					return
				}
				self.pendingCompactColumn = nil
				self.setCompactStack(topColumn: pendingColumn, animated: true)
			}
		} else {
			pendingCompactColumn = nil
			setCompactStack(topColumn: column, animated: UIView.areAnimationsEnabled)
		}
	}

	private func setCompactStack(topColumn: UISplitViewController.Column, animated: Bool) {
		guard isUsingCompactNavigation else {
			return
		}
		let viewControllers = compactViewControllers(topColumn: topColumn)
		if compactNavigationController.viewControllers != viewControllers {
			compactNavigationController.setViewControllers(viewControllers, animated: animated)
		}
	}

	private func compactViewControllers(topColumn: UISplitViewController.Column) -> [UIViewController] {
		let viewControllers: [UIViewController?] = switch topColumn {
		case .secondary:
			[mainFeedCollectionViewController, mainTimelineViewController, articleViewController]
		case .supplementary:
			[mainFeedCollectionViewController, mainTimelineViewController]
		default:
			[mainFeedCollectionViewController]
		}
		return viewControllers.compactMap { $0 }
	}

	/// The column to show on collapsing.
	private var topColumnForSelection: UISplitViewController.Column {
		if currentArticle != nil {
			return .secondary
		}
		if currentFeedIndexPath != nil || isSearching {
			return .supplementary
		}
		return .primary
	}

	// A view controller must leave one navigation controller before joining another.
	private func moveViewControllersToCompact() {
		guard !isUsingCompactNavigation else {
			return
		}
		mainTimelineViewController?.preserveScrollPosition(alongside: rootSplitViewController.transitionCoordinator)

		for navigationController in columnNavigationControllers.values {
			navigationController.setViewControllers([], animated: false)
		}
		compactNavigationController.setViewControllers(compactViewControllers(topColumn: topColumnForSelection), animated: false)
	}

	private func moveViewControllersToColumns() {
		guard isUsingCompactNavigation else {
			return
		}
		mainTimelineViewController?.preserveScrollPosition(alongside: rootSplitViewController.transitionCoordinator)

		compactNavigationController.setViewControllers([], animated: false)
		// A full-screen article may have left the bar hidden.
		compactNavigationController.setNavigationBarHidden(false, animated: false)

		let viewControllers: [UISplitViewController.Column: UIViewController?] = [
			.primary: mainFeedCollectionViewController,
			.supplementary: mainTimelineViewController,
			.secondary: articleViewController
		]
		for (column, viewController) in viewControllers {
			if let viewController {
				columnNavigationControllers[column]?.setViewControllers([viewController], animated: false)
			}
		}
	}

	/// Moving a view controller to another navigation controller can lose first responder status.
	private func restoreFocusAfterMoving() {
		// Don’t take the keyboard from the search field or a sheet.
		guard !isSearching, rootSplitViewController.presentedViewController == nil else {
			return
		}
		if isUsingCompactNavigation {
			compactNavigationController.topViewController?.becomeFirstResponder()
		} else {
			resetFocus()
		}
	}

}

// MARK: UISplitViewControllerDelegate

extension SceneCoordinator: UISplitViewControllerDelegate {

	// UIKit asks this before collapsing.
	func splitViewController(_ svc: UISplitViewController, topColumnForCollapsingToProposedTopColumn proposedTopColumn: UISplitViewController.Column) -> UISplitViewController.Column {
		moveViewControllersToCompact()
		return .compact
	}

	// UIKit asks this before expanding.
	func splitViewController(_ svc: UISplitViewController, displayModeForExpandingToProposedDisplayMode proposedDisplayMode: UISplitViewController.DisplayMode) -> UISplitViewController.DisplayMode {
		moveViewControllersToColumns()
		return proposedDisplayMode
	}

	func splitViewController(_ svc: UISplitViewController, willChangeTo displayMode: UISplitViewController.DisplayMode) {
		// Save only user-initiated changes. UIKit also changes the display mode during
		// rotation, window resizes, and background snapshots, and those must not be saved.
		// <https://github.com/Ranchero-Software/NetNewsWire/issues/5524>
		// <https://github.com/Ranchero-Software/NetNewsWire/issues/5602>
		let isSceneActive = svc.view.window?.windowScene?.activationState == .foregroundActive
		if isSceneActive && !svc.isCollapsed && !rootSplitViewController.isSizeChanging {
			AppDefaults.splitViewPreferredDisplayMode = displayMode.rawValue
		}
		mainTimelineViewController?.updateToolbarProgressView(for: displayMode)
		mainTimelineViewController?.preserveScrollPosition(alongside: svc.transitionCoordinator)
	}

	func splitViewControllerDidCollapse(_ svc: UISplitViewController) {
		moveViewControllersToCompact()
		mainFeedCollectionViewController?.splitViewStateDidChange()
		mainTimelineViewController?.splitViewStateDidChange()
		restoreFocusAfterMoving()
	}

	func splitViewControllerDidExpand(_ svc: UISplitViewController) {
		moveViewControllersToColumns()
		mainFeedCollectionViewController?.splitViewStateDidChange()
		mainTimelineViewController?.splitViewStateDidChange()
		restoreFocusAfterMoving()
	}

}

// MARK: Private

private extension SceneCoordinator {

	// Reveal the destination column, then focus it. Works across collapsed (iPhone),
	// two-pane, and three-pane layouts, so arrow-key navigation isn’t limited to the
	// case where all columns are already visible.
	// <https://github.com/Ranchero-Software/NetNewsWire/issues/3138>
	func revealColumn(_ column: UISplitViewController.Column, thenFocus focus: @escaping @MainActor () -> Void) {
		if isUsingCompactNavigation {
			guard !isNavigationDisabled else {
				return
			}
			rootSplitViewController.showColumn(column)
			focusWhenTransitionCompletes(in: compactNavigationController, thenFocus: focus)
		} else {
			rootSplitViewController.showColumn(column, bypassDisplayModeRestriction: true)
			// Defer focus so becomeFirstResponder targets the revealed column, not the outgoing one.
			Task { @MainActor in
				focus()
			}
		}
	}

	/// Calls `handler` with the frontmost presented controller (such as Settings), so
	/// alerts can be presented over it. Waits for any presentation transition to finish.
	func withFrontmostController(_ handler: @escaping @MainActor (UIViewController) -> Void) {
		var controller: UIViewController = rootSplitViewController
		while let presentedController = controller.presentedViewController, !presentedController.isBeingDismissed {
			controller = presentedController
		}

		if let transitionCoordinator = controller.transitionCoordinator {
			transitionCoordinator.animate(alongsideTransition: nil) { _ in
				handler(controller)
			}
		} else {
			handler(controller)
		}
	}

	// Focus once the navigation transition finishes, so becomeFirstResponder lands on the
	// revealed column rather than firing mid-animation. Falls back to the next runloop.
	func focusWhenTransitionCompletes(in navController: UINavigationController, thenFocus focus: @escaping @MainActor () -> Void) {
		if let transitionCoordinator = navController.transitionCoordinator {
			transitionCoordinator.animate(alongsideTransition: nil) { _ in
				focus()
			}
		} else {
			Task { @MainActor in
				focus()
			}
		}
	}

	func markArticlesWithUndo(_ articles: [Article], statusKey: ArticleStatus.Key, flag: Bool, completion: (() -> Void)? = nil, didMark: ((Bool) -> Void)? = nil) {
		guard let undoManager = undoManager,
			  let markReadCommand = MarkStatusCommand(initialArticles: articles, statusKey: statusKey, flag: flag, undoManager: undoManager, completion: completion, didMark: didMark) else {
			completion?()
			return
		}
		runCommand(markReadCommand)
	}

	func updateUnreadCount() {
		var count = 0
		for article in articles {
			if !article.status.read {
				count += 1
			}
		}
		if count != timelineUnreadCount {
			timelineUnreadCount = count
		}
	}

	func rebuildArticleDictionaries() {
		var idDictionary = [String: Article]()

		for article in articles {
			idDictionary[article.articleID] = article
		}

		_idToArticleDictionary = idDictionary
		articleDictionaryNeedsUpdate = false
	}

	func ensureFeedIsAvailableToSelect(_ sidebarItem: SidebarItem, completion: @escaping () -> Void) {
		Self.logger.debug("SceneCoordinator: ensureFeedIsAvailableToSelect")

		addToFilterExceptionsIfNecessary(sidebarItem)
		addVisibleSidebarItemsToFilterExceptions()

		rebuildBackingStores(completion: {
			self.treeControllerDelegate.resetFilterExceptions()
			completion()
		})
	}

	func addToFilterExceptionsIfNecessary(_ sidebarItem: SidebarItem?) {
		if isReadFeedsFiltered, let sidebarItemID = sidebarItem?.sidebarItemID {
			if sidebarItem is SmartFeed {
				treeControllerDelegate.addFilterException(sidebarItemID)
			} else if let folderFeed = sidebarItem as? Folder {
				if folderFeed.account?.existingFolder(withID: folderFeed.folderID) != nil {
					treeControllerDelegate.addFilterException(sidebarItemID)
				}
			} else if let feed = sidebarItem as? Feed {
				if feed.account?.existingFeed(withFeedID: feed.feedID) != nil {
					treeControllerDelegate.addFilterException(sidebarItemID)
					addParentFolderToFilterExceptions(feed)
				}
			}
		}
	}

	func addParentFolderToFilterExceptions(_ sidebarItem: SidebarItem) {
		guard let node = treeController.rootNode.descendantNodeRepresentingObject(sidebarItem as AnyObject),
			  let folder = node.parent?.representedObject as? Folder,
			  let folderSidebarItemID = folder.sidebarItemID else {
			return
		}

		treeControllerDelegate.addFilterException(folderSidebarItemID)
	}

	func addVisibleSidebarItemsToFilterExceptions() {
		let snapshot = mainFeedCollectionViewController.currentSidebarSnapshot
		for sidebarItemNode in snapshot.itemIdentifiers {
			if let feed = sidebarItemNode.node.representedObject as? SidebarItem, let sidebarItemID = feed.sidebarItemID {
				treeControllerDelegate.addFilterException(sidebarItemID)
			}
		}
	}

	func queueRebuildBackingStores() {
		rebuildBackingStoresQueue.add(self, #selector(rebuildBackingStoresWithDefaults))
	}

	@objc func rebuildBackingStoresWithDefaults() {
		Self.logger.debug("SceneCoordinator: rebuildBackingStoresWithDefaults")

		rebuildBackingStores()
	}

	static var rebuildCount = 0

	func rebuildBackingStores(initialLoad: Bool = false, updateExpandedNodes: (() -> Void)? = nil, completion: (() -> Void)? = nil) {
#if DEBUG
		if initialLoad {
			Self.logger.debug("SceneCoordinator: rebuildBackingStores: #\(Self.rebuildCount) initialLoad == true")
		} else {
			Self.logger.debug("SceneCoordinator: rebuildBackingStores: #\(Self.rebuildCount)")
		}
		Self.rebuildCount += 1
#endif

		addToFilterExceptionsIfNecessary(timelineFeed)
		treeController.rebuild()
		treeControllerDelegate.resetFilterExceptions()

		updateExpandedNodes?()

		lastExpandedContainers = expandedContainers

		let snapshot = createSidebarSnapshot()
		mainFeedCollectionViewController.applySnapshot(snapshot, animatingDifferences: !initialLoad) { [weak self] in
			guard let self else {
				return
			}
			// The data source reflects the new snapshot only after the apply
			// completes — recomputing earlier would read the old layout.
			if self.currentFeedIndexPath != nil {
				self.currentFeedIndexPath = self.indexPathFor(self.timelineFeed as AnyObject)
			}
			completion?()
		}
	}

	private func createSidebarSnapshot() -> NSDiffableDataSourceSnapshot<String, SidebarItemNode> {
		var snapshot = NSDiffableDataSourceSnapshot<String, SidebarItemNode>()

		for i in 0..<treeController.rootNode.numberOfChildNodes {
			let sectionNode = treeController.rootNode.childAtIndex(i)!
			let sectionID = (sectionNode.representedObject as? Account)?.accountID ?? ""

			snapshot.appendSections([sectionID])

			if isExpanded(sectionNode) {
				var siNodes = [SidebarItemNode]()

				for node in sectionNode.childNodes {
					siNodes.append(SidebarItemNode(node))
					if isExpanded(node) {
						for child in node.childNodes {
							siNodes.append(SidebarItemNode(child))
						}
					}
				}

				snapshot.appendItems(siNodes, toSection: sectionID)
			}
		}

		return snapshot
	}

	func reconfigureSidebarItem(_ sidebarItem: SidebarItem) {
		let snapshot = mainFeedCollectionViewController.currentSidebarSnapshot

		// Find all nodes that represent this sidebar item
		var nodesToReconfigure: [SidebarItemNode] = []
		for sidebarItemNode in snapshot.itemIdentifiers {
			if let nodeSidebarItem = sidebarItemNode.node.representedObject as? SidebarItem,
			   nodeSidebarItem.sidebarItemID == sidebarItem.sidebarItemID {
				nodesToReconfigure.append(sidebarItemNode)
			}
		}

		guard !nodesToReconfigure.isEmpty else {
			return
		}

		mainFeedCollectionViewController.reconfigureItems(nodesToReconfigure)
	}

	func sidebarContains(_ sidebarItem: SidebarItem) -> Bool {
		let snapshot = mainFeedCollectionViewController.currentSidebarSnapshot
		for sidebarItemNode in snapshot.itemIdentifiers {
			if let nodeSidebarItem = sidebarItemNode.node.representedObject as? SidebarItem, nodeSidebarItem.sidebarItemID == sidebarItem.sidebarItemID {
				return true
			}
		}
		return false
	}

	func clearTimelineIfNoLongerAvailable() {
		if let feed = timelineFeed, !sidebarContains(feed) {
			selectFeed(nil, deselectArticle: true)
		}
	}

	func indexPathFor(_ object: AnyObject) -> IndexPath? {
		guard let node = treeController.rootNode.descendantNodeRepresentingObject(object) else {
			return nil
		}
		return indexPathFor(node)
	}

	func setTimelineFeed(_ sidebarItem: SidebarItem?, animated: Bool, completion: (() -> Void)? = nil) {
		timelineFeed = sidebarItem

		fetchAndReplaceArticlesAsync(animated: animated) {
			self.mainTimelineViewController?.reinitializeArticles(resetScroll: true)
			completion?()
		}
	}

	func updateShowNamesAndIcons() {

		if timelineFeed is Feed {
			showFeedNames = .byline
		} else {
			showFeedNames = .feed
		}

		switch AppDefaults.timelineFeedIconsDisplay {
		case .always:
			self.showIcons = true
			return
		case .never:
			self.showIcons = false
			return
		case .automatic:
			break
		}

		if showFeedNames == .feed {
			self.showIcons = true
			return
		}

		if showFeedNames == .none {
			self.showIcons = false
			return
		}

		for article in articles {
			if let authors = article.authors {
				for author in authors {
					if author.avatarURL != nil {
						self.showIcons = true
						return
					}
				}
			}
		}

		self.showIcons = false
	}

	func markExpanded(_ containerID: ContainerIdentifier) {
		expandedContainers.insert(containerID)
	}

	func markExpanded(_ containerIdentifiable: ContainerIdentifiable) {
		if let containerID = containerIdentifiable.containerID {
			markExpanded(containerID)
		}
	}

	func markExpanded(_ node: Node) {
		if let containerIdentifiable = node.representedObject as? ContainerIdentifiable {
			markExpanded(containerIdentifiable)
		}
	}

	func unmarkExpanded(_ containerID: ContainerIdentifier) {
		expandedContainers.remove(containerID)
	}

	func unmarkExpanded(_ containerIdentifiable: ContainerIdentifiable) {
		if let containerID = containerIdentifiable.containerID {
			unmarkExpanded(containerID)
		}
	}

	func unmarkExpanded(_ node: Node) {
		if let containerIdentifiable = node.representedObject as? ContainerIdentifiable {
			unmarkExpanded(containerIdentifiable)
		}
	}

	// MARK: Select Prev Unread

	@discardableResult
	func selectPrevUnreadArticleInTimeline() -> Bool {
		let startingRow: Int = {
			if let articleRow = currentArticleRow {
				return articleRow
			} else {
				return articles.count - 1
			}
		}()

		return selectPrevArticleInTimeline(startingRow: startingRow)
	}

	func selectPrevArticleInTimeline(startingRow: Int) -> Bool {

		guard startingRow >= 0 else {
			return false
		}

		for i in (0...startingRow).reversed() {
			let article = articles[i]
			if !article.status.read {
				selectArticle(article)
				return true
			}
		}

		return false

	}

	func selectPrevUnreadFeedFetcher() {

		let indexPath: IndexPath = {
			if currentFeedIndexPath == nil {
				return IndexPath(row: 0, section: 0)
			} else {
				return currentFeedIndexPath!
			}
		}()

		// Increment or wrap around the IndexPath
		let snapshot = mainFeedCollectionViewController.currentSidebarSnapshot
		let numberOfSections = snapshot.numberOfSections
		let nextIndexPath: IndexPath = {
			if indexPath.row - 1 < 0 {
				if indexPath.section - 1 < 0 {
					let lastSection = numberOfSections - 1
					let count = snapshot.numberOfItems(inSection: snapshot.sectionIdentifiers[lastSection])
					return IndexPath(row: count - 1, section: lastSection)
				} else {
					let count = snapshot.numberOfItems(inSection: snapshot.sectionIdentifiers[indexPath.section - 1])
					return IndexPath(row: count - 1, section: indexPath.section - 1)
				}
			} else {
				return IndexPath(row: indexPath.row - 1, section: indexPath.section)
			}
		}()

		if selectPrevUnreadFeedFetcher(startingWith: nextIndexPath) {
			return
		}
		let lastSection = numberOfSections - 1
		let count = snapshot.numberOfItems(inSection: snapshot.sectionIdentifiers[lastSection])
		let maxIndexPath = IndexPath(row: count - 1, section: lastSection)
		selectPrevUnreadFeedFetcher(startingWith: maxIndexPath)

	}

	@discardableResult
	func selectPrevUnreadFeedFetcher(startingWith indexPath: IndexPath) -> Bool {
		let snapshot = mainFeedCollectionViewController.currentSidebarSnapshot

		for i in (0...indexPath.section).reversed() {

			let startingRow: Int = {
				if indexPath.section == i {
					return indexPath.row
				} else {
					let count = snapshot.numberOfItems(inSection: snapshot.sectionIdentifiers[i])
					return count - 1
				}
			}()

			guard startingRow >= 0 else {
				continue
			}

			for j in (0...startingRow).reversed() {

				let prevIndexPath = IndexPath(row: j, section: i)
				guard let node = nodeFor(prevIndexPath), let unreadCountProvider = node.representedObject as? UnreadCountProvider else {
					assertionFailure()
					return true
				}

				if isExpanded(node) {
					continue
				}

				if unreadCountProvider.unreadCount > 0 {
					selectSidebarItem(indexPath: prevIndexPath, animations: [.scroll, .navigation])
					return true
				}

			}

		}

		return false

	}

	// MARK: Select Next Unread

	@discardableResult
	func selectFirstUnreadArticleInTimeline() -> Bool {
		return selectNextArticleInTimeline(startingRow: 0, animated: true)
	}

	@discardableResult
	func selectNextUnreadArticleInTimeline() -> Bool {
		let startingRow: Int = {
			if let articleRow = currentArticleRow {
				return articleRow + 1
			} else {
				return 0
			}
		}()

		return selectNextArticleInTimeline(startingRow: startingRow, animated: false)
	}

	func selectNextArticleInTimeline(startingRow: Int, animated: Bool) -> Bool {

		guard startingRow < articles.count else {
			return false
		}

		for i in startingRow..<articles.count {
			let article = articles[i]
			if !article.status.read {
				selectArticle(article, animations: [.scroll, .navigation])
				return true
			}
		}

		return false

	}

	func selectNextUnreadFeed(completion: @escaping () -> Void) {
		guard let indexPath = indexPathOfNextUnreadFeed() else {
			completion()
			return
		}
		selectSidebarItem(indexPath: indexPath, animations: [.scroll, .navigation], deselectArticle: false) {
			self.currentArticle = nil
			completion()
		}
	}

	/// Searches from the row after the current feed, then wraps around to the top.
	func indexPathOfNextUnreadFeed() -> IndexPath? {

		let indexPath: IndexPath = {
			if currentFeedIndexPath == nil {
				return IndexPath(row: -1, section: 0)
			} else {
				return currentFeedIndexPath!
			}
		}()

		// Increment or wrap around the IndexPath
		let snapshot = mainFeedCollectionViewController.currentSidebarSnapshot
		let numberOfSections = snapshot.numberOfSections
		let nextIndexPath: IndexPath = {
			let count = snapshot.numberOfItems(inSection: snapshot.sectionIdentifiers[indexPath.section])
			if indexPath.row + 1 >= count {
				if indexPath.section + 1 >= numberOfSections {
					return IndexPath(row: 0, section: 0)
				} else {
					return IndexPath(row: 0, section: indexPath.section + 1)
				}
			} else {
				return IndexPath(row: indexPath.row + 1, section: indexPath.section)
			}
		}()

		return indexPathOfUnreadFeed(startingWith: nextIndexPath) ?? indexPathOfUnreadFeed(startingWith: IndexPath(row: 0, section: 0))
	}

	func indexPathOfUnreadFeed(startingWith indexPath: IndexPath) -> IndexPath? {
		let snapshot = mainFeedCollectionViewController.currentSidebarSnapshot
		let numberOfSections = snapshot.numberOfSections

		for i in indexPath.section..<numberOfSections {

			let startingRow: Int = {
				if indexPath.section == i {
					return indexPath.row
				} else {
					return 0
				}
			}()

			let count = snapshot.numberOfItems(inSection: snapshot.sectionIdentifiers[i])
			for j in startingRow..<count {

				let nextIndexPath = IndexPath(row: j, section: i)
				guard let node = nodeFor(nextIndexPath), let unreadCountProvider = node.representedObject as? UnreadCountProvider else {
					assertionFailure()
					return nil
				}

				if isExpanded(node) {
					continue
				}

				if unreadCountProvider.unreadCount > 0 {
					return nextIndexPath
				}

			}

		}

		return nil

	}

	// MARK: Fetching Articles

	func emptyTheTimeline() {
		if !articles.isEmpty {
			replaceArticles(with: Set<Article>(), animated: false)
		}
	}

	func sortParametersDidChange() {
		replaceArticles(with: Set(articles), animated: true)
	}

	func replaceArticles(with unsortedArticles: Set<Article>, animated: Bool) {
		let sortedArticles = Array(unsortedArticles).sortedByDate(sortDirection, groupByFeed: groupByFeed)
		replaceArticles(with: sortedArticles, animated: animated)
	}

	// Always tells the timeline, even when the articles look unchanged — a matching model
	// doesn’t mean the displayed rows match.
	func replaceArticles(with sortedArticles: ArticleArray, animated: Bool) {
		articles = sortedArticles

		// Update currentArticle to the new instance if it’s still in the timeline.
		// If the article is no longer in the timeline, keep showing it anyway -
		// don’t blank the user’s screen just because the article filtered out.
		// Skip during state restoration so the restored article stays open.
		if !isRestoringState, let newArticle = sortedArticles.first(where: isCurrentArticle), newArticle !== currentArticle {
			currentArticle = newArticle
		}

		updateShowNamesAndIcons()
		if showIcons {
			IconImageCache.shared.prefetchImagesForArticles(articles)
		}
		updateUnreadCount()
		mainTimelineViewController?.reloadArticles(animated: animated)
	}

	func queueFetchAndMergeArticles() {
		fetchAndMergeArticlesQueue.add(self, #selector(fetchAndMergeArticlesAsync))
	}

	@objc func fetchAndMergeArticlesAsync() {
		fetchAndMergeArticlesAsync(animated: true) {
			self.mainTimelineViewController?.reinitializeArticles(resetScroll: false)
			self.mainTimelineViewController?.restoreSelectionIfNecessary(adjustScroll: false)
		}
	}

	func fetchAndMergeArticlesAsync(animated: Bool = true, including additionalFetchers: [ArticleFetcher] = [], completion: (() -> Void)? = nil) {

		guard let timelineFeed = timelineFeed else {
			return
		}

		var fetchers: [Any] = [timelineFeed]
		fetchers += additionalFetchers as [Any]
		fetchUnsortedArticlesAsync(for: fetchers) { [weak self] (unsortedArticles) in
			// Keep current articles that the fetch didn’t return.
			guard let strongSelf = self else {
				return
			}
			let unsortedArticleKeys = unsortedArticles.articleIdentityKeys()
			var updatedArticles = unsortedArticles
			for article in strongSelf.articles {
				if !unsortedArticleKeys.contains(ArticleIdentityKey(article)) {
					updatedArticles.insert(article)
				}
				if article.account?.existingFeed(withFeedID: article.feedID) == nil {
					updatedArticles.remove(article)
				}
			}

			strongSelf.replaceArticles(with: updatedArticles, animated: animated)
			completion?()
		}

	}

	func cancelPendingAsyncFetches() {
		fetchSerialNumber += 1
		fetchRequestQueue.cancelAllRequests()
	}

	func fetchAndReplaceArticlesAsync(animated: Bool, emptyFirst: Bool = true, keepingCurrentArticle: Bool = false, completion: @escaping () -> Void) {
		// To be called when we need to do an entire fetch, but an async delay is okay.
		// Example: we have the Today feed selected, and the calendar day just changed.
		cancelPendingAsyncFetches()
		if emptyFirst {
			didFetchTimelineArticles = false
			emptyTheTimeline()
		} else if keepingCurrentArticle, let article = currentArticle, let account = article.account {
			// The read filter would otherwise drop the article that’s showing.
			exceptionArticleFetcher = SingleArticleFetcher(account: account, articleID: article.articleID)
		}
		guard let timelineFeed = timelineFeed else {
			completion()
			return
		}

		var fetchers = [ArticleFetcher]()
		fetchers.append(timelineFeed)
		if exceptionArticleFetcher != nil {
			fetchers.append(exceptionArticleFetcher!)
			exceptionArticleFetcher = nil
		}

		fetchUnsortedArticlesAsync(for: fetchers) { [weak self] (articles) in
			self?.replaceArticles(with: articles, animated: animated)
			completion()
		}

	}

	func fetchUnsortedArticlesAsync(for representedObjects: [Any], completion: @escaping ArticleSetBlock) {
		// The callback will *not* be called if the fetch is no longer relevant — that is,
		// if it’s been superseded by a newer fetch, or the timeline was emptied, etc., it won’t get called.
		precondition(Thread.isMainThread)
		cancelPendingAsyncFetches()

		let fetchers = representedObjects.compactMap { $0 as? ArticleFetcher }
		let fetchOperation = FetchRequestOperation(id: fetchSerialNumber, placesHidingReadArticles: AppDefaults.placesHidingReadArticles, fetchers: fetchers, findsThumbnailURLs: AppDefaults.timelineThumbnailsDisplay.thumbnailMode != nil) { [weak self] (articles, operation) in
			precondition(Thread.isMainThread)
			guard !operation.isCanceled, let strongSelf = self, operation.id == strongSelf.fetchSerialNumber else {
				return
			}
			strongSelf.didFetchTimelineArticles = true
			completion(articles)
		}

		fetchRequestQueue.add(fetchOperation)
	}

	func timelineFetcherContainsAnyPseudoFeed() -> Bool {
		if timelineFeed is PseudoFeed {
			return true
		}
		return false
	}

	func timelineFetcherContainsAnyFolder() -> Bool {
		if timelineFeed is Folder {
			return true
		}
		return false
	}

	func timelineFetcherContainsAnyFeed(_ feeds: Set<Feed>) -> Bool {

		// Return true if there’s a match or if a folder contains (recursively) one of feeds

		if let feed = timelineFeed as? Feed {
			for oneFeed in feeds {
				if feed.feedID == oneFeed.feedID || feed.url == oneFeed.url {
					return true
				}
			}
		} else if let folder = timelineFeed as? Folder {
			for oneFeed in feeds {
				if folder.hasFeed(with: oneFeed.feedID) || folder.hasFeed(withURL: oneFeed.url) {
					return true
				}
			}
		}

		return false

	}

	// MARK: NSUserActivity

	func handleSelectFeed(_ userInfo: [AnyHashable: Any]?) {
		Self.logger.debug("SceneCoordinator: handleSelectFeed")

		guard let userInfo = userInfo,
			let sidebarItemIDUserInfo = userInfo[UserInfoKey.sidebarItemID] as? [String: String],
			let sidebarItemID = SidebarItemIdentifier(userInfo: sidebarItemIDUserInfo) else {
				return
		}

		treeControllerDelegate.addFilterException(sidebarItemID)

		switch sidebarItemID {

		case .smartFeed:
			guard let smartFeed = SmartFeedsController.shared.find(by: sidebarItemID) else { return }

			markExpanded(SmartFeedsController.shared)
			rebuildBackingStores(initialLoad: true, completion: {
				self.treeControllerDelegate.resetFilterExceptions()
				if let indexPath = self.indexPathFor(smartFeed) {
					self.selectSidebarItem(indexPath: indexPath) {
						self.mainFeedCollectionViewController.focus()
					}
				}
			})

		case .folder(let accountID, let folderName):
			guard let accountNode = self.findAccountNode(accountID: accountID),
				let account = accountNode.representedObject as? Account else {
				return
			}

			markExpanded(account)

			rebuildBackingStores(initialLoad: true, completion: {
				self.treeControllerDelegate.resetFilterExceptions()

				if let folderNode = self.findFolderNode(folderName: folderName, beginningAt: accountNode), let indexPath = self.indexPathFor(folderNode) {
					self.selectSidebarItem(indexPath: indexPath) {
						self.mainFeedCollectionViewController.focus()
					}
				}
			})

		case .feed(let accountID, let feedID):
			guard let accountNode = findAccountNode(accountID: accountID),
				let account = accountNode.representedObject as? Account,
				let feed = account.existingFeed(withFeedID: feedID) else {
				return
			}

			self.discloseFeed(feed, initialLoad: true) {
				self.mainFeedCollectionViewController.focus()
			}
		}
	}

	func handleReadArticle(_ userInfo: [AnyHashable: Any]?) {
		guard let userInfo = userInfo else {
			return
		}

		// A deep link supersedes any in-flight state restoration.
		isRestoringState = false

		guard let articlePathUserInfo = userInfo[UserInfoKey.articlePath] as? [AnyHashable: Any],
			  let accountID = articlePathUserInfo[ArticlePathKey.accountID] as? String,
			  let accountName = articlePathUserInfo[ArticlePathKey.accountName] as? String,
			  let feedID = articlePathUserInfo[ArticlePathKey.feedID] as? String,
			  let articleID = articlePathUserInfo[ArticlePathKey.articleID] as? String,
			  let accountNode = findAccountNode(accountID: accountID, accountName: accountName),
			  let account = accountNode.representedObject as? Account else {
				  return
			  }

		exceptionArticleFetcher = SingleArticleFetcher(account: account, articleID: articleID)

		if restoreFeedSelection(userInfo, accountID: accountID, feedID: feedID, articleID: articleID) {
			return
		}

		guard let feed = account.existingFeed(withFeedID: feedID) else {
			return
		}

		discloseFeed(feed) {
			DispatchQueue.main.asyncAfter(deadline: .now() + 0.5, execute: {
				self.selectArticleInCurrentFeed(articleID, accountID: accountID)
			})
		}
	}

	func restoreFeedSelection(_ userInfo: [AnyHashable: Any], accountID: String, feedID: String, articleID: String) -> Bool {
		guard let sidebarItemIDUserInfo = userInfo[UserInfoKey.sidebarItemID] as? [String: String],
			  let sidebarItemID = SidebarItemIdentifier(userInfo: sidebarItemIDUserInfo) else {
			return false
		}

		// A handoff or deep link opens the article at the top — the persisted scroll
		// position belongs to launch state restoration, not to this article.
		// <https://github.com/Ranchero-Software/NetNewsWire/issues/5243>
		switch sidebarItemID {

		case .smartFeed, .folder:
			let found = selectSidebarItemAndArticle(sidebarItemID: sidebarItemID, accountID: accountID, articleID: articleID)
			if found {
				treeControllerDelegate.addFilterException(sidebarItemID)
			}
			return found

		case .feed:
			let found = selectSidebarItemAndArticle(sidebarItemID: sidebarItemID, accountID: accountID, articleID: articleID)
			if found {
				treeControllerDelegate.addFilterException(sidebarItemID)
				if let sidebarItemNode = nodeFor(sidebarItemID: sidebarItemID), let folder = sidebarItemNode.parent?.representedObject as? Folder, let folderSidebarItemID = folder.sidebarItemID {
					treeControllerDelegate.addFilterException(folderSidebarItemID)
				}
			}
			return found

		}
	}

	func findAccountNode(accountID: String, accountName: String? = nil) -> Node? {
		if let node = treeController.rootNode.descendantNode(where: { ($0.representedObject as? Account)?.accountID == accountID }) {
			return node
		}

		if let accountName = accountName, let node = treeController.rootNode.descendantNode(where: { ($0.representedObject as? Account)?.nameForDisplay == accountName }) {
			return node
		}

		return nil
	}

	func findFolderNode(folderName: String, beginningAt startingNode: Node) -> Node? {
		if let node = startingNode.descendantNode(where: { ($0.representedObject as? Folder)?.nameForDisplay == folderName }) {
			return node
		}
		return nil
	}

	func findSidebarItemNode(feedID: String, beginningAt startingNode: Node) -> Node? {
		if let node = startingNode.descendantNode(where: { ($0.representedObject as? Feed)?.feedID == feedID }) {
			return node
		}
		return nil
	}

	func selectSidebarItemAndArticle(sidebarItemID: SidebarItemIdentifier, accountID: String, articleID: String) -> Bool {
		guard let sidebarItemNode = nodeFor(sidebarItemID: sidebarItemID), let sidebarItemIndexPath = indexPathFor(sidebarItemNode) else {
			return false
		}

		selectSidebarItem(indexPath: sidebarItemIndexPath) {
			self.selectArticleInCurrentFeed(articleID, accountID: accountID)
		}

		return true
	}
}
