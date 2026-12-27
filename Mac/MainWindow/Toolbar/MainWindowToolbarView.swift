//
//  MainWindowToolbarView.swift
//  NetNewsWire
//
//  Created by Brent Simmons on 12/8/26.
//

import AppKit

/// The bar across the top of the main window, from edge to edge: one row with the traffic lights, buttons, window title, and search field.
/// Dragging it moves the window.
/// The Toggle Sidebar button is always just past the traffic lights. The window title always lines up with the timeline cells’ unread indicator,
/// except with the sidebar collapsed, when it moves right to make room for the Toggle Sidebar button.
/// The sidebar group ends just before the sidebar’s edge, the timeline group just before the timeline’s trailing edge, and the article group at the search field.
/// Timeline buttons that don’t fit over the timeline move just past its trailing edge, followed by sidebar buttons that don’t fit over the sidebar,
/// or all of them with the sidebar collapsed. A group on a shared glass capsule moves as a whole. Otherwise buttons move one at a time, last ones first.
/// Buttons that still don’t fit move to a menu just before the search field, rather than moving the title.
/// Buttons send their actions through the responder chain.
/// Subviews are laid out manually in `layout()`.
final class MainWindowToolbarView: NSView, NSMenuItemValidation {

	/// Includes the bottom line. Taller in Icon and Text, for the labels under the icons.
	static var height: CGFloat {
		AppDefaults.toolbarDisplayMode == .iconAndText ? iconAndTextHeight : iconOnlyHeight
	}

	let searchField = MainWindowToolbarSearchField()

	/// The sidebar divider’s x position in this view’s coordinates, or nil when the sidebar is collapsed.
	var sidebarDividerPosition: CGFloat? {
		didSet {
			if sidebarDividerPosition != oldValue {
				needsLayout = true
				needsDisplay = true
			}
		}
	}

	/// The narrowest the sidebar can be with the traffic lights and the Toggle Sidebar button, with its label, over it.
	/// Fits Text Only’s label, the widest, in every display mode, so changing modes doesn’t resize the sidebar.
	static func sidebarMinimumWidth(in window: NSWindow) -> CGFloat {
		let labelTextWidth = (MainWindowToolbarItem.toggleSidebar.title as NSString).size(withAttributes: [.font: MainWindowToolbarButton.labelFont]).width.rounded(.up)
		let buttonWidth = max(glassGroupHeight, labelTextWidth + (labelHorizontalPadding * 2))
		return trafficLightsMaxX(in: window) + spaceAfterTrafficLights + buttonWidth + spaceAfterToggleSidebarButtonAtMinimumWidth
	}

	/// The narrowest the timeline can be with the title, at its minimum width, and the Mark All as Read and Read Articles Filter
	/// control group, as in Icon Only, over it. The same in every display mode, so changing modes doesn’t resize the timeline.
	static var timelineMinimumWidth: CGFloat {
		let controlGroupWidth = (buttonSize * 2) + buttonSpacing + (glassGroupHorizontalPadding * 2)
		return timelineUnreadIndicatorInset + titleMinimumWidth + spaceBetweenGroups + controlGroupWidth + spaceBeforeTimelineDivider
	}

	/// The width of the toolbar a full-height sidebar covers, or 0.
	var fullHeightSidebarWidth: CGFloat {
		guard AppDefaults.fullHeightSidebar, let sidebarDividerPosition else {
			return 0
		}
		return min(max(sidebarDividerPosition, 0), bounds.width)
	}

	/// The x position of the divider between the timeline and the article view, in this view’s coordinates.
	/// Nil when there is no such divider, as in column layout.
	var timelineDividerPosition: CGFloat? {
		didSet {
			if timelineDividerPosition != oldValue {
				needsLayout = true
			}
		}
	}

	/// The x position of the timeline cells’ unread indicator’s leading edge, in this view’s coordinates.
	/// The window title lines up with it. Nil when not yet known.
	var timelineUnreadIndicatorPosition: CGFloat? {
		didSet {
			if timelineUnreadIndicatorPosition != oldValue {
				needsLayout = true
			}
		}
	}

	/// The split view controller whose sidebar the Toggle Sidebar button shows and hides.
	/// The button isn’t validated like the others: `NSSplitViewController` sets a validated item’s title, which the button would draw.
	var sidebarToggleTarget: NSSplitViewController? {
		get {
			toggleSidebarButton.target as? NSSplitViewController
		}
		set {
			toggleSidebarButton.target = newValue
			toggleSidebarButton.isEnabled = newValue != nil
		}
	}

	var newSidebarItemMenu: NSMenu? {
		didSet {
			addMenuButton.pullDownMenu = newSidebarItemMenu
		}
	}

	var articleThemeMenu: NSMenu? {
		didSet {
			articleThemeMenuButton.pullDownMenu = articleThemeMenu
		}
	}

	private let titleLabel = NSTextField(labelWithString: "")
	private let subtitleLabel = NSTextField(labelWithString: "")
	private let translucentMaterialView = makeTranslucentMaterialView()
	// With glass buttons, each group of buttons sits on one glass capsule.
	private let sidebarGroupGlassView = makeGroupGlassView()
	private let timelineGroupGlassView = makeGroupGlassView()
	private let articleGroupGlassView = makeGroupGlassView()
	private let overflowGroupGlassView = makeGroupGlassView()
	private let searchFieldGlassView = makeGroupGlassView()
	private var titleObservation: NSKeyValueObservation?
	private var subtitleObservation: NSKeyValueObservation?
	// The key views’ order at the last layout, to tell when the window’s key view loop needs rebuilding.
	private var keyViewOrder = [ObjectIdentifier]()

	private let toggleSidebarButton = makeButton(MainWindowToolbarItem.toggleSidebar.image, #selector(NSSplitViewController.toggleSidebar(_:)), MainWindowToolbarItem.toggleSidebar.title)
	private let refreshButton = makeButton(MainWindowToolbarItem.refresh.image, #selector(AppDelegate.refreshAll(_:)), MainWindowToolbarItem.refresh.title)
	private let addMenuButton = makeMenuButton(MainWindowToolbarItem.add.image, MainWindowToolbarItem.add.title)
	private let markAllAsReadButton = makeButton(MainWindowToolbarItem.markAllAsRead.image, #selector(MainWindowController.markAllAsRead(_:)), MainWindowToolbarItem.markAllAsRead.title)
	private let readArticlesFilterButton = makeReadArticlesFilterButton()
	private let cleanUpButton = makeButton(MainWindowToolbarItem.cleanUp.image, #selector(MainWindowController.cleanUp(_:)), MainWindowToolbarItem.cleanUp.title)
	private let markReadButton = makeButton(MainWindowToolbarItem.markRead.image, #selector(MainWindowController.toggleRead(_:)), MainWindowToolbarItem.markRead.title)
	private let starButton = makeButton(MainWindowToolbarItem.star.image, #selector(MainWindowController.toggleStarred(_:)), MainWindowToolbarItem.star.title)
	private let nextUnreadButton = makeButton(MainWindowToolbarItem.nextUnread.image, #selector(MainWindowController.nextUnread(_:)), MainWindowToolbarItem.nextUnread.title)
	private let readerViewButton = makeReaderViewButton()
	private let shareButton = makeShareButton()
	private let openInBrowserButton = makeButton(MainWindowToolbarItem.openInBrowser.image, #selector(MainWindowController.openArticleInBrowser(_:)), MainWindowToolbarItem.openInBrowser.title)
	private let articleThemeMenuButton = makeMenuButton(MainWindowToolbarItem.articleThemeMenu.image, MainWindowToolbarItem.articleThemeMenu.title)
	// Shows the buttons that don’t fit.
	private let overflowButton = makeOverflowButton()
	private var overflowedButtons = [MainWindowToolbarButton]()
	private let splitHandleView = SidebarSplitHandleView()
	// Behind the button under the pointer, as in a standard toolbar.
	private let hoverHighlightView = makeHoverHighlightView()
	private var dragStartDividerPosition: CGFloat?
	private var buttonGlassViews = [ObjectIdentifier: NSView]()
	// The items the person chose to show. Hidden buttons include these when they’re in the overflow menu.
	private var shownItems = Set<MainWindowToolbarItem>()

	// The title, with the subtitle (such as the unread count) below it in smaller, lighter text.
	private static let titleFont = NSFont.systemFont(ofSize: 13, weight: .semibold)
	// A title too long for one line takes the subtitle’s place and wraps to this many lines.
	private static let maximumTitleLineCount = 2
	private static let subtitleFont = NSFont.systemFont(ofSize: 11)

	private static let iconOnlyHeight: CGFloat = 52
	private static let iconAndTextHeight: CGFloat = 66
	// The icons’ vertical center, measured down from the top, which the traffic lights, title, and search field line up with.
	// The same in every display mode: in Icon and Text, the labels go below, into the extra height.
	private static let iconCenterYFromTop = iconOnlyHeight / 2
	// In Icon and Text, each button’s icon sits on its own glass, as in a standard toolbar, rather than its group sharing one capsule.
	private static let buttonGlassHorizontalPadding: CGFloat = 4
	private static let buttonSize = MainWindowToolbarButton.imageCanvasSize.width
	// A menu button’s symbol, then a small chevron, like a pull-down menu.
	private static let chevronCanvasWidth: CGFloat = 12
	private static let menuButtonWidth = buttonSize + chevronCanvasWidth
	private static let chevronSymbolName = "chevron.down"
	private static let chevronConfiguration = NSImage.SymbolConfiguration(pointSize: 9, weight: .semibold)
	// Room on each side of a label.
	private static let labelHorizontalPadding: CGFloat = 4
	private static let overflowSymbolName = "chevron.right.2"
	private static let overflowSymbolConfiguration = NSImage.SymbolConfiguration(pointSize: 13, weight: .semibold)
	private static let glassGroupHeight: CGFloat = 36
	private static let glassGroupHorizontalPadding: CGFloat = 6
	private static let hoverHighlightHeight: CGFloat = 28
	// How far the hover highlight reaches past each side of its button.
	private static let hoverHighlightHorizontalOutset: CGFloat = 3
	private static let buttonSpacing: CGFloat = 12

	private static let leadingMargin: CGFloat = 12
	private static let trailingMargin: CGFloat = 12
	private static let spaceAfterTrafficLights: CGFloat = 20
	private static let spaceAfterToggleSidebarButtonAtMinimumWidth: CGFloat = 8
	private static let spaceBeforeSidebarDivider: CGFloat = 8
	// Plain buttons have no capsule to pad them, so they need more room.
	private static let spaceBeforeSidebarDividerWithPlainButtons: CGFloat = 16
	private static let spaceAfterSidebarDivider: CGFloat = 12
	// The sidebar divider’s drag area, which stays clear of the buttons on either side.
	private static let splitHandleReachBeforeDivider: CGFloat = 4
	private static let splitHandleReachAfterDivider: CGFloat = 4
	private static let spaceBeforeTimelineDivider: CGFloat = 8
	private static let spaceAfterTimelineDivider: CGFloat = 8
	private static let spaceBeforeSearchField: CGFloat = 12
	private static let spaceBeforeGlassSearchField: CGFloat = 20
	// The same for every title, so the buttons don’t move when the title changes.
	private static let titleMinimumWidth: CGFloat = 96
	// From the timeline’s leading edge: the inset table style’s 16 points, then the cell’s padding.
	private static let timelineUnreadIndicatorInset: CGFloat = 20
	private static let spaceBetweenGroups: CGFloat = 12
	// In column layout, so the timeline and article groups read as two groups.
	private static let spaceBetweenButtonGroupsWithoutTimelineDivider: CGFloat = 24
	private static let trafficLightButtonTypes: [NSWindow.ButtonType] = [.closeButton, .miniaturizeButton, .zoomButton]
	// Where the shipping app, with a standard toolbar, centers the close button.
	private static let closeButtonCenterXFromLeadingEdge: CGFloat = 26
	private static let searchFieldMaximumWidth: CGFloat = 256
	private static let searchFieldMinimumWidth: CGFloat = 100
	/// On glass, the search field sits inside its capsule with this much room at each end.
	private static let glassSearchFieldHorizontalPadding: CGFloat = 8

	// The system setting for what double-clicking a title bar does.
	private static let doubleClickActionKey = "AppleActionOnDoubleClick"
	private static let doubleClickActionMinimize = "Minimize"
	private static let doubleClickActionNone = "None"

	override init(frame frameRect: NSRect) {
		super.init(frame: frameRect)
		commonInit()
	}

	required init?(coder: NSCoder) {
		super.init(coder: coder)
		commonInit()
	}

	/// Not opaque when translucent, or over a full-height sidebar, where the split view’s sidebar shows through.
	override var isOpaque: Bool {
		AppDefaults.toolbarBackground != .translucent && fullHeightSidebarWidth == 0
	}

	override var mouseDownCanMoveWindow: Bool {
		true
	}

	override func acceptsFirstMouse(for event: NSEvent?) -> Bool {
		true
	}

	override func viewDidMoveToWindow() {
		super.viewDidMoveToWindow()
		observeWindow()
	}

	override func layout() {
		super.layout()
		layoutTranslucentMaterialView()
		// The traffic lights first, since the row starts after them.
		positionTrafficLights()
		updateTrafficLightsAppearance()
		layoutRow()
		updateHoverHighlight()
		layoutSplitHandle()
		updateKeyViewLoopIfNeeded()
	}

	/// The visible buttons, title, subtitle, and search field, in visual order. Decorative views are left out.
	override func accessibilityChildren() -> [Any]? {
		inVisualOrder(visible(allButtons + [overflowButton]) + visible([titleLabel, subtitleLabel]) + [searchField])
	}

	override func viewDidChangeBackingProperties() {
		super.viewDidChangeBackingProperties()
		needsLayout = true
		needsDisplay = true
	}

	override func draw(_ dirtyRect: NSRect) {
		// A full-height sidebar shows through, with no fill or bottom line.
		let sidebarWidth = fullHeightSidebarWidth
		let toolbarRect = NSRect(x: bounds.minX + sidebarWidth, y: bounds.minY, width: bounds.width - sidebarWidth, height: bounds.height)
		let isMain = window?.isMainWindow ?? false
		switch AppDefaults.toolbarBackground {
		case .translucent:
			// The material view draws it.
			break
		case .solid:
			ToolbarColors.solid.setFill()
			toolbarRect.fill()
		case .gradient:
			// Toward the bottom: down in a flipped view, up otherwise.
			let angle: CGFloat = isFlipped ? 90 : -90
			NSGradient(starting: ToolbarColors.gradientTop(isMain: isMain), ending: ToolbarColors.gradientBottom(isMain: isMain))?.draw(in: toolbarRect, angle: angle)
			ToolbarColors.gradientTopHighlight.setFill()
			NSRect(x: toolbarRect.minX, y: bounds.maxY - hairlineThickness, width: toolbarRect.width, height: hairlineThickness).fill(using: .sourceOver)
		}

		ToolbarColors.bottomLine(for: AppDefaults.toolbarBackground, isMain: isMain).setFill()
		// Blended, since the system separator color is translucent.
		NSRect(x: toolbarRect.minX, y: bounds.minY, width: toolbarRect.width, height: hairlineThickness).fill(using: .sourceOver)

		if sidebarWidth > 0 {
			drawFullHeightSidebarDivider(x: bounds.minX + sidebarWidth)
		}
	}

	override func mouseDown(with event: NSEvent) {
		guard let window else {
			return
		}
		if event.clickCount == 2 {
			performDoubleClickAction(window)
		} else {
			window.performDrag(with: event)
		}
	}

	/// Every button and the search field, hidden or not.
	var allKeyViews: [NSView] {
		allButtons + [overflowButton, searchField]
	}

	/// The visible buttons and the search field, in visual order. Disabled buttons stay in the list:
	/// AppKit skips them, since they can’t become key views.
	var keyViewsInOrder: [NSView] {
		inVisualOrder(visible(allButtons + [overflowButton]) + [searchField])
	}

	/// Enables each button, and lets the validator update its image and tooltip, using the responder that would handle its action.
	func validateButtons() {
		for button in validatedButtons where !button.isHidden {
			guard let action = button.action, let target = NSApp.target(forAction: action, to: button.target, from: button) else {
				button.isEnabled = false
				continue
			}
			if let validator = target as? NSUserInterfaceValidations {
				button.isEnabled = validator.validateUserInterfaceItem(button)
			} else {
				button.isEnabled = true
			}
		}
		updateHoverHighlight()
	}

	// MARK: - Notifications

	@objc func handleToolbarVisibleItemsDidChange(_ notification: Notification) {
		updateButtonVisibility()
	}

	@objc func handleToolbarButtonColorsDidChange(_ notification: Notification) {
		updateButtonColors()
	}

	@objc func handleToolbarButtonStyleDidChange(_ notification: Notification) {
		updateButtonStyle()
	}

	@objc func handleToolbarDisplayModeDidChange(_ notification: Notification) {
		updateDisplayMode()
	}

	@objc func handleToolbarBackgroundDidChange(_ notification: Notification) {
		needsLayout = true
		needsDisplay = true
	}

	@objc func handleFullHeightSidebarDidChange(_ notification: Notification) {
		needsLayout = true
		needsDisplay = true
	}

	@objc func handleSidebarBackgroundDidChange(_ notification: Notification) {
		needsLayout = true
	}

	@objc func handleWindowDidBecomeMain(_ notification: Notification) {
		updateTitleColor()
		// The gradient background flattens when the window isn’t main.
		needsDisplay = true
	}

	@objc func handleWindowDidResignMain(_ notification: Notification) {
		updateTitleColor()
		needsDisplay = true
	}

	@objc func handleWindowDidUpdate(_ notification: Notification) {
		validateButtons()
	}

	@objc func handleWindowDidEnterFullScreen(_ notification: Notification) {
		// The traffic lights leave the toolbar in full screen.
		needsLayout = true
	}

	@objc func handleWindowDidExitFullScreen(_ notification: Notification) {
		needsLayout = true
	}

	@objc func handleTitlebarFrameDidChange(_ notification: Notification) {
		// AppKit posts these late and out of order while it lays out the title bar, so the traffic lights move in the next layout pass, before drawing.
		needsLayout = true
	}

	// MARK: - Actions

	@objc func chooseDisplayMode(_ sender: NSMenuItem) {
		guard let displayMode = sender.representedObject as? ToolbarDisplayMode else {
			return
		}
		AppDefaults.toolbarDisplayMode = displayMode
	}

	// MARK: - NSMenuItemValidation

	func validateMenuItem(_ menuItem: NSMenuItem) -> Bool {
		if menuItem.action == #selector(chooseDisplayMode(_:)), let displayMode = menuItem.representedObject as? ToolbarDisplayMode {
			menuItem.state = displayMode == AppDefaults.toolbarDisplayMode ? .on : .off
		}
		return true
	}
}

// MARK: - MainWindowToolbarButtonDelegate

extension MainWindowToolbarView: MainWindowToolbarButtonDelegate {

	func toolbarButtonMouseInsideDidChange(_ button: MainWindowToolbarButton) {
		updateHoverHighlight()
	}
}

// MARK: - SidebarSplitHandleViewDelegate

extension MainWindowToolbarView: SidebarSplitHandleViewDelegate {

	func splitHandleViewDidBeginDragging(_ splitHandleView: SidebarSplitHandleView) {
		dragStartDividerPosition = sidebarDividerPosition
	}

	func splitHandleView(_ splitHandleView: SidebarSplitHandleView, didDragBy distance: CGFloat) {
		guard let dragStartDividerPosition, let splitView = sidebarToggleTarget?.splitView else {
			return
		}
		let position = splitView.convert(NSPoint(x: dragStartDividerPosition + distance, y: 0), from: self)
		splitView.setPosition(position.x, ofDividerAt: 0)
	}
}

// MARK: - Colors

private struct ToolbarColors {

	// Measured from a standard toolbar’s Liquid Glass button in light mode.
	@MainActor static let hoverHighlight = NSColor.dynamicColor(light: NSColor(white: 0, alpha: 0.04), dark: NSColor(white: 1, alpha: 0.08))
	@MainActor static let solidBottomLine = NSColor.dynamicGray(light: 224, dark: 10)
	@MainActor static let solid = NSColor.dynamicColor(light: NSColor(srgbRed: 246 / 255, green: 248 / 255, blue: 249 / 255, alpha: 1), dark: NSColor(srgbRed: 71 / 255, green: 73 / 255, blue: 76 / 255, alpha: 1))

	// The gradient evokes the unified title bar and toolbar of Mac OS X before Yosemite, which went nearly flat when the window wasn’t main.
	@MainActor static let mainGradientTop = NSColor.dynamicGray(light: 236, dark: 48)
	@MainActor static let mainGradientBottom = NSColor.dynamicGray(light: 206, dark: 36)
	@MainActor static let mainGradientBottomLine = NSColor.dynamicGray(light: 168, dark: 10)
	@MainActor static let nonMainGradientTop = NSColor.dynamicGray(light: 246, dark: 48)
	@MainActor static let nonMainGradientBottom = NSColor.dynamicGray(light: 236, dark: 36)
	@MainActor static let nonMainGradientBottomLine = NSColor.dynamicGray(light: 196, dark: 10)
	/// Along the window’s top edge, as if lit from above.
	@MainActor static let gradientTopHighlight = NSColor.dynamicColor(light: NSColor(white: 250 / 255, alpha: 1), dark: .clear)

	@MainActor static func gradientTop(isMain: Bool) -> NSColor {
		isMain ? mainGradientTop : nonMainGradientTop
	}

	@MainActor static func gradientBottom(isMain: Bool) -> NSColor {
		isMain ? mainGradientBottom : nonMainGradientBottom
	}

	/// Darker than the fill just above it: the system separator over the material, darker still under the gradient’s darker bottom.
	@MainActor static func bottomLine(for background: ToolbarBackground, isMain: Bool) -> NSColor {
		switch background {
		case .translucent:
			.separatorColor
		case .solid:
			solidBottomLine
		case .gradient:
			isMain ? mainGradientBottomLine : nonMainGradientBottomLine
		}
	}
}

// MARK: - Private

private extension MainWindowToolbarView {

	/// Every button, in toolbar order, with its item.
	var buttonsByItem: [(MainWindowToolbarItem, MainWindowToolbarButton)] {
		[(.toggleSidebar, toggleSidebarButton), (.refresh, refreshButton), (.add, addMenuButton), (.markAllAsRead, markAllAsReadButton), (.readArticlesFilter, readArticlesFilterButton), (.cleanUp, cleanUpButton), (.markRead, markReadButton), (.star, starButton), (.nextUnread, nextUnreadButton), (.readerView, readerViewButton), (.share, shareButton), (.openInBrowser, openInBrowserButton), (.articleThemeMenu, articleThemeMenuButton)]
	}

	// The groups’ visible buttons.

	var sidebarGroup: [NSView] {
		shown([refreshButton, addMenuButton])
	}

	var timelineGroup: [NSView] {
		shown([markAllAsReadButton, readArticlesFilterButton, cleanUpButton])
	}

	var articleGroup: [NSView] {
		shown([markReadButton, starButton, nextUnreadButton, readerViewButton, shareButton, openInBrowserButton, articleThemeMenuButton])
	}

	var allButtons: [NSView] {
		buttonsByItem.map { $0.1 }
	}

	var validatedButtons: [MainWindowToolbarButton] {
		[refreshButton, markAllAsReadButton, readArticlesFilterButton, cleanUpButton, markReadButton, starButton, nextUnreadButton, readerViewButton, shareButton, openInBrowserButton]
	}

	var groupGlassViews: [NSView] {
		[sidebarGroupGlassView, timelineGroupGlassView, articleGroupGlassView, overflowGroupGlassView, searchFieldGlassView]
	}

	/// Glass needs macOS 26 or later. Earlier systems draw plain.
	/// Text Only draws like the plain style, whatever the style setting.
	var usesGlassButtons: Bool {
		guard #available(macOS 26, *) else {
			return false
		}
		return AppDefaults.toolbarButtonStyle == .glass && AppDefaults.toolbarDisplayMode != .textOnly
	}

	/// Whether each group of buttons shares one glass capsule. In Icon and Text, each button has its own glass instead.
	var usesGroupGlass: Bool {
		usesGlassButtons && AppDefaults.toolbarDisplayMode != .iconAndText
	}

	/// The title bar material a standard toolbar uses, blending with the content that scrolls under it.
	static func makeTranslucentMaterialView() -> NSVisualEffectView {
		let materialView = NSVisualEffectView()
		materialView.material = .titlebar
		materialView.blendingMode = .withinWindow
		materialView.state = .followsWindowActiveState
		return materialView
	}

	static func makeHoverHighlightView() -> NSBox {
		let box = NSBox()
		box.boxType = .custom
		box.borderWidth = 0
		box.titlePosition = .noTitle
		box.contentViewMargins = .zero
		box.fillColor = ToolbarColors.hoverHighlight
		return box
	}

	static func makeGroupGlassView() -> NSView {
		guard #available(macOS 26, *) else {
			return NSView()
		}
		let glassView = NSGlassEffectView()
		glassView.cornerRadius = glassGroupHeight / 2
		return glassView
	}

	static func makeButton(_ image: NSImage, _ action: Selector, _ title: String) -> MainWindowToolbarButton {
		let button = MainWindowToolbarButton(image: image, target: nil, action: action)
		configureButton(button, title: title)
		return button
	}

	/// Click to toggle the current place. Hold for the Hide Read Articles In menu.
	static func makeReadArticlesFilterButton() -> MainWindowToolbarHoldMenuButton {
		let button = MainWindowToolbarHoldMenuButton(image: MainWindowToolbarItem.readArticlesFilter.image, target: nil, action: #selector(MainWindowController.toggleReadArticlesFilter(_:)))
		button.makeHoldMenu = {
			appDelegate.makeHideReadArticlesMenu()
		}
		configureButton(button, title: MainWindowToolbarItem.readArticlesFilter.title)
		return button
	}

	static func makeReaderViewButton() -> ArticleExtractorButton {
		let button = ArticleExtractorButton()
		button.action = #selector(MainWindowController.toggleArticleExtractor(_:))
		configureButton(button, title: MainWindowToolbarItem.readerView.title)
		return button
	}

	static func makeShareButton() -> MainWindowToolbarButton {
		let button = makeButton(MainWindowToolbarItem.share.image, #selector(MainWindowController.toolbarShowShareMenu(_:)), MainWindowToolbarItem.share.title)
		// The share picker appears on mouse down, like a menu.
		button.sendAction(on: .leftMouseDown)
		button.setAccessibilityRole(.menuButton)
		return button
	}

	static func makeMenuButton(_ image: NSImage, _ title: String) -> MainWindowToolbarMenuButton {
		let button = MainWindowToolbarMenuButton(image: makeMenuImage(image), target: nil, action: nil)
		configureButton(button, title: title)
		button.labelTrailingImage = makeChevronImage()
		button.setAccessibilityRole(.menuButton)
		return button
	}

	static func makeOverflowButton() -> MainWindowToolbarMenuButton {
		let button = MainWindowToolbarMenuButton(frame: .zero)
		button.imageSymbolConfiguration = overflowSymbolConfiguration
		button.image = NSImage(systemSymbolName: overflowSymbolName, accessibilityDescription: nil)
		button.colorPair = ToolbarButtonColorPair(light: .blackOrWhite, dark: .blackOrWhite)
		configureButton(button, title: NSLocalizedString("More Toolbar Items", comment: "Tooltip and accessibility label for the toolbar button that shows the buttons that don’t fit"))
		button.setAccessibilityRole(.menuButton)
		button.isHidden = true
		return button
	}

	/// The image, then a small chevron.
	static func makeMenuImage(_ image: NSImage) -> NSImage {
		let alignedImage = MainWindowToolbarButton.alignedImage(image)
		guard let chevronImage = makeChevronImage() else {
			return alignedImage
		}
		let menuImage = NSImage(size: NSSize(width: menuButtonWidth, height: alignedImage.size.height), flipped: false) { _ in
			alignedImage.draw(in: NSRect(origin: .zero, size: alignedImage.size))
			chevronImage.draw(in: NSRect(origin: NSPoint(x: alignedImage.size.width, y: 0), size: chevronImage.size))
			return true
		}
		menuImage.isTemplate = true
		return menuImage
	}

	/// A small chevron, as tall as a button’s image, like a pull-down menu’s.
	static func makeChevronImage() -> NSImage? {
		guard let chevronSymbol = NSImage(systemSymbolName: chevronSymbolName, accessibilityDescription: nil) else {
			return nil
		}
		let chevronCanvasSize = NSSize(width: chevronCanvasWidth, height: MainWindowToolbarButton.imageCanvasSize.height)
		return MainWindowToolbarButton.alignedImage(chevronSymbol, configuration: chevronConfiguration, canvasSize: chevronCanvasSize)
	}

	static func configureButton(_ button: MainWindowToolbarButton, title: String) {
		button.isBordered = false
		button.imagePosition = .imageOnly
		button.imageScaling = .scaleNone
		button.label = title
		button.toolTip = title
		button.setAccessibilityLabel(title)
	}

	func commonInit() {
		setAccessibilityRole(.toolbar)
		setAccessibilityLabel(NSLocalizedString("Toolbar", comment: "Toolbar"))

		// Right-clicks on the buttons reach this menu too, since they have none of their own.
		menu = makeContextualMenu()

		addSubview(translucentMaterialView)

		titleLabel.font = Self.titleFont
		titleLabel.lineBreakMode = .byWordWrapping
		titleLabel.maximumNumberOfLines = Self.maximumTitleLineCount
		titleLabel.cell?.wraps = true
		titleLabel.cell?.truncatesLastVisibleLine = true
		addSubview(titleLabel)

		subtitleLabel.font = Self.subtitleFont
		subtitleLabel.lineBreakMode = .byTruncatingTail
		addSubview(subtitleLabel)

		for glassView in groupGlassViews {
			glassView.isHidden = true
			addSubview(glassView)
		}

		// Behind the buttons.
		for button in allButtons + [overflowButton] {
			let glassView = Self.makeGroupGlassView()
			glassView.isHidden = true
			addSubview(glassView)
			buttonGlassViews[ObjectIdentifier(button)] = glassView
		}

		// Above the glass, behind the buttons.
		hoverHighlightView.isHidden = true
		addSubview(hoverHighlightView)

		for (item, button) in buttonsByItem {
			button.possibleLabels = item.labels
			button.possibleTextOnlyLabels = item.textOnlyLabels
			button.delegate = self
			addSubview(button)
		}
		overflowButton.delegate = self
		overflowButton.makePullDownMenu = { [weak self] in
			self?.makeOverflowMenu()
		}
		addSubview(overflowButton)

		let searchDescription = NSLocalizedString("Search", comment: "Search")
		searchField.toolTip = searchDescription
		searchField.setAccessibilityLabel(searchDescription)
		addSubview(searchField)

		// Last, so it’s above the window-dragging background.
		splitHandleView.delegate = self
		splitHandleView.isHidden = true
		addSubview(splitHandleView)

		updateButtonVisibility()
		updateButtonColors()
		updateButtonStyle()
		updateDisplayMode()
		updateTitleColor()

		NotificationCenter.default.addObserver(self, selector: #selector(handleToolbarVisibleItemsDidChange(_:)), name: .toolbarVisibleItemsDidChange, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(handleToolbarButtonColorsDidChange(_:)), name: .toolbarButtonColorsDidChange, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(handleToolbarButtonStyleDidChange(_:)), name: .toolbarButtonStyleDidChange, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(handleToolbarBackgroundDidChange(_:)), name: .toolbarBackgroundDidChange, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(handleToolbarDisplayModeDidChange(_:)), name: .toolbarDisplayModeDidChange, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(handleFullHeightSidebarDidChange(_:)), name: .fullHeightSidebarDidChange, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(handleSidebarBackgroundDidChange(_:)), name: .sidebarBackgroundDidChange, object: nil)
	}

	func visible(_ views: [NSView]) -> [NSView] {
		views.filter { !$0.isHidden }
	}

	/// Left to right. Views at the same x, such as the title and subtitle, keep their order.
	func inVisualOrder(_ views: [NSView]) -> [NSView] {
		views.enumerated().sorted { lhs, rhs in
			if lhs.element.frame.minX != rhs.element.frame.minX {
				return lhs.element.frame.minX < rhs.element.frame.minX
			}
			return lhs.offset < rhs.offset
		}.map { $0.element }
	}

	/// Rebuilds the window’s key view loop when buttons show, hide, or move past one another.
	/// Deferred, so the loop isn’t rebuilt in the middle of layout.
	func updateKeyViewLoopIfNeeded() {
		let updatedKeyViewOrder = keyViewsInOrder.map { ObjectIdentifier($0) }
		guard updatedKeyViewOrder != keyViewOrder else {
			return
		}
		keyViewOrder = updatedKeyViewOrder
		DispatchQueue.main.async { [weak self] in
			self?.window?.recalculateKeyViewLoop()
		}
	}

	func updateButtonVisibility() {
		shownItems = Set(AppDefaults.toolbarVisibleItems)
		updateButtonHiding()
		validateButtons()
		needsLayout = true
	}

	/// Hides the buttons the person didn’t choose and those in the overflow menu.
	func updateButtonHiding() {
		for (item, button) in buttonsByItem {
			button.isHidden = !shownItems.contains(item) || overflowedButtons.contains { $0 === button }
		}
		overflowButton.isHidden = overflowedButtons.isEmpty
	}

	func isShown(_ view: NSView) -> Bool {
		guard let item = buttonsByItem.first(where: { $0.1 === view })?.0 else {
			return false
		}
		return shownItems.contains(item)
	}

	func shown(_ views: [NSView]) -> [NSView] {
		views.filter { isShown($0) }
	}

	/// Icon and Text makes the toolbar taller, which the window’s content follows.
	func updateDisplayMode() {
		let displayMode = AppDefaults.toolbarDisplayMode
		for (_, button) in buttonsByItem {
			button.displayMode = displayMode
		}
		updateButtonStyle()
	}

	/// The display modes, as in a standard toolbar’s contextual menu, then Customize Toolbar.
	func makeContextualMenu() -> NSMenu {
		let menu = NSMenu()
		for displayMode in ToolbarDisplayMode.allCases {
			let menuItem = NSMenuItem(title: displayMode.title, action: #selector(chooseDisplayMode(_:)), keyEquivalent: "")
			menuItem.target = self
			menuItem.representedObject = displayMode
			menu.addItem(menuItem)
		}
		menu.addItem(.separator())
		menu.addItem(withTitle: NSLocalizedString("Customize Toolbar…", comment: "Customize Toolbar…"), action: #selector(AppDelegate.showCustomizeToolbarWindow(_:)), keyEquivalent: "")
		return menu
	}

	/// A menu item for each button that doesn’t fit, with the button’s action, or its menu as a submenu.
	func makeOverflowMenu() -> NSMenu {
		let menu = NSMenu()
		for button in overflowedButtons {
			let menuItem = NSMenuItem(title: button.label, action: button.action, keyEquivalent: "")
			menuItem.target = button.target
			if let menuButton = button as? MainWindowToolbarMenuButton, let submenu = menuButton.pullDownMenu?.copy() as? NSMenu {
				menuItem.submenu = submenu
			}
			menu.addItem(menuItem)
		}
		return menu
	}

	func updateButtonColors() {
		let colors = AppDefaults.toolbarButtonsUseColor ? AppDefaults.toolbarButtonColors : MainWindowToolbarItem.allBlackOrWhiteButtonColors
		for (item, button) in buttonsByItem {
			if let colorPair = colors[item] {
				button.colorPair = colorPair
			}
		}
	}

	func updateButtonStyle() {
		updateSearchFieldStyle()
		needsLayout = true
	}

	/// With glass buttons, the search field is unbezeled, larger, and on a glass capsule as tall as the button groups.
	func updateSearchFieldStyle() {
		let isOnGlass = usesGlassButtons
		searchField.isBezeled = !isOnGlass
		searchField.focusRingType = isOnGlass ? .none : .default
		searchField.controlSize = isOnGlass ? .large : .regular
		searchField.font = NSFont.systemFont(ofSize: NSFont.systemFontSize(for: searchField.controlSize))
	}

	/// Frames the search field, or its glass capsule with the field inside, to end at maxX.
	func layoutSearchField(maxX: CGFloat, width: CGFloat, midY: CGFloat) {
		let searchFieldHeight = searchField.intrinsicContentSize.height
		searchFieldGlassView.isHidden = !usesGlassButtons
		guard usesGlassButtons else {
			searchField.frame = NSRect(x: maxX - width, y: midY - (searchFieldHeight / 2), width: width, height: searchFieldHeight)
			return
		}
		searchFieldGlassView.frame = NSRect(x: maxX - width, y: (midY - (Self.glassGroupHeight / 2)).rounded(), width: width, height: Self.glassGroupHeight)
		searchField.frame = NSRect(x: maxX - width + Self.glassSearchFieldHorizontalPadding, y: (midY - (searchFieldHeight / 2)).rounded(), width: width - (Self.glassSearchFieldHorizontalPadding * 2), height: searchFieldHeight)
	}

	/// Covers the toolbar when it’s translucent, except over a full-height sidebar, which shows through to the top of the window.
	/// Stops above the bottom line, which the material would otherwise cover.
	func layoutTranslucentMaterialView() {
		let isTranslucent = AppDefaults.toolbarBackground == .translucent
		translucentMaterialView.isHidden = !isTranslucent
		guard isTranslucent else {
			return
		}
		let sidebarWidth = fullHeightSidebarWidth
		translucentMaterialView.frame = NSRect(x: bounds.minX + sidebarWidth, y: bounds.minY + hairlineThickness, width: bounds.width - sidebarWidth, height: bounds.height - hairlineThickness)
	}

	/// Puts the highlight behind the enabled button under the pointer, when that button sits on a glass capsule.
	func updateHoverHighlight() {
		let buttons = buttonsByItem.map { $0.1 } + [overflowButton]
		guard let hoveredButton = buttons.first(where: { $0.isMouseInside && !$0.isHidden && $0.isEnabled }) else {
			hoverHighlightView.isHidden = true
			return
		}
		if let glassFrame = soleButtonGlassFrame(hoveredButton) {
			hoverHighlightView.frame = glassFrame
		} else {
			let targetFrame = hoverHighlightTargetFrame(hoveredButton)
			hoverHighlightView.frame = NSRect(x: targetFrame.minX - Self.hoverHighlightHorizontalOutset, y: (targetFrame.midY - (Self.hoverHighlightHeight / 2)).rounded(), width: targetFrame.width + (Self.hoverHighlightHorizontalOutset * 2), height: Self.hoverHighlightHeight)
		}
		hoverHighlightView.cornerRadius = hoverHighlightView.frame.height / 2
		// Over a full-height sidebar, the button’s appearance may differ from the toolbar’s.
		hoverHighlightView.setAppearanceIfNotEqual(hoveredButton.appearance)
		hoverHighlightView.isHidden = false
	}

	/// The glass the button sits on alone, which the highlight fills, as in a standard toolbar: its own glass, in Icon and Text,
	/// or a group’s capsule with no other visible button. Nil when the button shares its glass or has none.
	func soleButtonGlassFrame(_ button: MainWindowToolbarButton) -> NSRect? {
		if let buttonGlassView = buttonGlassViews[ObjectIdentifier(button)], !buttonGlassView.isHidden {
			return buttonGlassView.frame
		}
		guard let groupGlassView = groupGlassViews.first(where: { !$0.isHidden && $0.frame.contains(button.frame) }) else {
			return nil
		}
		let buttonsOnGlass = (allButtons + [overflowButton]).filter { !$0.isHidden && groupGlassView.frame.contains($0.frame) }
		return buttonsOnGlass.count == 1 ? groupGlassView.frame : nil
	}

	/// In Icon and Text, just the icon, at the top of the button. Otherwise, the whole button.
	func hoverHighlightTargetFrame(_ button: MainWindowToolbarButton) -> NSRect {
		let buttonFrame = button.frame
		guard button.displayMode == .iconAndText else {
			return buttonFrame
		}
		let iconWidth = imageWidth(of: button)
		return NSRect(x: buttonFrame.midX - (iconWidth / 2), y: buttonFrame.maxY - Self.buttonSize, width: iconWidth, height: Self.buttonSize)
	}

	/// Straddles the sidebar divider, so dragging there moves the divider instead of the window.
	func layoutSplitHandle() {
		guard let sidebarDividerPosition else {
			splitHandleView.isHidden = true
			return
		}
		splitHandleView.isHidden = false
		splitHandleView.frame = NSRect(x: sidebarDividerPosition - Self.splitHandleReachBeforeDivider, y: bounds.minY, width: Self.splitHandleReachBeforeDivider + Self.splitHandleReachAfterDivider, height: bounds.height)
	}

	/// Continues the sidebar divider up through the toolbar, ending at `x`.
	func drawFullHeightSidebarDivider(x: CGFloat) {
		NSColor.separatorColor.setFill()
		NSRect(x: x - hairlineThickness, y: bounds.minY, width: hairlineThickness, height: bounds.height).fill(using: .sourceOver)
	}

	/// Positions the Toggle Sidebar button and the title first, then fits everything else around them.
	func layoutRow() {
		sidebarGroupGlassView.isHidden = true
		for glassView in buttonGlassViews.values {
			glassView.isHidden = true
		}

		let iconMidY = bounds.maxY - Self.iconCenterYFromTop
		let leadingEdge = leadingEdgeAfterTrafficLights()

		// The Toggle Sidebar button is always plain, since a capsule beside the traffic lights looks crowded.
		var toggleSidebarMaxX: CGFloat?
		if isShown(toggleSidebarButton) {
			toggleSidebarMaxX = place([toggleSidebarButton], x: leadingEdge, midY: iconMidY)
		}

		let titleX = titleLeadingEdge(minimumX: position(after: toggleSidebarMaxX, spacing: Self.spaceBetweenGroups, leadingEdge: leadingEdge))

		var movedSidebarGroup = sidebarGroup
		if let sidebarDividerPosition {
			let minimumX = position(after: toggleSidebarMaxX, spacing: Self.buttonSpacing, leadingEdge: leadingEdge)
			movedSidebarGroup = layoutSidebarGroup(minimumX: minimumX, dividerPosition: sidebarDividerPosition, midY: iconMidY)
		}
		updateButtonAppearances(movedSidebarGroup: movedSidebarGroup)
		layoutGroupsAfterTitle(titleX: titleX, movedSidebarGroup: movedSidebarGroup, midY: iconMidY)

		updateButtonHiding()
	}

	/// The sidebar’s appearance when a full-height sidebar is under part of the toolbar. Nil to inherit.
	var fullHeightSidebarAppearance: NSAppearance? {
		fullHeightSidebarWidth > 0 ? AppDefaults.sidebarBackground.appearance : nil
	}

	/// Buttons over a full-height sidebar use its appearance. Sidebar buttons that don’t fit over it are elsewhere in the toolbar.
	func updateButtonAppearances(movedSidebarGroup: [NSView]) {
		let sidebarAppearance = fullHeightSidebarAppearance
		toggleSidebarButton.setAppearanceIfNotEqual(sidebarAppearance)
		for button in [refreshButton, addMenuButton] {
			let isMoved = movedSidebarGroup.contains { $0 === button }
			button.setAppearanceIfNotEqual(isMoved ? nil : sidebarAppearance)
		}
	}

	/// Lined up with the timeline cells’ unread indicator, or at `minimumX` when the indicator is before it, as with the sidebar collapsed.
	func titleLeadingEdge(minimumX: CGFloat) -> CGFloat {
		if let timelineUnreadIndicatorPosition {
			return max(minimumX, timelineUnreadIndicatorPosition)
		}
		if let sidebarDividerPosition {
			return max(minimumX, sidebarDividerPosition + Self.spaceAfterSidebarDivider)
		}
		return minimumX
	}

	/// Ends the sidebar group just before the sidebar divider. Returns the buttons that don’t fit between `minimumX` and the divider.
	func layoutSidebarGroup(minimumX: CGFloat, dividerPosition: CGFloat, midY: CGFloat) -> [NSView] {
		// Beside a full-height sidebar, the sidebar group is plain, whatever the button style.
		let isOnGlass = usesGlassButtons && fullHeightSidebarWidth == 0
		let maxX = dividerPosition - (isOnGlass ? Self.spaceBeforeSidebarDivider : Self.spaceBeforeSidebarDividerWithPlainButtons)
		let (group, movedGroup) = split(sidebarGroup, fittingWidth: maxX - minimumX, isOnGlass: isOnGlass)
		place(group, x: maxX - groupWidth(group, isOnGlass: isOnGlass), midY: midY, glassView: isOnGlass ? sidebarGroupGlassView : nil)
		return movedGroup
	}

	/// The buttons that fit in `width`, and the rest, which are the last ones. Groups that share a glass capsule aren’t divided.
	func split(_ group: [NSView], fittingWidth width: CGFloat, isOnGlass: Bool) -> (fitting: [NSView], remaining: [NSView]) {
		if usesGroupGlass {
			return groupWidth(group, isOnGlass: isOnGlass) <= width ? (group, []) : ([], group)
		}
		var fitting = group
		var remaining = [NSView]()
		while !fitting.isEmpty && groupWidth(fitting, isOnGlass: isOnGlass) > width {
			remaining.insert(fitting.removeLast(), at: 0)
		}
		return (fitting, remaining)
	}

	/// Lays out the title, the groups after it, and the search field. `movedSidebarGroup` is the sidebar buttons that aren’t over the sidebar.
	/// Timeline buttons that don’t fit between the title’s minimum width and the timeline divider go just past the divider, then the moved sidebar group.
	/// When space past the divider is short, the search field shrinks first, then buttons move to the overflow menu, last ones first.
	func layoutGroupsAfterTitle(titleX: CGFloat, movedSidebarGroup: [NSView], midY: CGFloat) {
		var overflowedViews = [NSView]()
		var movedTimelineGroup = timelineGroup
		var movedSidebarGroup = movedSidebarGroup
		var articleGroup = self.articleGroup

		let groupSpacing = timelineDividerPosition == nil ? Self.spaceBetweenButtonGroupsWithoutTimelineDivider : Self.spaceBeforeTimelineDivider + Self.spaceAfterTimelineDivider
		let spaceBeforeSearchField = usesGlassButtons ? Self.spaceBeforeGlassSearchField : Self.spaceBeforeSearchField
		let searchFieldMaxX = bounds.maxX - Self.trailingMargin

		// Where the first group after the title may start, and the first group past the timeline divider.
		let minimumTimelineGroupX = titleX + Self.titleMinimumWidth + Self.spaceBetweenGroups
		var minimumGroupsX = minimumTimelineGroupX
		// Nil when no buttons are over the timeline.
		var timelineGroupX: CGFloat?
		timelineGroupGlassView.isHidden = true
		if let timelineDividerPosition {
			minimumGroupsX = max(minimumGroupsX, timelineDividerPosition + Self.spaceAfterTimelineDivider)
			let maxX = timelineDividerPosition - Self.spaceBeforeTimelineDivider
			let (group, movedGroup) = split(timelineGroup, fittingWidth: maxX - minimumTimelineGroupX, isOnGlass: usesGlassButtons)
			movedTimelineGroup = movedGroup
			if !group.isEmpty {
				let groupX = maxX - groupWidth(group)
				place(group, x: groupX, midY: midY, glassView: timelineGroupGlassView)
				timelineGroupX = groupX
			}
		}

		func overflowGroup() -> [NSView] {
			overflowedViews.isEmpty ? [] : [overflowButton]
		}

		func allGroupsWidth() -> CGFloat {
			totalWidth([movedTimelineGroup, movedSidebarGroup, articleGroup, overflowGroup()], spacing: groupSpacing)
		}

		while minimumGroupsX + allGroupsWidth() + spaceBeforeSearchField + Self.searchFieldMinimumWidth > searchFieldMaxX {
			if !articleGroup.isEmpty {
				overflowedViews.append(articleGroup.removeLast())
			} else if !movedSidebarGroup.isEmpty {
				overflowedViews.append(movedSidebarGroup.removeLast())
			} else if !movedTimelineGroup.isEmpty {
				overflowedViews.append(movedTimelineGroup.removeLast())
			} else {
				break
			}
		}
		// In toolbar order, for the menu.
		overflowedButtons = buttonsByItem.map { $0.1 }.filter { button in
			overflowedViews.contains { $0 === button }
		}

		let availableSearchFieldWidth = searchFieldMaxX - spaceBeforeSearchField - allGroupsWidth() - minimumGroupsX
		let searchFieldWidth = min(Self.searchFieldMaximumWidth, max(Self.searchFieldMinimumWidth, availableSearchFieldWidth))
		layoutSearchField(maxX: searchFieldMaxX, width: searchFieldWidth, midY: midY)
		let searchFieldMinX = searchFieldMaxX - searchFieldWidth
		let groupsMaxX = searchFieldMinX - spaceBeforeSearchField

		// Without a timeline divider, as in column layout, every group goes just before the search field.
		// Otherwise the moved groups stay just past the divider.
		let movedTimelineGroupX = timelineDividerPosition == nil ? groupsMaxX - allGroupsWidth() : minimumGroupsX
		let movedSidebarGroupX = movedTimelineGroup.isEmpty ? movedTimelineGroupX : movedTimelineGroupX + groupWidth(movedTimelineGroup) + groupSpacing
		let overflowGroupX = groupsMaxX - groupWidth(overflowGroup())
		let articleGroupX = groupsMaxX - totalWidth([articleGroup, overflowGroup()], spacing: groupSpacing)

		// Skipped when empty, since `place` would hide the glass view the group uses over the timeline or sidebar.
		if !movedTimelineGroup.isEmpty {
			place(movedTimelineGroup, x: movedTimelineGroupX, midY: midY, glassView: timelineGroupGlassView)
		}
		if !movedSidebarGroup.isEmpty {
			place(movedSidebarGroup, x: movedSidebarGroupX, midY: midY, glassView: sidebarGroupGlassView)
		}
		place(articleGroup, x: articleGroupX, midY: midY, glassView: articleGroupGlassView)
		place(overflowGroup(), x: overflowGroupX, midY: midY, glassView: overflowGroupGlassView)

		// The title ends before whatever comes next.
		var nextX = searchFieldMinX
		if let timelineGroupX {
			nextX = timelineGroupX
		} else if !movedTimelineGroup.isEmpty {
			nextX = movedTimelineGroupX
		} else if !movedSidebarGroup.isEmpty {
			nextX = movedSidebarGroupX
		} else if !articleGroup.isEmpty {
			nextX = articleGroupX
		} else if !overflowGroup().isEmpty {
			nextX = overflowGroupX
		}
		layoutTitle(x: titleX, maxX: nextX - Self.spaceBetweenGroups, midY: midY)
	}

	/// The width of the groups that have buttons, with `spacing` between them.
	func totalWidth(_ groups: [[NSView]], spacing: CGFloat) -> CGFloat {
		let widths = groups.filter { !$0.isEmpty }.map { groupWidth($0) }
		return widths.reduce(0, +) + (spacing * CGFloat(max(0, widths.count - 1)))
	}

	/// Just past `maxX` by `spacing`, or `leadingEdge` when nothing comes before.
	func position(after maxX: CGFloat?, spacing: CGFloat, leadingEdge: CGFloat) -> CGFloat {
		guard let maxX else {
			return leadingEdge
		}
		return maxX + spacing
	}

	/// Centers the title on `midY`, with the subtitle, when there is one, below it.
	/// A title too long for one line hides the subtitle and wraps to two lines, truncating the second.
	func layoutTitle(x: CGFloat, maxX: CGFloat, midY: CGFloat) {
		let titleWidth = max(0, maxX - x)
		let oneLineSize = titleSize(boundedByWidth: .greatestFiniteMagnitude)
		let titleFitsOnOneLine = oneLineSize.width <= titleWidth
		subtitleLabel.isHidden = subtitleLabel.stringValue.isEmpty || !titleFitsOnOneLine
		guard !subtitleLabel.isHidden else {
			var titleHeight = oneLineSize.height
			if !titleFitsOnOneLine {
				let maximumHeight = oneLineSize.height * CGFloat(Self.maximumTitleLineCount)
				titleHeight = min(titleSize(boundedByWidth: titleWidth).height, maximumHeight).rounded(.up)
			}
			titleLabel.frame = NSRect(x: x, y: midY - (titleHeight / 2), width: titleWidth, height: titleHeight)
			return
		}
		let titleHeight = oneLineSize.height
		let subtitleHeight = subtitleLabel.intrinsicContentSize.height
		let bottomY = midY - ((titleHeight + subtitleHeight) / 2)
		subtitleLabel.frame = NSRect(x: x, y: bottomY, width: titleWidth, height: subtitleHeight)
		titleLabel.frame = NSRect(x: x, y: bottomY + subtitleHeight, width: titleWidth, height: titleHeight)
	}

	/// The size the title needs, wrapping at `width`.
	func titleSize(boundedByWidth width: CGFloat) -> NSSize {
		guard let cell = titleLabel.cell else {
			return titleLabel.intrinsicContentSize
		}
		return cell.cellSize(forBounds: NSRect(x: 0, y: 0, width: width, height: .greatestFiniteMagnitude))
	}

	/// Places `views` left to right starting at `x`, with their icons centered on `midY`, and returns the last one’s maxX, or `x` when there are none.
	/// With glass buttons, `glassView` is framed behind the views, and the views are inset within it.
	/// In Icon and Text, labels go below the icons, and each button’s icon has its own glass instead.
	@discardableResult func place(_ views: [NSView], x: CGFloat, midY: CGFloat, glassView: NSView? = nil) -> CGFloat {
		let showsLabelsUnderIcons = AppDefaults.toolbarDisplayMode == .iconAndText
		let wantsGlass = glassView != nil && usesGlassButtons && !views.isEmpty
		let isOnGroupGlass = wantsGlass && !showsLabelsUnderIcons
		glassView?.isHidden = !isOnGroupGlass
		guard !views.isEmpty else {
			return x
		}
		let labeledButtonHeight = showsLabelsUnderIcons ? MainWindowToolbarButton.iconAndTextHeight : Self.buttonSize
		var x = x
		if let glassView, isOnGroupGlass {
			glassView.frame = NSRect(x: x, y: (midY - (Self.glassGroupHeight / 2)).rounded(), width: groupWidth(views, isOnGlass: true), height: Self.glassGroupHeight)
			x += Self.glassGroupHorizontalPadding
		}
		for (index, view) in views.enumerated() {
			if index > 0 {
				x += Self.buttonSpacing
			}
			let viewWidth = width(of: view)
			// The icon at the top, the label below it.
			let iconTopY = midY + (Self.buttonSize / 2)
			if let button = view as? MainWindowToolbarButton, button.showsLabel {
				view.frame = NSRect(x: x, y: (iconTopY - labeledButtonHeight).rounded(), width: viewWidth, height: labeledButtonHeight)
			} else {
				view.frame = NSRect(x: x, y: (iconTopY - Self.buttonSize).rounded(), width: viewWidth, height: Self.buttonSize)
			}
			if wantsGlass && showsLabelsUnderIcons, let buttonGlassView = buttonGlassViews[ObjectIdentifier(view)] {
				let glassWidth = buttonGlassWidth(view)
				buttonGlassView.frame = NSRect(x: (view.frame.midX - (glassWidth / 2)).rounded(), y: (midY - (Self.glassGroupHeight / 2)).rounded(), width: glassWidth, height: Self.glassGroupHeight)
				buttonGlassView.isHidden = false
			}
			x += viewWidth
		}
		return isOnGroupGlass ? x + Self.glassGroupHorizontalPadding : x
	}

	/// The width of a group of buttons, including its glass capsule’s padding when it’s on one. Zero for no buttons.
	func groupWidth(_ views: [NSView], isOnGlass: Bool? = nil) -> CGFloat {
		guard !views.isEmpty else {
			return 0
		}
		let spacing = Self.buttonSpacing * CGFloat(views.count - 1)
		let viewsWidth = views.reduce(spacing) { $0 + width(of: $1) }
		let isOnGroupGlass = (isOnGlass ?? usesGlassButtons) && AppDefaults.toolbarDisplayMode != .iconAndText
		return isOnGroupGlass ? viewsWidth + (Self.glassGroupHorizontalPadding * 2) : viewsWidth
	}

	/// A circle around an icon, or a capsule around a menu button’s icon and chevron.
	func buttonGlassWidth(_ view: NSView) -> CGFloat {
		max(Self.glassGroupHeight, imageWidth(of: view) + (Self.buttonGlassHorizontalPadding * 2))
	}

	/// A menu button’s icon and chevron, or an icon.
	func imageWidth(of view: NSView) -> CGFloat {
		view is MainWindowToolbarMenuButton && view !== overflowButton ? Self.menuButtonWidth : Self.buttonSize
	}

	func width(of view: NSView) -> CGFloat {
		let imageWidth = imageWidth(of: view)
		guard view !== overflowButton, let button = view as? MainWindowToolbarButton, button.showsLabel else {
			return imageWidth
		}
		let labelWidth = button.labelWidth + (Self.labelHorizontalPadding * 2)
		return button.displayMode == .iconAndText ? max(buttonGlassWidth(button), labelWidth) : labelWidth
	}

	/// The trailing edge of the traffic lights as `positionTrafficLights` places them, whether or not it has yet.
	static func trafficLightsMaxX(in window: NSWindow) -> CGFloat {
		guard let closeButton = window.standardWindowButton(.closeButton), let zoomButton = window.standardWindowButton(.zoomButton) else {
			return 0
		}
		return closeButtonCenterXFromLeadingEdge + zoomButton.frame.maxX - closeButton.frame.midX
	}

	/// Where buttons may start: past the traffic lights, or at the leading margin in full screen.
	func leadingEdgeAfterTrafficLights() -> CGFloat {
		guard let window, !window.styleMask.contains(.fullScreen), let zoomButton = window.standardWindowButton(.zoomButton) else {
			return Self.leadingMargin
		}
		let zoomButtonFrameInWindow = zoomButton.convert(zoomButton.bounds, to: nil)
		return convert(zoomButtonFrameInWindow, from: nil).maxX + Self.spaceAfterTrafficLights
	}

	/// Centers the traffic lights on the row, in a title bar container as tall as this view. Clicks outside them still reach this view.
	/// AppKit lays out the title bar again on title changes and resizes, so this runs in the next layout pass whenever the container or a traffic light moves.
	func positionTrafficLights() {
		guard let window, !window.styleMask.contains(.fullScreen), let closeButton = window.standardWindowButton(.closeButton), let titlebarView = closeButton.superview, let titlebarContainer = titlebarView.superview, let themeFrame = titlebarContainer.superview else {
			return
		}

		let themeBounds = themeFrame.bounds
		let containerY = themeFrame.isFlipped ? themeBounds.minY : themeBounds.maxY - Self.height
		let containerFrame = NSRect(x: themeBounds.minX, y: containerY, width: themeBounds.width, height: Self.height)
		if titlebarContainer.frame != containerFrame {
			titlebarContainer.frame = containerFrame
		}

		// Every traffic light moves right by the same amount, which keeps AppKit’s spacing between them.
		let rowCenterY = themeFrame.isFlipped ? themeBounds.minY + Self.iconCenterYFromTop : themeBounds.maxY - Self.iconCenterYFromTop
		let closeButtonCenterX = titlebarView.convert(NSPoint(x: themeBounds.minX + Self.closeButtonCenterXFromLeadingEdge, y: 0), from: themeFrame).x
		let offsetX = closeButtonCenterX - closeButton.frame.midX
		for buttonType in Self.trafficLightButtonTypes {
			guard let button = window.standardWindowButton(buttonType), let buttonSuperview = button.superview else {
				continue
			}
			let rowCenter = buttonSuperview.convert(NSPoint(x: 0, y: rowCenterY), from: themeFrame)
			let origin = NSPoint(x: button.frame.minX + offsetX, y: rowCenter.y - (button.frame.height / 2))
			if button.frame.origin != origin {
				button.setFrameOrigin(origin)
			}
		}
	}

	/// The traffic lights use a full-height sidebar’s appearance, except in full screen, when they aren’t over it.
	func updateTrafficLightsAppearance() {
		guard let window else {
			return
		}
		let appearance = window.styleMask.contains(.fullScreen) ? nil : fullHeightSidebarAppearance
		for buttonType in Self.trafficLightButtonTypes {
			window.standardWindowButton(buttonType)?.setAppearanceIfNotEqual(appearance)
		}
	}

	/// The title bar container and the traffic lights, whose frames AppKit resets.
	func titlebarViews(_ window: NSWindow) -> [NSView] {
		let trafficLights = Self.trafficLightButtonTypes.compactMap { window.standardWindowButton($0) }
		guard let titlebarContainer = trafficLights.first?.superview?.superview else {
			return trafficLights
		}
		return [titlebarContainer] + trafficLights
	}

	func observeWindow() {
		let windowNotificationNames: [NSNotification.Name] = [NSWindow.didBecomeMainNotification, NSWindow.didResignMainNotification, NSWindow.didUpdateNotification, NSWindow.didEnterFullScreenNotification, NSWindow.didExitFullScreenNotification]
		for name in windowNotificationNames {
			NotificationCenter.default.removeObserver(self, name: name, object: nil)
		}
		NotificationCenter.default.removeObserver(self, name: NSView.frameDidChangeNotification, object: nil)
		titleObservation = nil
		subtitleObservation = nil

		guard let window else {
			return
		}

		NotificationCenter.default.addObserver(self, selector: #selector(handleWindowDidBecomeMain(_:)), name: NSWindow.didBecomeMainNotification, object: window)
		NotificationCenter.default.addObserver(self, selector: #selector(handleWindowDidResignMain(_:)), name: NSWindow.didResignMainNotification, object: window)
		NotificationCenter.default.addObserver(self, selector: #selector(handleWindowDidUpdate(_:)), name: NSWindow.didUpdateNotification, object: window)
		NotificationCenter.default.addObserver(self, selector: #selector(handleWindowDidEnterFullScreen(_:)), name: NSWindow.didEnterFullScreenNotification, object: window)
		NotificationCenter.default.addObserver(self, selector: #selector(handleWindowDidExitFullScreen(_:)), name: NSWindow.didExitFullScreenNotification, object: window)
		for titlebarView in titlebarViews(window) {
			NotificationCenter.default.addObserver(self, selector: #selector(handleTitlebarFrameDidChange(_:)), name: NSView.frameDidChangeNotification, object: titlebarView)
		}

		titleObservation = window.observe(\.title) { [weak self] _, _ in
			Task { @MainActor in
				self?.updateTitle()
			}
		}
		subtitleObservation = window.observe(\.subtitle) { [weak self] _, _ in
			Task { @MainActor in
				self?.updateTitle()
			}
		}

		updateTitle()
		updateTitleColor()
		needsLayout = true
	}

	func updateTitle() {
		titleLabel.stringValue = window?.title ?? ""
		subtitleLabel.stringValue = window?.subtitle ?? ""
		needsLayout = true
	}

	/// The system label colors, dimmed when the window isn’t main.
	func updateTitleColor() {
		guard window?.isMainWindow ?? false else {
			titleLabel.textColor = .tertiaryLabelColor
			subtitleLabel.textColor = .tertiaryLabelColor
			return
		}
		titleLabel.textColor = .labelColor
		subtitleLabel.textColor = .secondaryLabelColor
	}

	func performDoubleClickAction(_ window: NSWindow) {
		switch UserDefaults.standard.string(forKey: Self.doubleClickActionKey) {
		case Self.doubleClickActionMinimize:
			window.performMiniaturize(nil)
		case Self.doubleClickActionNone:
			break
		default:
			window.performZoom(nil)
		}
	}
}
