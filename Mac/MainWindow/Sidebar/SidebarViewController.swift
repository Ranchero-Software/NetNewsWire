//
//  SidebarViewController.swift
//  NetNewsWire
//
//  Created by Brent Simmons on 7/26/15.
//  Copyright © 2015 Ranchero Software, LLC. All rights reserved.
//

import AppKit
import RSTree
import Articles
import Account
import RSCore
import Images

extension Notification.Name {
	static let appleSideBarDefaultIconSizeChanged = Notification.Name("AppleSideBarDefaultIconSizeChanged")
}

@MainActor protocol SidebarDelegate: AnyObject {
	func sidebarSelectionDidChange(_: SidebarViewController, selectedObjects: [AnyObject]?)
	func unreadCount(for: AnyObject) -> Int
	func sidebarInvalidatedRestorationState(_: SidebarViewController)
	func sidebar(_: SidebarViewController, markAllAsRead articles: [Article], in objects: [AnyObject])
}

@objc final class SidebarViewController: NSViewController, NSOutlineViewDelegate, NSMenuDelegate, UndoableCommandRunner {

	@IBOutlet var outlineView: SidebarOutlineView!
	@IBOutlet var progressView: SidebarProgressView?

	weak var delegate: SidebarDelegate?

	/// False when the main window status bar takes over refresh progress.
	var showsProgressView = true {
		didSet {
			progressView?.isSuppressed = !showsProgressView
		}
	}

	weak var splitViewItem: NSSplitViewItem?

	var windowState: SidebarWindowState {
		let expandedContainers = expandedTable.compactMap { $0.userInfo as? [String: String] }
		let selectedFeeds = selectedFeeds.compactMap { $0.sidebarItemID?.userInfo as? [String: String] }
		return SidebarWindowState(isReadFiltered: isReadFiltered, expandedContainers: expandedContainers, selectedFeeds: selectedFeeds)
	}

	private let rebuildTreeAndRestoreSelectionQueue = CoalescingQueue(name: "Rebuild Tree Queue", interval: 1.0)
	let treeControllerDelegate = SidebarTreeControllerDelegate()
	lazy var treeController: TreeController = {
		return TreeController(delegate: treeControllerDelegate)
	}()
	lazy var dataSource: SidebarOutlineDataSource = {
		return SidebarOutlineDataSource(treeController: treeController)
	}()

	var isReadFiltered: Bool {
		get {
			return treeControllerDelegate.isReadFiltered
		}
		set {
			treeControllerDelegate.isReadFiltered = newValue
		}
	}
	var expandedTable = Set<ContainerIdentifier>()

    var undoableCommands = [UndoableCommand]()
	private var animatingChanges = false

	var renameWindowController: RenameWindowController?

	var selectedObjects: [AnyObject] {
		return selectedNodes.representedObjects()
	}

	var selectedContainer: Container? {
		for node in selectedNodes {
			if let container = containerForNode(node) {
				return container
			}
		}
		return nil
	}

	private static let rowViewIdentifier = NSUserInterfaceItemIdentifier(rawValue: "sidebarRow")
	private static let extraLargeRowHeight: CGFloat = 36
	private static let extraExtraLargeRowHeight: CGFloat = 42
	private let keyboardDelegate = SidebarKeyboardDelegate()
	private var scrollViewTopToSafeAreaConstraint: NSLayoutConstraint?
	private var scrollViewTopToEdgeConstraint: NSLayoutConstraint?
	// Opaque, over the split view’s translucent sidebar material. Hidden for the System background.
	private let backgroundView = NSBox()
	private static let grayUnreadFeedIcon = IconImage(Assets.Images.unreadFeed.image, isSymbol: true, isBackgroundSuppressed: true, preferredColor: TimelineUnreadIndicator.grayColor)

	// MARK: - NSViewController

	convenience init() {
		self.init(nibName: "SidebarView", bundle: nil)
	}

	override func viewDidLayout() {
		super.viewDidLayout()
		updateScrollViewInsets()
	}

	override func viewDidLoad() {
		let scrollView = outlineView.enclosingScrollView
		let scrollViewTopConstraint = view.constraints.first { $0.firstItem === scrollView && $0.firstAttribute == .top && $0.secondItem === view }
		let safeAreaConstraints = view.pinTopAndBottomConstraintsToSafeArea()
		if let progressView, let bottomConstraint = progressView.bottomConstraint, let safeAreaBottomConstraint = safeAreaConstraints[ObjectIdentifier(bottomConstraint)] {
			progressView.bottomConstraint = safeAreaBottomConstraint
		}
		if let scrollView, let scrollViewTopConstraint {
			scrollViewTopToSafeAreaConstraint = safeAreaConstraints[ObjectIdentifier(scrollViewTopConstraint)]
			scrollViewTopToEdgeConstraint = scrollView.topAnchor.constraint(equalTo: view.topAnchor)
		}
		updateScrollViewTop()
		// After the safe area constraints move, since the background fills the whole view.
		addBackgroundView()
		updateBackgroundView()
		// Clear, so the background view or the sidebar material shows through.
		outlineView.backgroundColor = .clear

		progressView?.isSuppressed = !showsProgressView
		outlineView.keyboardDelegate = keyboardDelegate
		outlineView.dataSource = dataSource
		outlineView.doubleAction = #selector(doubleClickedSidebar(_:))
		outlineView.setDraggingSourceOperationMask([.move, .copy], forLocal: true)
		outlineView.registerForDraggedTypes([FeedPasteboardWriter.feedUTIInternalType, FeedPasteboardWriter.feedUTIType, .URL, .string])

		NotificationCenter.default.addObserver(self, selector: #selector(unreadCountDidInitialize(_:)), name: .UnreadCountDidInitialize, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(unreadCountDidChange(_:)), name: .UnreadCountDidChange, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(handleUnreadCountDisplaySettingDidChange(_:)), name: .unreadCountDisplaySettingDidChange, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(handleSidebarShowsIconsDidChange(_:)), name: .sidebarShowsIconsDidChange, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(handleSidebarTextSizeDidChange(_:)), name: .sidebarTextSizeDidChange, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(handleToolbarBackgroundDidChange(_:)), name: .toolbarBackgroundDidChange, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(handleFullHeightSidebarDidChange(_:)), name: .fullHeightSidebarDidChange, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(handleToolbarDisplayModeDidChange(_:)), name: .toolbarDisplayModeDidChange, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(handleSidebarBackgroundDidChange(_:)), name: .sidebarBackgroundDidChange, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(handleTimelineUnreadIndicatorDidChange(_:)), name: .timelineUnreadIndicatorDidChange, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(handleSidebarSmartFeedsVisibilityDidChange(_:)), name: .sidebarSmartFeedsVisibilityDidChange, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(containerChildrenDidChange(_:)), name: .ChildrenDidChange, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(accountsDidChange(_:)), name: .UserDidAddAccount, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(accountsDidChange(_:)), name: .UserDidDeleteAccount, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(accountStateDidChange(_:)), name: .AccountStateDidChange, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(userDidAddFeed(_:)), name: .UserDidAddFeed, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(batchUpdateDidPerform(_:)), name: .BatchUpdateDidPerform, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(handleFeedIconImageDidChange(_:)), name: .feedIconImageDidChange, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(handleSelectionColorDidChange(_:)), name: .selectionColorDidChange, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(handleSystemColorsDidChange(_:)), name: NSColor.systemColorsDidChangeNotification, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(handleGrayscaleIconsDidChange(_:)), name: .grayscaleIconsDidChange, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(feedSettingDidChange(_:)), name: .feedSettingDidChange, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(displayNameDidChange(_:)), name: .DisplayNameDidChange, object: nil)
		DistributedNotificationCenter.default().addObserver(self, selector: #selector(appleSideBarDefaultIconSizeChanged(_:)), name: .appleSideBarDefaultIconSizeChanged, object: nil)

		if let clipView = outlineView.enclosingScrollView?.contentView {
			clipView.postsFrameChangedNotifications = true
			NotificationCenter.default.addObserver(self, selector: #selector(handleClipViewFrameDidChange(_:)), name: NSView.frameDidChangeNotification, object: clipView)
		}

		updateRowSizeStyle()
		outlineView.reloadData()

		// Expand top level items by default.  If there is state to restore, overlay this.
		for topLevelNode in treeController.rootNode.childNodes {
			if let containerID = (topLevelNode.representedObject as? ContainerIdentifiable)?.containerID {
				expandedTable.insert(containerID)
			}
		}
		expandNodes()
		prefetchFeedIcons()
	}

	// MARK: State Restoration

	func restoreState(from state: SidebarWindowState?) {
		guard let state else { return }

		let containerIdentifiers = state.expandedContainers.compactMap( { ContainerIdentifier(userInfo: $0) })
		expandedTable = Set(containerIdentifiers)

		let selectedFeedIdentifiers = Set(state.selectedFeeds.compactMap( { SidebarItemIdentifier(userInfo: $0) }))
		for identifier in selectedFeedIdentifiers {
			treeControllerDelegate.addFilterException(identifier)
		}

		rebuildTreeAndReloadDataIfNeeded()

		var selectIndexes = IndexSet()

		func selectFeedsVisitor(node: Node) {
			if let feedID = (node.representedObject as? SidebarItemIdentifiable)?.sidebarItemID {
				if selectedFeedIdentifiers.contains(feedID) {
					let row = outlineView.row(forItem: node)
					if row >= 0 {
						selectIndexes.insert(row)
					}
				}
			}
		}

		treeController.visitNodes(selectFeedsVisitor(node:))
		outlineView.selectRowIndexes(selectIndexes, byExtendingSelection: false)
		focus()

		isReadFiltered = state.isReadFiltered
	}

	// MARK: - Notifications

	@objc func unreadCountDidInitialize(_ notification: Notification) {
		guard notification.object is AccountManager else {
			return
		}
		if isReadFiltered {
			rebuildTreeAndRestoreSelection()
		}
	}

	@objc func unreadCountDidChange(_ note: Notification) {
		guard let representedObject = note.object else {
			return
		}

		if let timelineViewController = representedObject as? TimelineViewController {
			configureUnreadCountForCellsForRepresentedObjects(timelineViewController.representedObjects)
		} else {
			configureUnreadCountForCellsForRepresentedObjects([representedObject as AnyObject])
		}

		guard AccountManager.shared.areUnreadCountsInitialized else {
			return
		}

		if isReadFiltered {
			queueRebuildTreeAndRestoreSelection()
		}
	}

	@objc func handleUnreadCountDisplaySettingDidChange(_ notification: Notification) {
		applyToAvailableCells { cell, _ in
			cell.updateUnreadCountView()
		}
	}

	@objc func handleSidebarShowsIconsDidChange(_ notification: Notification) {
		prefetchFeedIcons()
		applyToAvailableCells(configure)
	}

	@objc func handleGrayscaleIconsDidChange(_ notification: Notification) {
		applyToAvailableCells(configure)
	}

	@objc func handleSidebarSmartFeedsVisibilityDidChange(_ notification: Notification) {
		rebuildTreeAndRestoreSelection()
		expandNodes()
	}

	@objc func handleToolbarBackgroundDidChange(_ notification: Notification) {
		updateScrollViewTop()
	}

	@objc func handleFullHeightSidebarDidChange(_ notification: Notification) {
		updateScrollViewInsets()
	}

	@objc func handleToolbarDisplayModeDidChange(_ notification: Notification) {
		// The toolbar’s height follows the display mode.
		updateScrollViewInsets()
	}

	@objc func handleSidebarBackgroundDidChange(_ notification: Notification) {
		updateBackgroundView()
	}

	@objc func handleSelectionColorDidChange(_ notification: Notification) {
		applyToAvailableCells(configureFavicon)
	}

	@objc func handleSystemColorsDidChange(_ notification: Notification) {
		applyToAvailableCells(configureFavicon)
	}

	@objc func handleTimelineUnreadIndicatorDidChange(_ notification: Notification) {
		applyToAvailableCells(configure)
	}

	@objc func handleSidebarTextSizeDidChange(_ notification: Notification) {
		updateRowSizeStyle()
		let savedSelection = selectedNodes
		outlineView.reloadData()
		restoreSelection(to: savedSelection, sendNotificationIfChanged: true)
	}

	@objc func handleClipViewFrameDidChange(_ notification: Notification) {
		fitOutlineViewToVisibleWidth()
	}

	@objc func containerChildrenDidChange(_ note: Notification) {
		rebuildTreeAndRestoreSelection()
	}

	@objc func accountsDidChange(_ notification: Notification) {
		rebuildTreeAndRestoreSelection()
	}

	@objc func accountStateDidChange(_ notification: Notification) {
		rebuildTreeAndRestoreSelection()
	}

	@objc func batchUpdateDidPerform(_ notification: Notification) {
		rebuildTreeAndRestoreSelection()
	}

	@objc func userDidAddFeed(_ notification: Notification) {
		guard let feed = notification.userInfo?[UserInfoKey.feed] else {
			return
		}
		revealAndSelectRepresentedObject(feed as AnyObject)
	}

	@objc func handleFeedIconImageDidChange(_ notification: Notification) {
		guard let feed = notification.userInfo?[UserInfoKey.feed] as? Feed else {
			return
		}
		configureCellsForRepresentedObject(feed)
	}

	@objc func feedSettingDidChange(_ note: Notification) {
		guard let feed = note.object as? Feed, let key = note.userInfo?[Feed.SettingUserInfoKey] as? Feed.SettingKey else {
			return
		}
		if key == .homePageURL || key == .faviconURL {
			configureCellsForRepresentedObject(feed)
		}
	}

	@objc func displayNameDidChange(_ note: Notification) {
		guard let object = note.object else {
			return
		}
		let savedSelection = selectedNodes
		rebuildTreeAndReloadDataIfNeeded()
		configureCellsForRepresentedObject(object as AnyObject)
		restoreSelection(to: savedSelection, sendNotificationIfChanged: true)
	}

	@objc func appleSideBarDefaultIconSizeChanged(_ note: Notification) {
		guard AppDefaults.sidebarTextSize == .system else {
			return
		}
		// The outline view doesn't have the new row style size set yet when we get
		// this notification, so give it half a second to catch up.
		DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
			let savedSelection = self.selectedNodes
			self.outlineView.reloadData()
			self.restoreSelection(to: savedSelection, sendNotificationIfChanged: true)
		}
	}

	// MARK: - Actions

	@IBAction func delete(_ sender: AnyObject?) {
		let availableSelectedNodes = selectedNodes.filter { !($0.representedObject is PseudoFeed) }
		confirmAndDeleteNodes(availableSelectedNodes)
	}

	@IBAction func doubleClickedSidebar(_ sender: Any?) {
		guard outlineView.clickedRow == outlineView.selectedRow else {
			return
		}
		if AppDefaults.feedDoubleClickMarkAsRead, let feed = singleSelectedFeed {
			delegate?.sidebar(self, markAllAsRead: Array(feed.fetchUnreadArticles()), in: [feed])
		}
		openInBrowser(sender)
	}

	@IBAction func openInBrowser(_ sender: Any?) {
		guard let feed = singleSelectedFeed, let homePageURL = feed.homePageURL else {
			return
		}
		Browser.open(homePageURL, invertPreference: NSApp.currentEvent?.modifierFlags.contains(.shift) ?? false)
	}

	@objc func openInAppBrowser(_ sender: Any?) {
		// There is no In-App Browser for mac - so we use safari
		guard let feed = singleSelectedFeed, let homePageURL = feed.homePageURL else {
			return
		}
		Browser.open(homePageURL, invertPreference: NSApp.currentEvent?.modifierFlags.contains(.shift) ?? false)
	}

	@IBAction func gotoToday(_ sender: Any?) {
		selectFeed(SmartFeedsController.shared.todayFeed)
		focus()
	}

	@IBAction func gotoAllUnread(_ sender: Any?) {
		selectFeed(SmartFeedsController.shared.unreadFeed)
		focus()
	}

	@IBAction func gotoStarred(_ sender: Any?) {
		selectFeed(SmartFeedsController.shared.starredFeed)
		focus()
	}

	@IBAction func copy(_ sender: Any?) {
		NSPasteboard.general.copyObjects(selectedObjects)
	}

	// MARK: - Navigation

	func canGoToNextUnread(wrappingToTop wrapping: Bool = false) -> Bool {
		if nextSelectableRowWithUnreadArticle(wrappingToTop: wrapping) != nil {
			return true
		}
		return false
	}

	func goToNextUnread(wrappingToTop wrapping: Bool = false) {
		guard let row = nextSelectableRowWithUnreadArticle(wrappingToTop: wrapping) else {
			assertionFailure("goToNextUnread called before checking if there is a next unread.")
			return
		}

		NSCursor.setHiddenUntilMouseMoves(true)
		outlineView.selectRowIndexes(IndexSet([row]), byExtendingSelection: false)
		outlineView.scrollTo(row: row)
	}

	func focus() {
		if splitViewItem?.isCollapsed == true { return }
		outlineView.window?.makeFirstResponderUnlessDescendantIsFirstResponder(outlineView)
	}

	// MARK: - Contextual Menu

	func contextualMenuForSelectedObjects() -> NSMenu? {
		return menu(for: selectedObjects)
	}

	func contextualMenuForClickedRows() -> NSMenu? {
		let row = outlineView.clickedRow
		guard row != -1, let node = nodeForRow(row) else {
			return nil
		}

		if outlineView.selectedRowIndexes.contains(row) {
			// If the clickedRow is part of the selected rows, then do a contextual menu for all the selected rows.
			return contextualMenuForSelectedObjects()
		}

		let object = node.representedObject
		return menu(for: [object])
	}

	// MARK: - NSMenuDelegate

	public func menuNeedsUpdate(_ menu: NSMenu) {
		// The app’s appearance, even when the sidebar is dark.
		menu.appearance = NSApp.effectiveAppearance
		menu.removeAllItems()
		guard let contextualMenu = contextualMenuForClickedRows() else {
			return
		}
		menu.takeItems(from: contextualMenu)
	}

	// MARK: - NSOutlineViewDelegate

	func outlineView(_ outlineView: NSOutlineView, rowViewForItem item: Any) -> NSTableRowView? {
		if let rowView = outlineView.makeView(withIdentifier: Self.rowViewIdentifier, owner: nil) as? SidebarTableRowView {
			return rowView
		}
		let rowView = SidebarTableRowView()
		rowView.identifier = Self.rowViewIdentifier
		return rowView
	}

	func outlineView(_ outlineView: NSOutlineView, viewFor tableColumn: NSTableColumn?, item: Any) -> NSView? {
		let node = item as! Node

		if node.isGroupItem {
			let cell = outlineView.makeView(withIdentifier: NSUserInterfaceItemIdentifier(rawValue: "HeaderCell"), owner: self) as! NSTableCellView
			configureGroupCell(cell, node)
			return cell
		}

		let cell = outlineView.makeView(withIdentifier: NSUserInterfaceItemIdentifier(rawValue: "DataCell"), owner: self) as! SidebarCell
		configure(cell, node)

		return cell
	}

	func outlineView(_ outlineView: NSOutlineView, isGroupItem item: Any) -> Bool {
		guard let node = item as? Node else {
			assertionFailure("Expected item to be a Node.")
			return false
		}
		return node.isGroupItem
	}

	func outlineView(_ outlineView: NSOutlineView, selectionIndexesForProposedSelection proposedSelectionIndexes: IndexSet) -> IndexSet {
		// Don’t allow selecting group items.
		// If any index in IndexSet contains a group item,
		// return the current selection (not a modified version of the proposed selection).

		for index in proposedSelectionIndexes {
			if let node = nodeForRow(index), node.isGroupItem {
				return outlineView.selectedRowIndexes
			}
		}

		return proposedSelectionIndexes
	}

	func outlineView(_ outlineView: NSOutlineView, shouldSelectItem item: Any) -> Bool {
		return !self.outlineView(outlineView, isGroupItem: item)
	}

    func outlineViewSelectionDidChange(_ notification: Notification) {
		selectionDidChange(selectedObjects.isEmpty ? nil : selectedObjects)
    }

	func outlineViewItemDidExpand(_ notification: Notification) {
 		guard let node = notification.userInfo?["NSObject"] as? Node,
			let containerID = (node.representedObject as? ContainerIdentifiable)?.containerID else {
			return
		}
		if !expandedTable.contains(containerID) {
			expandedTable.insert(containerID)
			delegate?.sidebarInvalidatedRestorationState(self)
		}

		guard AppDefaults.sidebarShowsIcons else {
			return
		}
		var feeds = [Feed]()
		collectExpandedFeeds(in: node, into: &feeds)
		IconImageCache.shared.prefetchImagesForFeeds(feeds)
 	}

	func outlineViewItemDidCollapse(_ notification: Notification) {
 		guard let node = notification.userInfo?["NSObject"] as? Node,
			let containerID = (node.representedObject as? ContainerIdentifiable)?.containerID else {
			return
		}
		if expandedTable.contains(containerID) {
			expandedTable.remove(containerID)
			delegate?.sidebarInvalidatedRestorationState(self)
		}
	}

	// MARK: - Node Manipulation

	func deleteNodes(_ nodes: [Node]) {
		let nodesToDelete = treeController.normalizedSelectedNodes(nodes)

		guard let undoManager = undoManager, let deleteCommand = DeleteCommand(nodesToDelete: nodesToDelete, undoManager: undoManager, errorHandler: ErrorHandler.present) else {
			return
		}

		// Remove rows by the outline view’s own child indexes, which can differ from the tree’s.
		var indexSetsGroupedByParent = [Node: IndexSet]()
		for node in nodesToDelete {
			let index = outlineView.childIndex(forItem: node)
			guard index >= 0, let parent = outlineView.parent(forItem: node) as? Node else {
				continue
			}
			indexSetsGroupedByParent[parent, default: IndexSet()].insert(index)
		}

		animatingChanges = true
		outlineView.beginUpdates()

		for (parent, indexSet) in indexSetsGroupedByParent {
			outlineView.removeItems(at: indexSet, inParent: parent, withAnimation: [.slideDown])
		}

		outlineView.endUpdates()

		runCommand(deleteCommand)
		animatingChanges = false
	}

	/// Asks for confirmation, then deletes. If the selection is deleted, selects the next row.
	func confirmAndDeleteNodes(_ nodes: [Node]) {
		guard !nodes.isEmpty, let window = view.window else {
			return
		}

		let alert = SidebarDeleteItemsAlert.build(nodes)
		alert.beginSheetModal(for: window) { [weak self] result in
			guard result == NSApplication.ModalResponse.alertFirstButtonReturn, let self else {
				return
			}

			let nodesToDelete = self.nodesInOutlineView(nodes)
			let selectionIsDeleted = self.selectedNodes.contains { nodesToDelete.contains($0) || $0.hasAncestor(in: nodesToDelete) }
			let nodeToSelect = selectionIsDeleted ? self.nodeToSelectAfterDeleting(nodesToDelete) : nil

			self.deleteNodes(nodesToDelete)

			if let nodeToSelect {
				let row = self.outlineView.row(forItem: nodeToSelect)
				if row >= 0 {
					self.outlineView.selectRow(row)
				}
			}
		}
	}

	/// The clicked or selected nodes that represent these objects — clicked first, for a feed in more than one folder.
	func clickedOrSelectedNodes(representing objects: [AnyObject]) -> [Node] {
		var candidateNodes = selectedNodes
		if let clickedNode = nodeForRow(outlineView.clickedRow) {
			candidateNodes.insert(clickedNode, at: 0)
		}
		return objects.compactMap { object in
			candidateNodes.first { $0.representedObject === object }
		}
	}

	/// The nodes that are still showing in the outline view.
	func nodesInOutlineView(_ nodes: [Node]) -> [Node] {
		nodes.filter { outlineView.row(forItem: $0) >= 0 }
	}

	/// The first node after the deleted rows (skipping their children), or else the node just before them.
	func nodeToSelectAfterDeleting(_ deletedNodes: [Node]) -> Node? {
		let rows = IndexSet(deletedNodes.map { outlineView.row(forItem: $0) }.filter { $0 >= 0 })
		guard let firstRow = rows.first, let lastRow = rows.last else {
			return nil
		}

		var row = lastRow + 1
		while let node = nodeForRow(row) {
			if !deletedNodes.contains(node) && !node.hasAncestor(in: deletedNodes) {
				if !node.isGroupItem {
					return node
				}
				break
			}
			row += 1
		}

		if let node = nodeForRow(firstRow - 1), !node.isGroupItem {
			return node
		}
		return nil
	}

	// MARK: - API

	func selectFeed(_ sidebarItem: SidebarItem) {
		if isReadFiltered, let sidebarItemID = sidebarItem.sidebarItemID {
			self.treeControllerDelegate.addFilterException(sidebarItemID)

			if let feed = sidebarItem as? Feed, let account = feed.account {
				let parentFolder = account.sortedFolders?.first(where: { $0.objectIsChild(feed) })
				if let parentFolderSidebarItemID = parentFolder?.sidebarItemID {
					self.treeControllerDelegate.addFilterException(parentFolderSidebarItemID)
				}
			}

			addTreeControllerToFilterExceptions()
			rebuildTreeAndRestoreSelection()
		}

		revealAndSelectRepresentedObject(sidebarItem as AnyObject)
	}

	func deepLinkRevealAndSelect(for userInfo: [AnyHashable: Any]) {
		guard let accountNode = findAccountNode(userInfo),
			let sidebarItemNode = findSidebarItemNode(userInfo, beginningAt: accountNode),
			let sidebarItem = sidebarItemNode.representedObject as? SidebarItem else {
			return
		}
		selectFeed(sidebarItem)
	}

	func toggleReadFilter() {
		if treeControllerDelegate.isReadFiltered {
			isReadFiltered = false
		} else {
			isReadFiltered = true
		}
		delegate?.sidebarInvalidatedRestorationState(self)
		rebuildTreeAndRestoreSelection()
	}

}

// MARK: - NSUserInterfaceValidations

extension SidebarViewController: NSUserInterfaceValidations {

	func validateUserInterfaceItem(_ item: NSValidatedUserInterfaceItem) -> Bool {
		if item.action == #selector(copy(_:)) {
			return NSPasteboard.general.canCopyAtLeastOneObject(selectedObjects)
		}
		if let isShown = Self.smartFeedIsShown(forGoToAction: item.action) {
			return isShown
		}
		return true
	}

	/// Whether the smart feed that a Go menu action selects is shown in the sidebar. Nil for other actions.
	static func smartFeedIsShown(forGoToAction action: Selector?) -> Bool? {
		switch action {
		case #selector(gotoToday(_:)):
			AppDefaults.showTodayFeed
		case #selector(gotoAllUnread(_:)):
			AppDefaults.showUnreadFeed
		case #selector(gotoStarred(_:)):
			AppDefaults.showStarredFeed
		default:
			nil
		}
	}
}

// MARK: - Colors

private struct SidebarColors {

	@MainActor static let solidGray = NSColor.dynamicGray(light: 241, dark: 26)

	/// The app’s own blue, not the system accent color, over white 248 at 12% in light mode and over white 28 at 10% in dark mode.
	@MainActor static let niceBlue = NSColor.dynamicColor(light: NSColor(srgbRed: 219 / maximumComponent, green: 231 / maximumComponent, blue: 247 / maximumComponent, alpha: 1), dark: NSColor(srgbRed: 35 / maximumComponent, green: 41 / maximumComponent, blue: 50 / maximumComponent, alpha: 1))

	@MainActor static let slate = NSColor.dynamicColor(light: NSColor(srgbRed: 200 / maximumComponent, green: 208 / maximumComponent, blue: 221 / maximumComponent, alpha: 1), dark: NSColor(srgbRed: 44 / maximumComponent, green: 54 / maximumComponent, blue: 70 / maximumComponent, alpha: 1))

	@MainActor static let ink = NSColor.dynamicColor(light: NSColor(srgbRed: 44 / maximumComponent, green: 54 / maximumComponent, blue: 70 / maximumComponent, alpha: 1), dark: NSColor(srgbRed: 27 / maximumComponent, green: 34 / maximumComponent, blue: 45 / maximumComponent, alpha: 1))

	private static let maximumComponent: CGFloat = 255
}

// MARK: - Private

private extension SidebarViewController {

	func addBackgroundView() {
		backgroundView.boxType = .custom
		backgroundView.borderWidth = 0
		backgroundView.translatesAutoresizingMaskIntoConstraints = false
		view.addSubview(backgroundView, positioned: .below, relativeTo: nil)
		NSLayoutConstraint.activate([
			backgroundView.topAnchor.constraint(equalTo: view.topAnchor),
			backgroundView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
			backgroundView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
			backgroundView.trailingAnchor.constraint(equalTo: view.trailingAnchor)
		])
	}

	func updateBackgroundView() {
		switch AppDefaults.sidebarBackground {
		case .system:
			backgroundView.isHidden = true
		case .solidGray:
			backgroundView.isHidden = false
			backgroundView.fillColor = SidebarColors.solidGray
		case .niceBlue:
			backgroundView.isHidden = false
			backgroundView.fillColor = SidebarColors.niceBlue
		case .slate:
			backgroundView.isHidden = false
			backgroundView.fillColor = SidebarColors.slate
		case .ink:
			backgroundView.isHidden = false
			backgroundView.fillColor = SidebarColors.ink
		}
		// Not the background view, whose color follows the app’s appearance.
		let appearance = AppDefaults.sidebarBackground.appearance
		outlineView.enclosingScrollView?.appearance = appearance
		progressView?.appearance = appearance
	}

	/// Under a translucent toolbar, the outline starts at the top and scrolls under it.
	func updateScrollViewTop() {
		let scrollsUnderToolbar = AppDefaults.toolbarBackground == .translucent
		// Deactivate before activating so the two never conflict.
		(scrollsUnderToolbar ? scrollViewTopToSafeAreaConstraint : scrollViewTopToEdgeConstraint)?.isActive = false
		(scrollsUnderToolbar ? scrollViewTopToEdgeConstraint : scrollViewTopToSafeAreaConstraint)?.isActive = true
		updateScrollViewInsets()
	}

	/// The system blurs sidebar content under the top safe area, which includes the window’s transparent title bar,
	/// as if a system toolbar were there. Under a translucent toolbar, the sidebar cancels its top safe area so the content
	/// shows through the toolbar’s material, and its scroll view insets the rows for the toolbar itself.
	/// A full-height sidebar has no toolbar material over it, so it keeps the system blur.
	func updateScrollViewInsets() {
		guard let scrollView = outlineView.enclosingScrollView else {
			return
		}
		// The scroller follows the content insets, so without this it starts below the padding above the first row.
		let scrollerInsets = NSEdgeInsets(top: -Self.topContentPadding, left: 0, bottom: 0, right: 0)
		if scrollView.scrollerInsets != scrollerInsets {
			scrollView.scrollerInsets = scrollerInsets
		}
		let additionalInsets = view.additionalSafeAreaInsets
		guard AppDefaults.toolbarBackground == .translucent && !AppDefaults.fullHeightSidebar else {
			if additionalInsets.top != 0 {
				view.additionalSafeAreaInsets = NSEdgeInsets()
			}
			scrollView.automaticallyAdjustsContentInsets = true
			return
		}
		let systemTopInset = view.safeAreaInsets.top - additionalInsets.top
		if additionalInsets.top != -systemTopInset {
			view.additionalSafeAreaInsets = NSEdgeInsets(top: -systemTopInset, left: 0, bottom: 0, right: 0)
		}
		scrollView.automaticallyAdjustsContentInsets = false
		let contentInsets = NSEdgeInsets(top: MainWindowToolbarView.height + Self.topContentPadding, left: 0, bottom: view.safeAreaInsets.bottom, right: 0)
		if scrollView.contentInsets != contentInsets {
			scrollView.contentInsets = contentInsets
		}
	}

	/// The space a sidebar’s automatic content insets leave above the first row, past the safe area.
	static var topContentPadding: CGFloat {
		if #available(macOS 26, *) {
			return 10
		}
		return 0
	}

	/// The outline view doesn’t resize its rows when the scroller appears or disappears,
	/// which leaves the selection highlight at a stale width.
	/// <https://github.com/Ranchero-Software/NetNewsWire/issues/5487>
	func fitOutlineViewToVisibleWidth() {
		guard let scrollView = outlineView.enclosingScrollView else {
			return
		}
		let contentInsets = scrollView.contentInsets
		let visibleWidth = scrollView.contentView.bounds.width - contentInsets.left - contentInsets.right
		guard visibleWidth > 0, outlineView.frame.width != visibleWidth else {
			return
		}
		outlineView.setFrameSize(NSSize(width: visibleWidth, height: outlineView.frame.height))
		outlineView.sizeLastColumnToFit()
	}

	var accountNodes: [Account] {
		return treeController.rootNode.childNodes.compactMap { $0.representedObject as? Account }
	}

	var selectedNodes: [Node] {
		if let nodes = outlineView.selectedItems as? [Node] {
			return nodes
		}
		return [Node]()
	}

	var selectedFeeds: [SidebarItem] {
		selectedNodes.compactMap { $0.representedObject as? SidebarItem }
	}

	var singleSelectedNode: Node? {
		guard selectedNodes.count == 1 else {
			return nil
		}
		return selectedNodes.first!
	}

	var singleSelectedFeed: Feed? {
		guard let node = singleSelectedNode else {
			return nil
		}
		return node.representedObject as? Feed
	}

	func containerForNode(_ node: Node) -> Container? {
		if let container = node.representedObject as? Container {
			return container
		}
		if node.representedObject is Feed {
			return node.parent?.representedObject as? Container
		}
		return nil
	}

	func addAllSelectedToFilterExceptions() {
		for feed in selectedFeeds {
			addToFilterExceptionsIfNecessary(feed)
		}
	}

	func addToFilterExceptionsIfNecessary(_ sidebarItem: SidebarItem?) {
		if isReadFiltered, let sidebarItemID = sidebarItem?.sidebarItemID {
			if sidebarItem is PseudoFeed {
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

	func queueRebuildTreeAndRestoreSelection() {
		rebuildTreeAndRestoreSelectionQueue.add(self, #selector(rebuildTreeAndRestoreSelection))
	}

	@objc func rebuildTreeAndRestoreSelection() {
		let savedAccounts = accountNodes
		let savedSelection = selectedNodes

		rebuildTreeAndReloadDataIfNeeded()
		restoreSelection(to: savedSelection, sendNotificationIfChanged: true)

		// Automatically expand any new or newly active accounts
		for account in AccountManager.shared.activeAccounts {
			if !savedAccounts.contains(account) {
				let accountNode = treeController.nodeInTreeRepresentingObject(account)
				outlineView.expandItem(accountNode)
			}
		}
	}

	func rebuildTreeAndReloadDataIfNeeded() {
		if !animatingChanges && !BatchUpdate.shared.isPerforming {
			addAllSelectedToFilterExceptions()
			treeController.rebuild()
			treeControllerDelegate.resetFilterExceptions()
			outlineView.reloadData()
			expandNodes()
			prefetchFeedIcons()
		}
	}

	func updateRowSizeStyle() {
		switch AppDefaults.sidebarTextSize {
		case .system:
			outlineView.rowSizeStyle = .default
		case .small:
			outlineView.rowSizeStyle = .small
		case .medium:
			outlineView.rowSizeStyle = .medium
		case .large:
			outlineView.rowSizeStyle = .large
		case .extraLarge:
			outlineView.rowSizeStyle = .custom
			outlineView.rowHeight = Self.extraLargeRowHeight
		case .extraExtraLarge:
			outlineView.rowSizeStyle = .custom
			outlineView.rowHeight = Self.extraExtraLargeRowHeight
		}
	}

	func prefetchFeedIcons() {
		guard AppDefaults.sidebarShowsIcons else {
			return
		}
		var feeds = [Feed]()
		collectExpandedFeeds(in: treeController.rootNode, into: &feeds)
		IconImageCache.shared.prefetchImagesForFeeds(feeds)
	}

	private func collectExpandedFeeds(in node: Node, into feeds: inout [Feed]) {
		for childNode in node.childNodes {
			if let feed = childNode.representedObject as? Feed {
				feeds.append(feed)
			}
			if outlineView.isItemExpanded(childNode) {
				collectExpandedFeeds(in: childNode, into: &feeds)
			}
		}
	}

	func expandNodes() {
		treeController.visitNodes(expandNodesVisitor(node:))
	}

	func expandNodesVisitor(node: Node) {
		if let containerID = (node.representedObject as? ContainerIdentifiable)?.containerID {
			if expandedTable.contains(containerID) {
				outlineView.expandItem(node)
			} else {
				outlineView.collapseItem(node)
			}
		}
	}

	func addTreeControllerToFilterExceptions() {
		treeController.visitNodes(addTreeControllerToFilterExceptionsVisitor(node:))
	}

	func addTreeControllerToFilterExceptionsVisitor(node: Node) {
		if let sidebarItem = node.representedObject as? SidebarItem, let sidebarItemID = sidebarItem.sidebarItemID {
			treeControllerDelegate.addFilterException(sidebarItemID)
		}
	}

	func restoreSelection(to nodes: [Node], sendNotificationIfChanged: Bool) {
		if selectedNodes == nodes { // Nothing to do?
			return
		}

		var indexes = IndexSet()
		for node in nodes {
			let row = outlineView.row(forItem: node as Any)
			if row > -1 {
				indexes.insert(row)
			}
		}

		outlineView.selectRowIndexes(indexes, byExtendingSelection: false)

		if selectedNodes != nodes && sendNotificationIfChanged {
			selectionDidChange(selectedObjects)
		}
	}

	func selectionDidChange(_ selectedObjects: [AnyObject]?) {
		delegate?.sidebarSelectionDidChange(self, selectedObjects: selectedObjects)
		delegate?.sidebarInvalidatedRestorationState(self)
	}

	func nodeForItem(_ item: AnyObject?) -> Node {
		if item == nil {
			return treeController.rootNode
		}
		return item as! Node
	}

	func nodeForRow(_ row: Int) -> Node? {
		if row < 0 || row >= outlineView.numberOfRows {
			return nil
		}

		if let node = outlineView.item(atRow: row) as? Node {
			return node
		}
		return nil
	}

	func rowHasAtLeastOneUnreadArticle(_ row: Int) -> Bool {
		if let oneNode = nodeForRow(row) {
			if let unreadCountProvider = oneNode.representedObject as? UnreadCountProvider {
				if unreadCountProvider.unreadCount > 0 {
					return true
				}
			}
		}
		return false
	}

	func rowIsGroupItem(_ row: Int) -> Bool {
		if let node = nodeForRow(row), outlineView.isGroupItem(node) {
			return true
		}
		return false
	}

	func rowIsExpandedFolder(_ row: Int) -> Bool {
		if let node = nodeForRow(row), outlineView.isItemExpanded(node) {
			return true
		}
		return false
	}

	func shouldSkipRow(_ row: Int) -> Bool {
		// Skip group items, because they should never be selected.
		// Skip expanded folders — go to the feeds inside instead.
		if rowIsGroupItem(row) || rowIsExpandedFolder(row) {
			return true
		}
		return false
	}

	func nextSelectableRowWithUnreadArticle(wrappingToTop wrapping: Bool = false) -> Int? {
		let numberOfRows = outlineView.numberOfRows
		let startRow = outlineView.selectedRow + 1

		let orderedRows: [Int]
		if startRow == numberOfRows {
			// Last item is selected, so start at the beginning if we allow wrapping
			orderedRows = wrapping ? Array(0..<numberOfRows) : []
		} else {
			// Start at the selection and wrap around to the beginning
			orderedRows = Array(startRow..<numberOfRows) + (wrapping ? Array(0..<startRow) : [])
		}

		for row in orderedRows {
			// Skip group items, because they should never be selected.
			if rowHasAtLeastOneUnreadArticle(row) && !shouldSkipRow(row) {
				return row
			}
		}

		return nil
	}

	func findAccountNode(_ userInfo: [AnyHashable: Any]?) -> Node? {
		guard let accountID = userInfo?[ArticlePathKey.accountID] as? String else {
			return nil
		}

		if let node = treeController.rootNode.descendantNode(where: { ($0.representedObject as? Account)?.accountID == accountID }) {
			return node
		}

		guard let accountName = userInfo?[ArticlePathKey.accountName] as? String else {
			return nil
		}

		if let node = treeController.rootNode.descendantNode(where: { ($0.representedObject as? Account)?.nameForDisplay == accountName }) {
			return node
		}

		return nil
	}

	func findSidebarItemNode(_ userInfo: [AnyHashable: Any]?, beginningAt startingNode: Node) -> Node? {
		guard let feedID = userInfo?[ArticlePathKey.feedID] as? String else {
			return nil
		}
		if let node = startingNode.descendantNode(where: { ($0.representedObject as? Feed)?.feedID == feedID }) {
			return node
		}
		return nil
	}

	func configure(_ cell: SidebarCell, _ node: Node) {
		cell.cellAppearance = SidebarCellAppearance(textSize: AppDefaults.sidebarTextSize, systemRowSizeStyle: outlineView.effectiveRowSizeStyle)
		cell.name = nameFor(node)
		configureUnreadCount(cell, node)
		cell.updateUnreadCountView() // A reused cell may predate a display setting change
		configureFavicon(cell, node)
		cell.shouldShowImage = AppDefaults.sidebarShowsIcons && node.representedObject is SmallIconProvider
	}

	func configureUnreadCount(_ cell: SidebarCell, _ node: Node) {
		cell.unreadCount = unreadCountFor(node)
	}

	func configureFavicon(_ cell: SidebarCell, _ node: Node) {
		cell.iconImage = AppDefaults.sidebarShowsIcons ? imageFor(node) : nil
	}

	func configureGroupCell(_ cell: NSTableCellView, _ node: Node) {
		cell.textField?.stringValue = nameFor(node)
		// The cell may be showing a copy of the text field’s text.
		cell.needsDisplay = true
	}

	func imageFor(_ node: Node) -> IconImage? {
		// The All Unread icon matches a gray unread indicator.
		if node.representedObject is UnreadFeed, AppDefaults.timelineUnreadIndicator == .gray {
			return Self.grayUnreadFeedIcon
		}
		if let iconImage = mutedIconImage(node) {
			return iconImage
		}
		if let sidebarItem = node.representedObject as? SidebarItem, let iconImage = IconImageCache.shared.imageForFeed(sidebarItem) {
			return iconImage
		}
		if let smallIconProvider = node.representedObject as? SmallIconProvider {
			return smallIconProvider.smallIcon
		}
		return nil
	}

	/// The folder or All Unread icon in the muted accent color, or nil when the node’s icon isn’t muted.
	func mutedIconImage(_ node: Node) -> IconImage? {
		guard AppDefaults.selectionColor == .mutedAccentColor, !AppDefaults.grayscaleIcons else {
			return nil
		}
		let iconImage: IconImage
		if node.representedObject is UnreadFeed {
			iconImage = Assets.Images.unreadFeed
		} else if node.representedObject is Folder {
			iconImage = Assets.Images.mainFolder
		} else {
			return nil
		}
		return IconImage(iconImage.image, isSymbol: true, isBackgroundSuppressed: true, preferredColor: .mutedAccentMark)
	}

	func nameFor(_ node: Node) -> String {
		if let displayNameProvider = node.representedObject as? DisplayNameProvider {
			return displayNameProvider.nameForDisplay
		}
		return ""
	}

	func unreadCountFor(_ node: Node) -> Int {
		// If this node is the one and only selection,
		// then the unread count comes from the timeline.
		// This ensures that any transients in the timeline
		// are accounted for in the unread count.
		if nodeShouldGetUnreadCountFromTimeline(node) {
			return delegate?.unreadCount(for: node.representedObject) ?? 0
		}

		if let unreadCountProvider = node.representedObject as? UnreadCountProvider {
			return unreadCountProvider.unreadCount
		}
		return 0
	}

	func nodeShouldGetUnreadCountFromTimeline(_ node: Node) -> Bool {
		// Only if it’s selected and it’s the only node selected.
		return selectedNodes.count == 1 && selectedNodes.first! === node
	}

	func nodeRepresentsTodayFeed(_ node: Node) -> Bool {
		guard let smartFeed = node.representedObject as? SmartFeed else {
			return false
		}
		return smartFeed === SmartFeedsController.shared.todayFeed
	}

	func cellForRowView(_ rowView: NSTableRowView) -> SidebarCell? {
		return rowView.view(atColumn: 0) as? SidebarCell
	}

	func applyToAvailableCells(_ completion: (SidebarCell, Node) -> Void) {
		outlineView.enumerateAvailableRowViews { (rowView: NSTableRowView, row: Int) in
			guard let cell = cellForRowView(rowView), let node = nodeForRow(row) else {
				return
			}
			completion(cell, node)
		}
	}

	func applyToCellsForRepresentedObject(_ representedObject: AnyObject, _ completion: (SidebarCell, Node) -> Void) {
		applyToAvailableCells { (cell, node) in
			if node.representsSidebarObject(representedObject) {
				completion(cell, node)
			}
		}
	}

	func configureCellsForRepresentedObject(_ representedObject: AnyObject) {
		applyToCellsForRepresentedObject(representedObject, configure)
	}

	func configureUnreadCountForCellsForRepresentedObjects(_ representedObjects: [AnyObject]?) {
		guard let representedObjects = representedObjects else {
			return
		}
		for object in representedObjects {
			applyToCellsForRepresentedObject(object, configureUnreadCount)
		}
	}

	@discardableResult
	func revealAndSelectRepresentedObject(_ representedObject: AnyObject) -> Bool {
		return outlineView.revealAndSelectRepresentedObject(representedObject, treeController)
	}

}

@MainActor private extension Node {

	func representsSidebarObject(_ object: AnyObject) -> Bool {
		if representedObject === object {
			return true
		}
		if let feed1 = object as? Feed, let feed2 = representedObject as? Feed {
			return feed1 == feed2
		}
		return false
	}
}
