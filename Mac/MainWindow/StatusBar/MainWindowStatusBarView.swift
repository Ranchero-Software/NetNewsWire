//
//  MainWindowStatusBarView.swift
//  NetNewsWire
//
//  Created by Brent Simmons on 10/11/26.
//  Copyright © 2026 Ranchero Software. All rights reserved.
//

import AppKit
import Account
import RSCore

@MainActor protocol MainWindowStatusBarViewDelegate: AnyObject {
	func statusBarViewGearMenu(_ statusBarView: MainWindowStatusBarView) -> NSMenu?
	/// `position` is in the status bar’s coordinates.
	func statusBarView(_ statusBarView: MainWindowStatusBarView, moveSidebarDividerTo position: CGFloat)
}

/// The bar along the bottom of the main window: gear menu, count, article link, theme menu.
/// The left section lines up with the sidebar. Dragging at the sidebar’s edge moves the sidebar divider.
/// Subviews are laid out manually in `layout()`.
final class MainWindowStatusBarView: NSView {

	weak var delegate: MainWindowStatusBarViewDelegate?

	/// The link to show — the hovered link or the selected article’s link.
	var link: String? {
		didSet {
			if link != oldValue {
				updateLinkLabel()
			}
		}
	}

	/// The sidebar divider’s x position in this view’s coordinates, or nil when the sidebar is collapsed.
	var sidebarDividerPosition: CGFloat? {
		didSet {
			if sidebarDividerPosition != oldValue {
				// With the sidebar collapsed, the left section is just the gear and progress.
				splitHandleView.isHidden = sidebarDividerPosition == nil
				countLabel.isHidden = sidebarDividerPosition == nil
				needsLayout = true
				needsDisplay = true
			}
		}
	}

	// Measured from the mockup: 32 points including the top line.
	static let height: CGFloat = 32

	private let gearButton = StatusBarGearButton()
	private let progressIndicator = NSProgressIndicator()
	private let countLabel = NSTextField(labelWithString: "")
	private let splitHandleView = SidebarSplitHandleView()
	private let linkLabel = NSTextField(labelWithString: "")
	private let themePopUpButton = NSPopUpButton(frame: .zero, pullsDown: false)
	private var dragStartDividerPosition: CGFloat?

	private static let fontSize: CGFloat = 12
	// Room for the top line.
	private static let contentTopInset: CGFloat = 1
	private static let leadingMargin: CGFloat = 15
	// The standard window-edge margin, applied to the theme pop-up button’s alignment rect. It keeps the
	// button clear of the window’s bottom-right resize area.
	private static let trailingMargin: CGFloat = 20
	private static let spacingAfterGear: CGFloat = 12
	// The count’s clickable area ends this far before the sidebar’s edge.
	private static let countClickAreaTrailingInset: CGFloat = 20
	// With the sidebar collapsed, the left section ends this far after its last item.
	private static let leftSectionTrailingInsetWithoutSidebar: CGFloat = 6
	private static let progressSpacing: CGFloat = 6
	// The text field has its own inset, so the link’s text starts 13 points after the divider.
	private static let spacingAfterDivider: CGFloat = 12.5
	private static let spacingBeforeThemeMenu: CGFloat = 8
	private static let progressIndicatorWidth: CGFloat = 40

	private static let backgroundTopColor = NSColor.dynamicGray(light: 250, dark: 48)
	private static let backgroundBottomColor = NSColor.dynamicGray(light: 241, dark: 36)
	private static let topToBottomGradientAngle: CGFloat = -90
	private static let topLineColor = NSColor.dynamicBlack(lightAlpha: 0.1, darkAlpha: 0.8)

	// The drag area straddles the sidebar’s edge.
	private static let dragAreaReachBeforeDivider: CGFloat = 17
	private static let dragAreaReachAfterDivider: CGFloat = 6
	private static let textColor = NSColor.labelColor

	override init(frame frameRect: NSRect) {
		super.init(frame: frameRect)
		commonInit()
	}

	required init?(coder: NSCoder) {
		super.init(coder: coder)
		commonInit()
	}

	/// Not opaque under a full-height sidebar, where the split view’s sidebar shows through.
	override var isOpaque: Bool {
		fullHeightSidebarWidth == 0
	}

	override func layout() {
		super.layout()

		updateLeftSectionAppearance()

		// The content area is everything below the top line.
		let contentHeight = bounds.height - Self.contentTopInset

		gearButton.frame = NSRect(x: Self.leadingMargin, y: 0, width: gearButton.intrinsicContentSize.width, height: contentHeight)

		var leftContentMaxX = gearButton.frame.maxX
		var x = leftContentMaxX + Self.spacingAfterGear
		if !progressIndicator.isHidden {
			leftContentMaxX = place(progressIndicator, x: x, width: Self.progressIndicatorWidth, contentHeight: contentHeight).maxX
			x = leftContentMaxX + Self.progressSpacing
		}

		// The count shows only with the sidebar. It fills the space up to the drag area, so all of it is clickable.
		if let sidebarDividerPosition {
			let countMaxX = sidebarDividerPosition - Self.countClickAreaTrailingInset
			place(countLabel, x: x, width: countMaxX - x, contentHeight: contentHeight)
		}

		let leftSectionMaxX = sidebarDividerPosition ?? leftContentMaxX + Self.leftSectionTrailingInsetWithoutSidebar
		splitHandleView.frame = NSRect(x: leftSectionMaxX - Self.dragAreaReachBeforeDivider, y: 0, width: Self.dragAreaReachBeforeDivider + Self.dragAreaReachAfterDivider, height: contentHeight)

		var linkMaxX = bounds.maxX - Self.trailingMargin
		if !themePopUpButton.isHidden {
			let themeWidth = themePopUpButton.intrinsicContentSize.width
			linkMaxX = place(themePopUpButton, x: bounds.maxX - Self.trailingMargin - themeWidth, width: themeWidth, contentHeight: contentHeight).minX - Self.spacingBeforeThemeMenu
		}

		let linkX = leftSectionMaxX + Self.spacingAfterDivider
		place(linkLabel, x: linkX, width: linkMaxX - linkX, contentHeight: contentHeight)
	}

	override func viewDidChangeBackingProperties() {
		super.viewDidChangeBackingProperties()
		needsDisplay = true
	}

	override func draw(_ dirtyRect: NSRect) {
		// Draw within bounds only: views don’t clip to bounds by default, and dirtyRect can extend past them.
		// A full-height sidebar continues under the bar and shows through, with no fill or top line.
		let sidebarWidth = fullHeightSidebarWidth
		let barRect = NSRect(x: bounds.minX + sidebarWidth, y: bounds.minY, width: bounds.width - sidebarWidth, height: bounds.height)
		// Made here, where the gradient’s colors resolve for the appearance the bar is drawn in.
		NSGradient(starting: Self.backgroundTopColor, ending: Self.backgroundBottomColor)?.draw(in: barRect, angle: Self.topToBottomGradientAngle)

		// The border is translucent, so it blends with the fill under it.
		Self.topLineColor.setFill()
		NSRect(x: barRect.minX, y: bounds.maxY - hairlineThickness, width: barRect.width, height: hairlineThickness).fill(using: .sourceOver)
	}

	// MARK: - Notifications

	@objc func handleFullHeightSidebarDidChange(_ notification: Notification) {
		needsLayout = true
		needsDisplay = true
	}

	@objc func handleSidebarBackgroundDidChange(_ notification: Notification) {
		needsLayout = true
	}

	@objc func handleUnreadCountDidChange(_ notification: Notification) {
		CoalescingQueue.standard.add(self, #selector(updateCountLabel))
	}

	@objc func handleUnreadCountDisplaySettingDidChange(_ notification: Notification) {
		updateCountLabel()
	}

	@objc func handleAccountChildrenDidChange(_ notification: Notification) {
		CoalescingQueue.standard.add(self, #selector(updateCountLabel))
	}

	@objc func handleProgressInfoDidChange(_ notification: Notification) {
		CoalescingQueue.standard.add(self, #selector(updateCountLabel))
	}

	// The last refresh time shows the date only when it’s not today, so it changes at midnight.
	// These system notifications aren’t guaranteed to arrive on the main thread.
	@objc nonisolated func handleCalendarDayChanged(_ notification: Notification) {
		Task { @MainActor in
			self.updateCountLabel()
		}
	}

	@objc nonisolated func handleCurrentLocaleDidChange(_ notification: Notification) {
		Task { @MainActor in
			self.updateCountLabel()
		}
	}

	@objc nonisolated func handleSystemTimeZoneDidChange(_ notification: Notification) {
		Task { @MainActor in
			self.updateCountLabel()
		}
	}

	@objc func handleArticleThemeNamesDidChange(_ notification: Notification) {
		updateThemePopUpButton()
	}

	@objc func handleCurrentArticleThemeDidChange(_ notification: Notification) {
		updateThemePopUpButton()
	}

	@objc nonisolated func handleUserDefaultsDidChange(_ notification: Notification) {
		Task { @MainActor in
			CoalescingQueue.standard.add(self, #selector(self.updateCountLabel))
			self.updateThemePopUpButtonVisibility()
		}
	}

	// MARK: - Actions

	@objc func copyLink(_ sender: Any?) {
		guard let link, !link.isEmpty else {
			return
		}
		URLPasteboardWriter.write(urlStrings: [link], to: .general)
	}

	/// While refreshing, the label shows progress, and a click opens the Current Activity window. Otherwise a click toggles the count mode.
	@objc func countLabelClicked(_ sender: Any?) {
		if CombinedRefreshProgress.shared.progressInfo.isComplete {
			AppDefaults.statusBarCountMode = effectiveCountMode.next(includingUnreadCount: Self.showsUnreadCounts)
		} else {
			showActivityWindow(sender)
		}
	}

	@objc func showActivityWindow(_ sender: Any?) {
		NSApp.sendAction(#selector(AppDelegate.showActivityWindow(_:)), to: nil, from: self)
	}

	@objc func openThemesFolder(_ sender: Any?) {
		NSWorkspace.shared.open(URL(fileURLWithPath: ArticleThemesManager.shared.folderPath))
		selectCurrentThemeInPopUpButton()
	}

	@objc func openThemesGallery(_ sender: Any?) {
		HelpURL.themesGallery.open()
		selectCurrentThemeInPopUpButton()
	}
}

// MARK: - NSMenuItemValidation

extension MainWindowStatusBarView: NSMenuItemValidation {

	func validateMenuItem(_ menuItem: NSMenuItem) -> Bool {
		guard menuItem.action == #selector(copyLink(_:)) else {
			return true
		}
		guard let link else {
			return false
		}
		return !link.isEmpty
	}
}

// MARK: - StatusBarGearButtonDelegate

extension MainWindowStatusBarView: StatusBarGearButtonDelegate {

	func gearButtonMenu(_ gearButton: StatusBarGearButton) -> NSMenu? {
		delegate?.statusBarViewGearMenu(self)
	}
}

// MARK: - SidebarSplitHandleViewDelegate

extension MainWindowStatusBarView: SidebarSplitHandleViewDelegate {

	func splitHandleViewDidBeginDragging(_ splitHandleView: SidebarSplitHandleView) {
		dragStartDividerPosition = sidebarDividerPosition
	}

	func splitHandleView(_ splitHandleView: SidebarSplitHandleView, didDragBy distance: CGFloat) {
		guard let dragStartDividerPosition else {
			return
		}
		delegate?.statusBarView(self, moveSidebarDividerTo: dragStartDividerPosition + distance)
	}
}

// MARK: - Private

private extension MainWindowStatusBarView {

	/// The width of the bar a full-height sidebar covers, or 0.
	var fullHeightSidebarWidth: CGFloat {
		guard AppDefaults.fullHeightSidebar, let sidebarDividerPosition else {
			return 0
		}
		return min(max(sidebarDividerPosition, 0), bounds.width)
	}

	/// The left section uses a full-height sidebar’s appearance, since it’s over the sidebar.
	func updateLeftSectionAppearance() {
		let appearance = fullHeightSidebarWidth > 0 ? AppDefaults.sidebarBackground.appearance : nil
		for view in [gearButton, progressIndicator, countLabel] {
			view.setAppearanceIfNotEqual(appearance)
		}
	}

	func commonInit() {
		heightAnchor.constraint(equalToConstant: Self.height).isActive = true

		// A labeled group, so VoiceOver can find the bar and move through its controls.
		setAccessibilityElement(true)
		setAccessibilityRole(.group)
		setAccessibilityLabel(NSLocalizedString("Status Bar", comment: "Main window status bar accessibility label"))

		gearButton.delegate = self

		progressIndicator.style = .bar
		progressIndicator.controlSize = .small
		progressIndicator.isIndeterminate = false
		progressIndicator.isHidden = true
		countLabel.isHidden = true

		progressIndicator.addGestureRecognizer(NSClickGestureRecognizer(target: self, action: #selector(showActivityWindow(_:))))
		countLabel.addGestureRecognizer(NSClickGestureRecognizer(target: self, action: #selector(countLabelClicked(_:))))

		linkLabel.menu = makeLinkMenu()

		splitHandleView.delegate = self
		splitHandleView.isHidden = true

		themePopUpButton.isBordered = false
		themePopUpButton.controlSize = .small
		themePopUpButton.font = NSFont.systemFont(ofSize: Self.fontSize)
		let themeDescription = NSLocalizedString("Article Theme", comment: "Article Theme")
		themePopUpButton.setAccessibilityLabel(themeDescription)
		themePopUpButton.toolTip = themeDescription

		// The split handle is added last so it’s on top: it straddles the left section’s edge.
		for view in [gearButton, progressIndicator, countLabel, linkLabel, themePopUpButton, splitHandleView] {
			addSubview(view)
		}

		addObservers()

		updateCountLabel()
		updateLinkLabel()
		updateThemePopUpButton()
	}

	func addObservers() {
		NotificationCenter.default.addObserver(self, selector: #selector(handleUnreadCountDidChange(_:)), name: .UnreadCountDidChange, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(handleUnreadCountDidChange(_:)), name: .UnreadCountDidInitialize, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(handleUnreadCountDisplaySettingDidChange(_:)), name: .unreadCountDisplaySettingDidChange, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(handleAccountChildrenDidChange(_:)), name: .ChildrenDidChange, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(handleAccountChildrenDidChange(_:)), name: .BatchUpdateDidPerform, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(handleAccountChildrenDidChange(_:)), name: .UserDidAddAccount, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(handleAccountChildrenDidChange(_:)), name: .UserDidDeleteAccount, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(handleAccountChildrenDidChange(_:)), name: .AccountStateDidChange, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(handleProgressInfoDidChange(_:)), name: .progressInfoDidChange, object: CombinedRefreshProgress.shared)
		NotificationCenter.default.addObserver(self, selector: #selector(handleCalendarDayChanged(_:)), name: .NSCalendarDayChanged, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(handleCurrentLocaleDidChange(_:)), name: NSLocale.currentLocaleDidChangeNotification, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(handleSystemTimeZoneDidChange(_:)), name: .NSSystemTimeZoneDidChange, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(handleArticleThemeNamesDidChange(_:)), name: .ArticleThemeNamesDidChangeNotification, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(handleCurrentArticleThemeDidChange(_:)), name: .CurrentArticleThemeDidChangeNotification, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(handleUserDefaultsDidChange(_:)), name: UserDefaults.didChangeNotification, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(handleFullHeightSidebarDidChange(_:)), name: .fullHeightSidebarDidChange, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(handleSidebarBackgroundDidChange(_:)), name: .sidebarBackgroundDidChange, object: nil)
	}

	/// Text for the count and the link.
	static func attributedString(_ string: String, font: NSFont, lineBreakMode: NSLineBreakMode) -> NSAttributedString {
		let paragraphStyle = NSMutableParagraphStyle()
		paragraphStyle.lineBreakMode = lineBreakMode
		let attributes: [NSAttributedString.Key: Any] = [
			.font: font,
			.foregroundColor: textColor,
			.paragraphStyle: paragraphStyle
		]
		return NSAttributedString(string: string, attributes: attributes)
	}

	/// Positions a view by its alignment rect — as Auto Layout would, so text fields’ built-in insets aren’t counted —
	/// vertically centered in the content area and aligned to device pixels. Returns the alignment rect.
	@discardableResult
	func place(_ view: NSView, x: CGFloat, width: CGFloat, contentHeight: CGFloat) -> NSRect {
		let height = view.intrinsicContentSize.height
		let alignmentRect = NSRect(x: x, y: (contentHeight - height) / 2, width: max(width, 0), height: height)
		view.frame = backingAlignedRect(view.frame(forAlignmentRect: alignmentRect), options: .alignAllEdgesNearest)
		return alignmentRect
	}

	// MARK: - Count

	@objc func updateCountLabel() {
		let progressInfo = CombinedRefreshProgress.shared.progressInfo
		progressIndicator.isHidden = progressInfo.isComplete

		if progressInfo.isComplete {
			setCountText(countText())
		} else {
			progressIndicator.maxValue = Double(progressInfo.numberOfTasks)
			progressIndicator.doubleValue = Double(progressInfo.numberCompleted)
			let formatString = NSLocalizedString("%@ of %@", comment: "Status bar progress")
			setCountText(String(format: formatString, NSNumber(value: progressInfo.numberCompleted), NSNumber(value: progressInfo.numberOfTasks)))
		}
		needsLayout = true
	}

	func setCountText(_ text: String) {
		let font = NSFont.monospacedDigitSystemFont(ofSize: Self.fontSize, weight: .regular)
		countLabel.attributedStringValue = Self.attributedString(text, font: font, lineBreakMode: .byTruncatingTail)
	}

	static var showsUnreadCounts: Bool {
		AppDefaults.unreadCountDisplay == .count
	}

	/// The saved mode, except that the unread count becomes the last refresh time when unread counts are hidden (hidden or a dot).
	var effectiveCountMode: StatusBarCountMode {
		let mode = AppDefaults.statusBarCountMode
		if mode == .unreadCount && !Self.showsUnreadCounts {
			return .lastRefresh
		}
		return mode
	}

	func countText() -> String {
		switch effectiveCountMode {
		case .lastRefresh:
			guard let lastRefreshDate = AccountManager.shared.lastRefreshCompletedDate else {
				return NSLocalizedString("Not updated yet", comment: "Status bar: no refresh has completed yet")
			}
			let formatString = NSLocalizedString("Updated %@", comment: "Updated")
			return String(format: formatString, Self.lastRefreshDateString(lastRefreshDate))

		case .unreadCount:
			let formatString = NSLocalizedString("%d unread", comment: "Unread")
			return String.localizedStringWithFormat(formatString, AccountManager.shared.unreadCount)

		case .foldersAndFeeds:
			let accounts = AccountManager.shared.activeAccounts
			let folderCount = accounts.reduce(0) { $0 + ($1.folders?.count ?? 0) }
			let feedCount = accounts.reduce(0) { $0 + $1.flattenedFeeds().count }
			let attributedString = AttributedString(localized: "^[\(folderCount) folder](inflect: true), ^[\(feedCount) feed](inflect: true)", comment: "Status bar: number of folders and feeds")
			return String(attributedString.characters)
		}
	}

	/// Just the time when it’s today, otherwise the date and time — in the user’s locale.
	static func lastRefreshDateString(_ date: Date) -> String {
		if Calendar.current.isDateInToday(date) {
			return date.formatted(date: .omitted, time: .shortened)
		}
		return date.formatted(date: .numeric, time: .shortened)
	}

	// MARK: - Link

	/// The link’s contextual menu. Copy copies the whole link, with its scheme.
	func makeLinkMenu() -> NSMenu {
		let menu = NSMenu()
		let copyItem = NSMenuItem(title: NSLocalizedString("Copy", comment: "Command"), action: #selector(copyLink(_:)), keyEquivalent: "")
		copyItem.target = self
		menu.addItem(copyItem)
		return menu
	}

	func updateLinkLabel() {
		guard let link, !link.isEmpty else {
			linkLabel.stringValue = ""
			linkLabel.toolTip = nil
			return
		}
		let font = NSFont.systemFont(ofSize: Self.fontSize)
		linkLabel.attributedStringValue = Self.attributedString(link.strippingHTTPOrHTTPSScheme, font: font, lineBreakMode: .byTruncatingMiddle)
		linkLabel.toolTip = link
	}

	// MARK: - Theme

	func updateThemePopUpButton() {
		let menu = ArticleThemesManager.shared.makeArticleThemeMenu()
		menu.addItem(NSMenuItem.separator())
		addThemeCommand(to: menu, title: NSLocalizedString("Open Themes Folder", comment: "Open Themes Folder"), action: #selector(openThemesFolder(_:)))
		addThemeCommand(to: menu, title: NSLocalizedString("Open Themes Gallery", comment: "Open Themes Gallery"), action: #selector(openThemesGallery(_:)))
		themePopUpButton.menu = menu
		selectCurrentThemeInPopUpButton()
		updateThemePopUpButtonVisibility()
	}

	func addThemeCommand(to menu: NSMenu, title: String, action: Selector) {
		let menuItem = NSMenuItem(title: title, action: action, keyEquivalent: "")
		menuItem.target = self
		menu.addItem(menuItem)
	}

	/// Choosing a command in the pop-up button selects it, so this puts the current theme back.
	func selectCurrentThemeInPopUpButton() {
		themePopUpButton.selectItem(at: themePopUpButton.indexOfItem(withRepresentedObject: ArticleThemesManager.shared.currentThemeName))
	}

	func updateThemePopUpButtonVisibility() {
		let isHidden = !AppDefaults.showStatusBarThemeMenu
		guard themePopUpButton.isHidden != isHidden else {
			return
		}
		themePopUpButton.isHidden = isHidden
		needsLayout = true
	}
}
