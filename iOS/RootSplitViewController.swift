//
//  RootSplitViewController.swift
//  NetNewsWire-iOS
//
//  Created by Maurice Parker on 9/4/19.
//  Copyright © 2019 Ranchero Software. All rights reserved.
//

import UIKit
import Account

final class RootSplitViewController: UISplitViewController {

	var coordinator: SceneCoordinator!

	/// True during rotation, window resizes, and background snapshots, when UIKit changes the display mode on its own.
	/// Also true when the view’s size differs from its last layout, which covers resizes that skip `viewWillTransition`.
	var isSizeChanging: Bool {
		isTransitioningSize || view.bounds.size != lastLayoutSize
	}

	private var isTransitioningSize = false
	private var lastLayoutSize = CGSize.zero

	override var prefersStatusBarHidden: Bool {
		return coordinator.prefersStatusBarHidden
	}

	override var preferredStatusBarUpdateAnimation: UIStatusBarAnimation {
		return .slide
	}

	override func viewDidAppear(_ animated: Bool) {
		super.viewDidAppear(animated)
		coordinator.resetFocus()
	}

	override func viewDidLayoutSubviews() {
		super.viewDidLayoutSubviews()
		lastLayoutSize = view.bounds.size
	}

	override func viewWillTransition(to size: CGSize, with transitionCoordinator: UIViewControllerTransitionCoordinator) {
		isTransitioningSize = true
		super.viewWillTransition(to: size, with: transitionCoordinator)
		transitionCoordinator.animate(alongsideTransition: nil) { [weak self] _ in
			self?.isTransitioningSize = false
		}
	}

	/// Show a column for programmatic navigation.
	/// Pass `bypassDisplayModeRestriction: true` for user-initiated navigation, so it can
	/// reveal a column the display-mode suppression below would otherwise keep hidden.
	/// <https://github.com/Ranchero-Software/NetNewsWire/issues/3138>
	func showColumn(_ column: UISplitViewController.Column, bypassDisplayModeRestriction: Bool = false) {
		guard !coordinator.isNavigationDisabled else { return }

		if coordinator.isUsingCompactNavigation {
			coordinator.showCompactColumn(column)
			return
		}

		/// Always show the column on iPhone
		if UIDevice.current.userInterfaceIdiom == .phone {
			show(column)
			return
		}

		/// In certain scenarios, we don't want to select a feed or article
		/// and have the display mode change as this interferes with state
		/// restoration of the feeds and timeline display modes.
		if !bypassDisplayModeRestriction {

			/// Don't show primary when the display mode is timeline + article or article only.
			if column == .primary && (displayMode == .oneBesideSecondary || displayMode == .secondaryOnly) {
				return
			}

			/// Don't show the timeline when the display mode is article only.
			if column == .supplementary && displayMode == .secondaryOnly {
				return
			}
		}

		show(column)
	}

	// MARK: Keyboard Shortcuts

	@objc func scrollOrGoToNextUnread(_ sender: Any?) {
		coordinator.scrollOrGoToNextUnread()
	}

	@objc func scrollUp(_ sender: Any?) {
		coordinator.scrollUp()
	}

	@objc func goToPreviousUnread(_ sender: Any?) {
		coordinator.selectPrevUnread()
	}

	@objc func nextUnread(_ sender: Any?) {
		coordinator.selectNextUnread()
	}

	@objc func markRead(_ sender: Any?) {
		coordinator.markAsReadForCurrentArticle()
	}

	@objc func markUnreadAndGoToNextUnread(_ sender: Any?) {
		coordinator.markAsUnreadForCurrentArticle()
		coordinator.selectNextUnread()
	}

	@objc func markAllAsReadAndGoToNextUnread(_ sender: Any?) {
		if !coordinator.isTimelineUnreadAvailable {
			coordinator.selectNextUnread()
			return
		}
		let articlesToMark = coordinator.articles
		let title = NSLocalizedString("Mark All as Read", comment: "Command")

		let completion: () -> Void = { [weak self] in
			guard let self else {
				return
			}
			self.coordinator.markAsReadAndShowSidebar(articlesToMark) {
				self.coordinator.selectNextUnread()
			}
		}

		confirmMarkAllAsRead(title: title, completion: completion)
	}

	@objc func markAboveAsRead(_ sender: Any?) {
		coordinator.markAboveAsRead()
	}

	@objc func markBelowAsRead(_ sender: Any?) {
		coordinator.markBelowAsRead()
	}

	@objc func markUnread(_ sender: Any?) {
		coordinator.markAsUnreadForCurrentArticle()
	}

	@objc func goToPreviousSubscription(_ sender: Any?) {
		coordinator.selectPrevFeed()
	}

	@objc func goToNextSubscription(_ sender: Any?) {
		coordinator.selectNextFeed()
	}

	@objc func openInBrowser(_ sender: Any?) {
		coordinator.showBrowserForCurrentArticle()
	}

	/// The Article menu's Open in Browser has its own action because the sidebar has
	/// its own openInBrowser (B opens the selected feed's home page there).
	@objc func openArticleInBrowser(_ sender: Any?) {
		coordinator.openCurrentArticleLink()
	}

	@objc func openInBrowserUsingOppositeOfSettings(_ sender: Any?) {
		coordinator.openCurrentArticleLink(invertingBrowserPreference: true)
	}

	@objc func openInAppBrowser(_ sender: Any?) {
		coordinator.showInAppBrowser()
	}

	@objc func articleSearch(_ sender: Any?) {
		coordinator.showSearch()
	}

	@objc func addNewFeed(_ sender: Any?) {
		coordinator.showAddFeed()
	}

	@objc func addNewFolder(_ sender: Any?) {
		coordinator.showAddFolder()
	}

	@objc func cleanUp(_ sender: Any?) {
		coordinator.cleanUp(conditional: false)
	}

	@objc func toggleReadFeedsFilter(_ sender: Any?) {
		coordinator.toggleReadFeedsFilter()
	}

	@objc func toggleReadArticlesFilter(_ sender: Any?) {
		coordinator.toggleReadArticlesFilter()
	}

	@objc func refresh(_ sender: Any?) {
		appDelegate.manualRefresh(errorHandler: ErrorHandler.present(self))
	}

	@objc func goToToday(_ sender: Any?) {
		coordinator.selectTodayFeed()
	}

	@objc func goToAllUnread(_ sender: Any?) {
		coordinator.selectAllUnreadFeed()
	}

	@objc func goToStarred(_ sender: Any?) {
		coordinator.selectStarredFeed()
	}

	@objc func goToSettings(_ sender: Any?) {
		coordinator.showSettings()
	}

	@objc func toggleRead(_ sender: Any?) {
		coordinator.toggleReadForCurrentArticle()
	}

	@objc func toggleReaderView(_ sender: Any?) {
		coordinator.toggleReaderViewForCurrentArticle()
	}

	@objc func toggleStarred(_ sender: Any?) {
		coordinator.toggleStarredForCurrentArticle()
	}

	@objc func markAllAsRead(_ sender: Any?) {
		let title = NSLocalizedString("Mark All as Read", comment: "Command")

		// Capture the articles before the confirmation alert, so switching folders
		// while it's up can't mark the wrong folder.
		// <https://github.com/Ranchero-Software/NetNewsWire/issues/5359>
		let articlesToMark = coordinator.articles

		confirmMarkAllAsRead(title: title) { [weak self] in
			self?.coordinator.markAsReadAndShowSidebar(articlesToMark)
		}
	}

	@objc func sortByNewestArticleOnTop(_ sender: Any?) {
		AppDefaults.timelineSortDirection = .orderedDescending
	}

	@objc func sortByOldestArticleOnTop(_ sender: Any?) {
		AppDefaults.timelineSortDirection = .orderedAscending
	}

	@objc func groupByFeedToggled(_ sender: Any?) {
		AppDefaults.timelineGroupByFeed.toggle()
	}

	@objc func showFeedInspector(_ sender: Any?) {
		coordinator.showFeedInspector()
	}

	// Find in Article works from any column, not just when the article has focus.
	override func find(_ sender: Any?) {
		coordinator.findInArticle()
	}

	override func findNext(_ sender: Any?) {
		coordinator.findNextInArticle()
	}

	override func findPrevious(_ sender: Any?) {
		coordinator.findPreviousInArticle()
	}

	// MARK: - Mark All as Read Confirmation

	/// Anchors the confirmation to the Mark All as Read button when the timeline is
	/// showing one. Menu items and keyboard shortcuts have no source view, so they
	/// fall back to the split view.
	/// <https://github.com/Ranchero-Software/NetNewsWire/issues/5370>
	private func confirmMarkAllAsRead(title: String, completion: @escaping () -> Void) {
		if let markAllAsReadButton = coordinator.markAllAsReadButton {
			MarkAsReadAlertController.confirm(self, confirmTitle: title, sourceType: markAllAsReadButton, completion: completion)
		} else {
			MarkAsReadAlertController.confirm(self, confirmTitle: title, sourceType: view as UIView, completion: completion)
		}
	}

	// MARK: - Menu Validation

	/// The open-link commands follow the Open Links in NetNewsWire setting, so their titles do too.
	private static func openLinkTitle(useSystemBrowser: Bool) -> String {
		useSystemBrowser ?
			NSLocalizedString("Open in Browser", comment: "Command") :
			NSLocalizedString("Open in NetNewsWire", comment: "Open in NetNewsWire")
	}

	override func canPerformAction(_ action: Selector, withSender sender: Any?) -> Bool {
		// Settings, alerts, and other presented view controllers pass actions along to here,
		// but these commands are for the window underneath.
		guard presentedViewController == nil else {
			return false
		}

		switch action {
		case #selector(addNewFeed(_:)), #selector(addNewFolder(_:)):
			return !AccountManager.shared.activeAccounts.isEmpty
		case #selector(toggleStarred(_:)), #selector(find(_:)), #selector(findNext(_:)), #selector(findPrevious(_:)):
			return coordinator.currentArticle != nil
		case #selector(toggleRead(_:)):
			guard let currentArticle = coordinator.currentArticle else {
				return false
			}
			return !currentArticle.status.read || currentArticle.isAvailableToMarkUnread
		case #selector(toggleReaderView(_:)):
			return coordinator.currentArticle?.preferredLink != nil && !AppDefaults.isDeveloperBuild
		case #selector(openInBrowser(_:)), #selector(openArticleInBrowser(_:)), #selector(openInBrowserUsingOppositeOfSettings(_:)):
			return coordinator.currentArticle?.preferredURL != nil
		case #selector(markAboveAsRead(_:)):
			guard let currentArticle = coordinator.currentArticle else {
				return false
			}
			return coordinator.canMarkAboveAsRead(for: currentArticle)
		case #selector(markBelowAsRead(_:)):
			guard let currentArticle = coordinator.currentArticle else {
				return false
			}
			return coordinator.canMarkBelowAsRead(for: currentArticle)
		case #selector(nextUnread(_:)):
			return coordinator.isNextUnreadAvailable
		case #selector(markAllAsRead(_:)):
			return coordinator.isTimelineUnreadAvailable
		case #selector(toggleReadArticlesFilter(_:)):
			return coordinator.hideReadArticlesPlace != nil
		case #selector(showFeedInspector(_:)):
			return coordinator.timelineFeed is Feed || coordinator.currentArticle?.feed != nil
		case #selector(goToToday(_:)):
			return SmartFeedsController.shared.isShown(SmartFeedsController.shared.todayFeed)
		case #selector(goToAllUnread(_:)):
			return SmartFeedsController.shared.isShown(SmartFeedsController.shared.unreadFeed)
		case #selector(goToStarred(_:)):
			return SmartFeedsController.shared.isShown(SmartFeedsController.shared.starredFeed)
		default:
			return super.canPerformAction(action, withSender: sender)
		}
	}

	override func validate(_ command: UICommand) {
		super.validate(command)

		switch command.action {
		case #selector(toggleRead(_:)):
			command.title = coordinator.currentArticle?.status.read ?? false ?
				NSLocalizedString("Mark as Unread", comment: "Command") :
				NSLocalizedString("Mark as Read", comment: "Command")
		case #selector(toggleStarred(_:)):
			command.title = coordinator.currentArticle?.status.starred ?? false ?
				NSLocalizedString("Mark as Unstarred", comment: "Command") :
				NSLocalizedString("Mark as Starred", comment: "Command")
		case #selector(toggleReaderView(_:)):
			command.state = coordinator.isShowingReaderView ? .on : .off
		case #selector(openArticleInBrowser(_:)):
			command.title = Self.openLinkTitle(useSystemBrowser: AppDefaults.useSystemBrowser)
		case #selector(openInBrowserUsingOppositeOfSettings(_:)):
			command.title = Self.openLinkTitle(useSystemBrowser: !AppDefaults.useSystemBrowser)
		case #selector(groupByFeedToggled(_:)):
			command.state = AppDefaults.timelineGroupByFeed ? .on : .off
		case #selector(sortByNewestArticleOnTop(_:)):
			command.state = AppDefaults.timelineSortDirection == .orderedDescending ? .on : .off
		case #selector(sortByOldestArticleOnTop(_:)):
			command.state = AppDefaults.timelineSortDirection == .orderedAscending ? .on : .off
		case #selector(toggleReadArticlesFilter(_:)):
			command.state = coordinator.isReadArticlesFiltered ? .on : .off
		case #selector(toggleReadFeedsFilter(_:)):
			command.state = coordinator.isReadFeedsFiltered ? .on : .off
		default:
			break
		}
	}
}
