//
//  CustomizeToolbarWindowController.swift
//  NetNewsWire
//
//  Created by Brent Simmons on 12/17/26.
//

import AppKit
import RSCore

/// Which buttons the main window toolbar shows, their colors, and how the toolbar looks. Changes apply as they’re made.
final class CustomizeToolbarWindowController: NSWindowController {

	private var itemCheckboxes = [MainWindowToolbarItem: NSButton]()
	private var lightColorPopups = [MainWindowToolbarItem: NSPopUpButton]()
	private var darkColorPopups = [MainWindowToolbarItem: NSPopUpButton]()
	private let allGrayButton = NSButton(title: NSLocalizedString("All Gray", comment: "All Gray"), target: nil, action: nil)
	private let defaultColorsButton = NSButton(title: NSLocalizedString("Default Colors", comment: "Default Colors"), target: nil, action: nil)
	private let stylePopup = NSPopUpButton()
	private let backgroundPopup = NSPopUpButton()
	private let displayModePopup = NSPopUpButton()
	private let fullHeightSidebarCheckbox = NSButton(checkboxWithTitle: NSLocalizedString("Full-height sidebar", comment: "Full-height sidebar"), target: nil, action: nil)
	private let restoreDefaultsButton = NSButton(title: NSLocalizedString("Restore Defaults", comment: "Restore Defaults"), target: nil, action: nil)
	private var appearanceObservation: NSKeyValueObservation?

	private static let contentInset: CGFloat = 20
	private static let sectionSpacing: CGFloat = 16
	private static let rowSpacing: CGFloat = 8
	private static let columnSpacing: CGFloat = 12
	private static let swatchSize = NSSize(width: 12, height: 12)
	// Keeps a swatch that’s close to the menu’s background, such as Gray in the Dark column, visible.
	private static let swatchBorderColor = NSColor(white: 0, alpha: 0.2)
	private static let swatchBorderWidth: CGFloat = 1
	private static let symbolCanvasSize = NSSize(width: 22, height: 16)
	private static let symbolConfiguration = NSImage.SymbolConfiguration(pointSize: 13, weight: .regular)
	private static let checkboxFont = NSFont.systemFont(ofSize: NSFont.systemFontSize)

	init() {
		let window = NSWindow(contentRect: .zero, styleMask: [.titled, .closable], backing: .buffered, defer: true)
		window.title = NSLocalizedString("Customize Toolbar", comment: "Customize Toolbar")
		window.isReleasedWhenClosed = false
		window.autorecalculatesKeyViewLoop = true
		super.init(window: window)

		self.buildContent()
		self.updateItemCheckboxes()
		self.updateColorControls()
		self.updateItemSymbols()
		self.updateStylePopup()
		self.updateBackgroundPopup()
		self.updateDisplayModePopup()
		self.updateFullHeightSidebarCheckbox()
		window.center()

		NotificationCenter.default.addObserver(self, selector: #selector(handleToolbarVisibleItemsDidChange(_:)), name: .toolbarVisibleItemsDidChange, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(handleToolbarButtonColorsDidChange(_:)), name: .toolbarButtonColorsDidChange, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(handleToolbarButtonStyleDidChange(_:)), name: .toolbarButtonStyleDidChange, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(handleToolbarBackgroundDidChange(_:)), name: .toolbarBackgroundDidChange, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(handleToolbarDisplayModeDidChange(_:)), name: .toolbarDisplayModeDidChange, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(handleFullHeightSidebarDidChange(_:)), name: .fullHeightSidebarDidChange, object: nil)

		// The symbols take the Light or Dark choice, so they change with the window’s appearance.
		self.appearanceObservation = window.observe(\.effectiveAppearance) { [weak self] _, _ in
			Task { @MainActor in
				self?.updateItemSymbols()
			}
		}
	}

	required init?(coder: NSCoder) {
		return nil
	}

	// MARK: - Notifications

	@objc func handleToolbarVisibleItemsDidChange(_ notification: Notification) {
		updateItemCheckboxes()
	}

	@objc func handleToolbarButtonColorsDidChange(_ notification: Notification) {
		updateColorControls()
		updateItemSymbols()
	}

	@objc func handleToolbarButtonStyleDidChange(_ notification: Notification) {
		updateStylePopup()
	}

	@objc func handleToolbarBackgroundDidChange(_ notification: Notification) {
		updateBackgroundPopup()
	}

	@objc func handleToolbarDisplayModeDidChange(_ notification: Notification) {
		updateDisplayModePopup()
	}

	@objc func handleFullHeightSidebarDidChange(_ notification: Notification) {
		updateFullHeightSidebarCheckbox()
	}

	// MARK: - Actions

	@objc func itemCheckboxDidChange(_ sender: NSButton) {
		guard let item = Self.item(forTag: sender.tag) else {
			return
		}
		var visibleItems = AppDefaults.toolbarVisibleItems
		if sender.state == .on {
			visibleItems.insert(item)
		} else {
			visibleItems.remove(item)
		}
		AppDefaults.toolbarVisibleItems = visibleItems
	}

	@objc func lightColorPopUpDidChange(_ sender: NSPopUpButton) {
		guard let item = Self.item(forTag: sender.tag), let color = Self.color(forTag: sender.selectedTag()) else {
			return
		}
		var colors = AppDefaults.toolbarButtonColors
		let dark = colors[item]?.dark ?? item.defaultColor
		colors[item] = ToolbarButtonColorPair(light: color, dark: dark)
		AppDefaults.toolbarButtonColors = colors
	}

	@objc func darkColorPopUpDidChange(_ sender: NSPopUpButton) {
		guard let item = Self.item(forTag: sender.tag), let color = Self.color(forTag: sender.selectedTag()) else {
			return
		}
		var colors = AppDefaults.toolbarButtonColors
		let light = colors[item]?.light ?? item.defaultColor
		colors[item] = ToolbarButtonColorPair(light: light, dark: color)
		AppDefaults.toolbarButtonColors = colors
	}

	@objc func makeAllColorsGray(_ sender: Any?) {
		AppDefaults.toolbarButtonColors = MainWindowToolbarItem.allGrayButtonColors
	}

	@objc func restoreDefaultColors(_ sender: Any?) {
		AppDefaults.toolbarButtonColors = MainWindowToolbarItem.defaultButtonColors
	}

	@objc func stylePopUpDidChange(_ sender: NSPopUpButton) {
		guard let style = ToolbarButtonStyle(rawValue: sender.selectedTag()) else {
			return
		}
		AppDefaults.toolbarButtonStyle = style
	}

	@objc func backgroundPopUpDidChange(_ sender: NSPopUpButton) {
		guard let background = ToolbarBackground(rawValue: sender.selectedTag()) else {
			return
		}
		AppDefaults.toolbarBackground = background
	}

	@objc func displayModePopUpDidChange(_ sender: NSPopUpButton) {
		guard let displayMode = ToolbarDisplayMode(rawValue: sender.selectedTag()) else {
			return
		}
		AppDefaults.toolbarDisplayMode = displayMode
	}

	@objc func fullHeightSidebarDidChange(_ sender: NSButton) {
		AppDefaults.fullHeightSidebar = sender.state == .on
	}

	@objc func restoreDefaults(_ sender: Any?) {
		AppDefaults.restoreToolbarDefaults()
	}
}

// MARK: - Private

private extension CustomizeToolbarWindowController {

	static func item(forTag tag: Int) -> MainWindowToolbarItem? {
		let items = MainWindowToolbarItem.allCases
		guard items.indices.contains(tag) else {
			return nil
		}
		return items[tag]
	}

	static func color(forTag tag: Int) -> ToolbarButtonColor? {
		let colors = ToolbarButtonColor.allCases
		guard colors.indices.contains(tag) else {
			return nil
		}
		return colors[tag]
	}

	static func tag(for item: MainWindowToolbarItem) -> Int {
		MainWindowToolbarItem.allCases.firstIndex(of: item) ?? 0
	}

	static func tag(for color: ToolbarButtonColor) -> Int {
		ToolbarButtonColor.allCases.firstIndex(of: color) ?? 0
	}

	// MARK: - Building

	func buildContent() {
		guard let window else {
			return
		}

		let stackView = NSStackView(views: [makeSettingsGrid(), makeSeparator(), makeItemsGrid(), makeColorButtonsRow(), makeSeparator(), restoreDefaultsButton])
		stackView.orientation = .vertical
		stackView.alignment = .leading
		stackView.spacing = Self.sectionSpacing
		stackView.translatesAutoresizingMaskIntoConstraints = false

		let contentView = NSView()
		contentView.addSubview(stackView)
		NSLayoutConstraint.activate([
			stackView.topAnchor.constraint(equalTo: contentView.topAnchor, constant: Self.contentInset),
			stackView.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -Self.contentInset),
			stackView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: Self.contentInset),
			stackView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -Self.contentInset)
		])
		for view in stackView.arrangedSubviews where view is NSBox {
			view.widthAnchor.constraint(equalTo: stackView.widthAnchor).isActive = true
		}
		// The settings pop-ups line up with the Light column.
		if let firstItem = MainWindowToolbarItem.allCases.first, let firstLightPopup = lightColorPopups[firstItem] {
			stylePopup.leadingAnchor.constraint(equalTo: firstLightPopup.leadingAnchor).isActive = true
		}

		restoreDefaultsButton.target = self
		restoreDefaultsButton.action = #selector(restoreDefaults(_:))

		window.contentView = contentView
		contentView.layoutSubtreeIfNeeded()
		window.setContentSize(contentView.fittingSize)
	}

	func makeSettingsGrid() -> NSGridView {
		var styleItems = [(NSLocalizedString("Glass", comment: "Glass"), ToolbarButtonStyle.glass.rawValue), (NSLocalizedString("Plain", comment: "Plain"), ToolbarButtonStyle.plain.rawValue)]
		if #unavailable(macOS 26) {
			// Glass needs macOS 26, so the toolbar draws plain.
			styleItems.removeFirst()
		}
		configurePopup(stylePopup, items: styleItems, action: #selector(stylePopUpDidChange(_:)))
		configurePopup(backgroundPopup, items: [
			(NSLocalizedString("Translucent", comment: "Translucent"), ToolbarBackground.translucent.rawValue),
			(NSLocalizedString("Solid Gray", comment: "Solid Gray"), ToolbarBackground.solidGray.rawValue),
			(NSLocalizedString("Gradient", comment: "Gradient"), ToolbarBackground.gradient.rawValue)
		], action: #selector(backgroundPopUpDidChange(_:)))
		configurePopup(displayModePopup, items: [
			(NSLocalizedString("Icon and Text", comment: "Icon and Text"), ToolbarDisplayMode.iconAndText.rawValue),
			(NSLocalizedString("Icon Only", comment: "Icon Only"), ToolbarDisplayMode.iconOnly.rawValue),
			(NSLocalizedString("Text Only", comment: "Text Only"), ToolbarDisplayMode.textOnly.rawValue)
		], action: #selector(displayModePopUpDidChange(_:)))

		fullHeightSidebarCheckbox.target = self
		fullHeightSidebarCheckbox.action = #selector(fullHeightSidebarDidChange(_:))

		let gridView = NSGridView(views: [
			[NSTextField(labelWithString: NSLocalizedString("Style:", comment: "Style:")), stylePopup],
			[NSTextField(labelWithString: NSLocalizedString("Background:", comment: "Background:")), backgroundPopup],
			[NSTextField(labelWithString: NSLocalizedString("Show:", comment: "Show:")), displayModePopup],
			[NSGridCell.emptyContentView, fullHeightSidebarCheckbox]
		])
		gridView.rowSpacing = Self.rowSpacing
		gridView.columnSpacing = Self.columnSpacing
		gridView.rowAlignment = .firstBaseline
		gridView.column(at: 0).xPlacement = .trailing
		return gridView
	}

	/// A checkbox per button, then its Light and Dark color pop-ups.
	func makeItemsGrid() -> NSGridView {
		let lightHeader = NSTextField(labelWithString: NSLocalizedString("Light", comment: "Light"))
		let darkHeader = NSTextField(labelWithString: NSLocalizedString("Dark", comment: "Dark"))
		var rows: [[NSView]] = [[NSGridCell.emptyContentView, lightHeader, darkHeader]]

		for item in MainWindowToolbarItem.allCases {
			let tag = Self.tag(for: item)

			let checkbox = NSButton(checkboxWithTitle: item.title, target: self, action: #selector(itemCheckboxDidChange(_:)))
			checkbox.tag = tag
			checkbox.setAccessibilityLabel(item.title)
			itemCheckboxes[item] = checkbox

			let lightPopup = makeColorPopup(appearanceName: .aqua, tag: tag, action: #selector(lightColorPopUpDidChange(_:)))
			let lightFormat = NSLocalizedString("%@, Light", comment: "Accessibility label for a toolbar button’s light mode color pop-up, such as “Refresh, Light”")
			lightPopup.setAccessibilityLabel(String(format: lightFormat, item.title))
			lightColorPopups[item] = lightPopup

			let darkPopup = makeColorPopup(appearanceName: .darkAqua, tag: tag, action: #selector(darkColorPopUpDidChange(_:)))
			let darkFormat = NSLocalizedString("%@, Dark", comment: "Accessibility label for a toolbar button’s dark mode color pop-up, such as “Refresh, Dark”")
			darkPopup.setAccessibilityLabel(String(format: darkFormat, item.title))
			darkColorPopups[item] = darkPopup

			rows.append([checkbox, lightPopup, darkPopup])
		}

		let gridView = NSGridView(views: rows)
		gridView.rowSpacing = Self.rowSpacing
		gridView.columnSpacing = Self.columnSpacing
		gridView.rowAlignment = .firstBaseline
		return gridView
	}

	func makeColorButtonsRow() -> NSStackView {
		allGrayButton.target = self
		allGrayButton.action = #selector(makeAllColorsGray(_:))
		defaultColorsButton.target = self
		defaultColorsButton.action = #selector(restoreDefaultColors(_:))

		let stackView = NSStackView(views: [allGrayButton, defaultColorsButton])
		stackView.orientation = .horizontal
		stackView.spacing = Self.columnSpacing
		return stackView
	}

	func makeSeparator() -> NSBox {
		let separator = NSBox()
		separator.boxType = .separator
		return separator
	}

	func configurePopup(_ popup: NSPopUpButton, items: [(String, Int)], action: Selector) {
		for (title, tag) in items {
			popup.addItem(withTitle: title)
			popup.lastItem?.tag = tag
		}
		popup.target = self
		popup.action = action
	}

	/// Each color with a swatch drawn as it looks in the column’s appearance.
	func makeColorPopup(appearanceName: NSAppearance.Name, tag: Int, action: Selector) -> NSPopUpButton {
		let popup = NSPopUpButton()
		for color in ToolbarButtonColor.allCases {
			let menuItem = NSMenuItem(title: color.title, action: nil, keyEquivalent: "")
			menuItem.tag = Self.tag(for: color)
			menuItem.image = Self.makeSwatch(color, appearanceName: appearanceName)
			#if compiler(>=6.4)
			// preferredImageVisibility is new in macOS 27, which hides menu item images by default.
			if #available(macOS 27, *) {
				menuItem.preferredImageVisibility = .visible
			}
			#endif
			popup.menu?.addItem(menuItem)
		}
		popup.tag = tag
		popup.target = self
		popup.action = action
		return popup
	}

	static func makeSwatch(_ buttonColor: ToolbarButtonColor, appearanceName: NSAppearance.Name) -> NSImage {
		let dynamicColor = buttonColor.color
		var resolvedColor = dynamicColor
		NSAppearance(named: appearanceName)?.performAsCurrentDrawingAppearance {
			resolvedColor = dynamicColor.usingColorSpace(.sRGB) ?? dynamicColor
		}
		let swatchColor = resolvedColor
		return NSImage(size: swatchSize, flipped: false) { rect in
			let path = NSBezierPath(ovalIn: rect.insetBy(dx: swatchBorderWidth / 2, dy: swatchBorderWidth / 2))
			swatchColor.setFill()
			path.fill()
			swatchBorderColor.setStroke()
			path.lineWidth = swatchBorderWidth
			path.stroke()
			return true
		}
	}

	/// The item’s symbol in its color for the window’s appearance, centered in a fixed width so the names line up.
	static func makeItemSymbol(_ item: MainWindowToolbarItem, color: ToolbarButtonColor) -> NSImage {
		let paletteConfiguration = NSImage.SymbolConfiguration(paletteColors: [color.color])
		let symbol = item.image.withSymbolConfiguration(symbolConfiguration.applying(paletteConfiguration)) ?? item.image
		let alignmentRect = symbol.alignmentRect
		let symbolRect = NSRect(x: ((symbolCanvasSize.width - alignmentRect.width) / 2) - alignmentRect.minX, y: ((symbolCanvasSize.height - alignmentRect.height) / 2) - alignmentRect.minY, width: symbol.size.width, height: symbol.size.height)
		return NSImage(size: symbolCanvasSize, flipped: false) { _ in
			symbol.draw(in: symbolRect)
			return true
		}
	}

	static func makeCheckboxTitle(_ item: MainWindowToolbarItem, color: ToolbarButtonColor) -> NSAttributedString {
		let attachment = NSTextAttachment()
		attachment.image = makeItemSymbol(item, color: color)
		// Centered on the text’s capitals.
		attachment.bounds = NSRect(x: 0, y: (checkboxFont.capHeight - symbolCanvasSize.height) / 2, width: symbolCanvasSize.width, height: symbolCanvasSize.height)
		let title = NSMutableAttributedString(attachment: attachment)
		title.append(NSAttributedString(string: " " + item.title))
		title.addAttributes([.font: checkboxFont, .foregroundColor: NSColor.controlTextColor], range: NSRange(location: 0, length: title.length))
		return title
	}

	// MARK: - Updating

	func updateItemSymbols() {
		let isDarkMode = window?.effectiveAppearance.isDarkMode ?? false
		let colors = AppDefaults.toolbarButtonColors
		for (item, checkbox) in itemCheckboxes {
			let colorPair = colors[item] ?? ToolbarButtonColorPair(light: item.defaultColor, dark: item.defaultColor)
			checkbox.attributedTitle = Self.makeCheckboxTitle(item, color: isDarkMode ? colorPair.dark : colorPair.light)
		}
	}

	func updateItemCheckboxes() {
		let visibleItems = AppDefaults.toolbarVisibleItems
		for (item, checkbox) in itemCheckboxes {
			checkbox.state = visibleItems.contains(item) ? .on : .off
		}
	}

	/// All Gray and Default Colors are disabled when they would change nothing.
	func updateColorControls() {
		let colors = AppDefaults.toolbarButtonColors
		for item in MainWindowToolbarItem.allCases {
			let colorPair = colors[item] ?? ToolbarButtonColorPair(light: item.defaultColor, dark: item.defaultColor)
			lightColorPopups[item]?.selectItem(withTag: Self.tag(for: colorPair.light))
			darkColorPopups[item]?.selectItem(withTag: Self.tag(for: colorPair.dark))
		}
		allGrayButton.isEnabled = colors != MainWindowToolbarItem.allGrayButtonColors
		defaultColorsButton.isEnabled = colors != MainWindowToolbarItem.defaultButtonColors
	}

	func updateStylePopup() {
		if #available(macOS 26, *) {
			stylePopup.selectItem(withTag: AppDefaults.toolbarButtonStyle.rawValue)
		} else {
			stylePopup.selectItem(withTag: ToolbarButtonStyle.plain.rawValue)
			stylePopup.isEnabled = false
		}
	}

	func updateBackgroundPopup() {
		backgroundPopup.selectItem(withTag: AppDefaults.toolbarBackground.rawValue)
	}

	func updateDisplayModePopup() {
		displayModePopup.selectItem(withTag: AppDefaults.toolbarDisplayMode.rawValue)
	}

	func updateFullHeightSidebarCheckbox() {
		fullHeightSidebarCheckbox.state = AppDefaults.fullHeightSidebar ? .on : .off
	}
}
