//
//  MainWindowToolbarButton.swift
//  NetNewsWire
//
//  Created by Brent Simmons on 12/8/26.
//

import AppKit

@MainActor protocol MainWindowToolbarButtonDelegate: AnyObject {
	func toolbarButtonMouseInsideDidChange(_ button: MainWindowToolbarButton)
}

/// A button in the main window’s toolbar. Validated like a menu item.
/// Its image is drawn centered on the symbol’s alignment rect rather than on the image’s bounds,
/// so every symbol in the toolbar sits on the same baseline, as symbols do in a line of text.
class MainWindowToolbarButton: NSButton, NSValidatedUserInterfaceItem {

	static let symbolConfiguration = NSImage.SymbolConfiguration(pointSize: 17, weight: .regular)
	static let imageCanvasSize = NSSize(width: 28, height: 28)
	// Text Only’s labels, and Icon and Text’s smaller labels under the icons.
	static let labelFont = NSFont.systemFont(ofSize: NSFont.systemFontSize)
	static let smallLabelFont = NSFont.systemFont(ofSize: NSFont.smallSystemFontSize)
	/// The room a label under the icon takes, in Icon and Text, and the space between it and the icon, as in a standard toolbar.
	static let smallLabelHeight: CGFloat = 14
	static let smallLabelSpacing: CGFloat = 6
	/// A button’s height in Icon and Text.
	static let iconAndTextHeight = imageCanvasSize.height + smallLabelSpacing + smallLabelHeight
	/// Space between the button’s bottom and the top of a menu it shows.
	private static let menuOffset: CGFloat = 4

	/// The light and dark color choices. Always applied, even when unchanged, since the tint starts out unset.
	var colorPair = ToolbarButtonColorPair(light: .blackOrWhite, dark: .blackOrWhite) {
		didSet {
			updateTintColor()
		}
	}

	/// Told when the pointer enters or leaves the button.
	weak var delegate: MainWindowToolbarButtonDelegate?

	/// Whether the pointer is over the button.
	private(set) var isMouseInside = false {
		didSet {
			if isMouseInside != oldValue {
				delegate?.toolbarButtonMouseInsideDidChange(self)
			}
		}
	}

	/// For a button that turns something on and off, such as Star: whether it’s on. Nil for other buttons.
	/// Reported to accessibility as a toggle’s value.
	var isToggledOn: Bool? {
		didSet {
			if isToggledOn != oldValue {
				NSAccessibility.post(element: self, notification: .valueChanged)
			}
		}
	}

	/// The button’s name, shown in Text Only and Icon and Text. Some change with state, such as Mark Read.
	var label = "" {
		didSet {
			if label != oldValue {
				labelDidChange()
			}
		}
	}

	/// Shown in place of `label` in Text Only, for a button whose state its image shows otherwise, such as Read Articles Filter.
	var textOnlyLabel: String? {
		didSet {
			if textOnlyLabel != oldValue {
				labelDidChange()
			}
		}
	}

	/// Every label the button may show. Its width comes from the widest, so it doesn’t change when its label does.
	var possibleLabels = [String]() {
		didSet {
			superview?.needsLayout = true
		}
	}

	/// Every `textOnlyLabel` the button may show, counted in its width only in Text Only.
	var possibleTextOnlyLabels = [String]() {
		didSet {
			superview?.needsLayout = true
		}
	}

	/// Icon Only shows the image, Text Only the label, and Icon and Text the label under the image.
	var displayMode = ToolbarDisplayMode.iconOnly {
		didSet {
			if displayMode != oldValue {
				updateContent()
			}
		}
	}

	var showsLabel: Bool {
		displayMode != .iconOnly
	}

	override var isEnabled: Bool {
		didSet {
			// A label has its own color, which doesn’t dim on its own.
			if isEnabled != oldValue && showsLabel {
				updateContent()
			}
		}
	}

	/// In Text Only, drawn after the label, such as a menu button’s chevron. Already sized for the button.
	var labelTrailingImage: NSImage? {
		didSet {
			updateContent()
		}
	}

	/// While a progress indicator takes the label’s place.
	var isLabelHidden = false {
		didSet {
			if isLabelHidden != oldValue {
				updateContent()
			}
		}
	}

	/// Applied to symbol images.
	var imageSymbolConfiguration = MainWindowToolbarButton.symbolConfiguration

	/// The width the widest of its labels needs, the same whether or not it’s hidden, so the button doesn’t change width.
	var labelWidth: CGFloat {
		let attributes: [NSAttributedString.Key: Any] = [.font: currentLabelFont]
		let textWidth = (possibleLabels + [label] + currentPossibleTextOnlyLabels).map { ($0 as NSString).size(withAttributes: attributes).width }.max() ?? 0
		let imageWidth = displayMode == .textOnly ? labelTrailingImage?.size.width ?? 0 : 0
		return (textWidth + imageWidth).rounded(.up)
	}

	// The image as set, before alignment. Validation sets the same image again and again, so this skips redundant work.
	private var sourceImage: NSImage?
	private var alignedSourceImage: NSImage?
	// With room below it for the space above the label, in Icon and Text.
	private var alignedSourceImageWithLabelSpacing: NSImage?
	private var mouseInsideTrackingArea: NSTrackingArea?

	override var image: NSImage? {
		get {
			super.image
		}
		set {
			guard newValue !== sourceImage else {
				return
			}
			sourceImage = newValue
			if let newValue {
				let alignedImage = Self.alignedImage(newValue, configuration: imageSymbolConfiguration)
				alignedSourceImage = alignedImage
				alignedSourceImageWithLabelSpacing = Self.imageWithLabelSpacing(alignedImage)
			} else {
				alignedSourceImage = nil
				alignedSourceImageWithLabelSpacing = nil
			}
			updateContent()
		}
	}

	override func updateTrackingAreas() {
		super.updateTrackingAreas()
		guard mouseInsideTrackingArea == nil else {
			return
		}
		let trackingArea = NSTrackingArea(rect: .zero, options: [.mouseEnteredAndExited, .activeInActiveApp, .inVisibleRect], owner: self, userInfo: nil)
		addTrackingArea(trackingArea)
		mouseInsideTrackingArea = trackingArea
	}

	override func mouseEntered(with event: NSEvent) {
		super.mouseEntered(with: event)
		isMouseInside = true
	}

	override func mouseExited(with event: NSEvent) {
		super.mouseExited(with: event)
		isMouseInside = false
	}

	override func accessibilitySubrole() -> NSAccessibility.Subrole? {
		isToggledOn == nil ? super.accessibilitySubrole() : .toggle
	}

	override func accessibilityValue() -> Any? {
		guard let isToggledOn else {
			return super.accessibilityValue()
		}
		return NSNumber(value: isToggledOn)
	}

	override func viewDidChangeEffectiveAppearance() {
		super.viewDidChangeEffectiveAppearance()
		updateTintColor()
	}

	/// Shows the menu below the button, highlighting the button until the menu closes.
	func popUpMenu(_ menu: NSMenu) {
		let menuY = isFlipped ? bounds.maxY + Self.menuOffset : bounds.minY - Self.menuOffset
		// The app’s appearance, even when the button is over a dark sidebar.
		menu.appearance = NSApp.effectiveAppearance
		highlight(true)
		menu.popUp(positioning: nil, at: NSPoint(x: bounds.minX, y: menuY), in: self)
		highlight(false)
	}

	/// Returns `image`, with `configuration` applied if it’s a symbol, drawn on a template image with its alignment rect centered.
	/// The canvas is `canvasSize`, or larger where the image is larger, so an image is never clipped.
	static func alignedImage(_ image: NSImage, configuration: NSImage.SymbolConfiguration = symbolConfiguration, canvasSize minimumCanvasSize: NSSize = imageCanvasSize) -> NSImage {
		let configuredImage = image.withSymbolConfiguration(configuration) ?? image
		let canvasSize = NSSize(width: max(minimumCanvasSize.width, configuredImage.size.width), height: max(minimumCanvasSize.height, configuredImage.size.height))
		let alignmentRect = configuredImage.alignmentRect
		let imageRect = NSRect(x: ((canvasSize.width - alignmentRect.width) / 2) - alignmentRect.minX, y: ((canvasSize.height - alignmentRect.height) / 2) - alignmentRect.minY, width: configuredImage.size.width, height: configuredImage.size.height)
		let alignedImage = NSImage(size: canvasSize, flipped: false) { _ in
			configuredImage.draw(in: imageRect)
			return true
		}
		alignedImage.isTemplate = true
		alignedImage.accessibilityDescription = configuredImage.accessibilityDescription
		return alignedImage
	}

	/// `image` with `smallLabelSpacing` of empty space below it, since a button puts its title right under its image.
	static func imageWithLabelSpacing(_ image: NSImage) -> NSImage {
		let size = NSSize(width: image.size.width, height: image.size.height + smallLabelSpacing)
		let spacedImage = NSImage(size: size, flipped: false) { _ in
			image.draw(in: NSRect(x: 0, y: smallLabelSpacing, width: image.size.width, height: image.size.height))
			return true
		}
		spacedImage.isTemplate = true
		spacedImage.accessibilityDescription = image.accessibilityDescription
		return spacedImage
	}
}

private extension MainWindowToolbarButton {

	/// The Light or Dark choice for the appearance the button is drawn in.
	func updateTintColor() {
		let isDark = effectiveAppearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
		let buttonColor = isDark ? colorPair.dark : colorPair.light
		contentTintColor = buttonColor.color
		if displayMode == .textOnly {
			updateContent()
		}
	}

	var displayedLabel: String {
		if displayMode == .textOnly, let textOnlyLabel {
			return textOnlyLabel
		}
		return label
	}

	var currentPossibleTextOnlyLabels: [String] {
		guard displayMode == .textOnly else {
			return []
		}
		return possibleTextOnlyLabels + [textOnlyLabel].compactMap { $0 }
	}

	var currentLabelFont: NSFont {
		displayMode == .iconAndText ? Self.smallLabelFont : Self.labelFont
	}

	/// The image, the label in the button’s color, or the image with the label in the standard label color under it.
	/// The label’s color is set here, since a borderless button would otherwise draw its title in the system’s color.
	func updateContent() {
		switch displayMode {
		case .iconOnly:
			super.image = alignedSourceImage
			imagePosition = .imageOnly
			return
		case .textOnly:
			super.image = labelTrailingImage
			imagePosition = labelTrailingImage == nil ? .noImage : .imageTrailing
		case .iconAndText:
			super.image = alignedSourceImageWithLabelSpacing
			imagePosition = .imageAbove
		}
		var labelColor = displayMode == .textOnly ? contentTintColor ?? NSColor.labelColor : NSColor.labelColor
		if !isEnabled {
			labelColor = .tertiaryLabelColor
		}
		let paragraphStyle = NSMutableParagraphStyle()
		paragraphStyle.lineBreakMode = .byTruncatingTail
		// Leading-aligned, so each state’s Text Only label starts at the same x.
		paragraphStyle.alignment = currentPossibleTextOnlyLabels.isEmpty ? .center : .natural
		let attributes: [NSAttributedString.Key: Any] = [.font: currentLabelFont, .foregroundColor: labelColor, .paragraphStyle: paragraphStyle]
		attributedTitle = NSAttributedString(string: isLabelHidden ? "" : displayedLabel, attributes: attributes)
	}

	func labelDidChange() {
		guard showsLabel else {
			return
		}
		updateContent()
		// Only a label outside `possibleLabels` can change the button’s width.
		if !(possibleLabels + currentPossibleTextOnlyLabels).contains(displayedLabel) {
			superview?.needsLayout = true
		}
	}
}

/// A toolbar button that shows a menu on mouse down.
final class MainWindowToolbarMenuButton: MainWindowToolbarButton {

	var pullDownMenu: NSMenu?
	/// Makes the menu each time it’s shown, in place of `pullDownMenu`.
	var makePullDownMenu: (@MainActor () -> NSMenu?)?

	override func mouseDown(with event: NSEvent) {
		showMenu()
	}

	override func accessibilityPerformPress() -> Bool {
		showMenu()
		return true
	}

	// Space, with Keyboard Navigation on.
	override func performClick(_ sender: Any?) {
		showMenu()
	}

	private func showMenu() {
		guard isEnabled, let pullDownMenu = makePullDownMenu?() ?? pullDownMenu else {
			return
		}
		popUpMenu(pullDownMenu)
	}
}

/// A toolbar button that does its action when clicked and shows a menu when held down.
final class MainWindowToolbarHoldMenuButton: MainWindowToolbarButton {

	/// Makes the menu each time it’s shown.
	var makeHoldMenu: (@MainActor () -> NSMenu?)?

	private static let holdDuration: TimeInterval = 0.4

	override var mouseDownCanMoveWindow: Bool {
		false
	}

	override func mouseDown(with event: NSEvent) {
		guard isEnabled, let window else {
			return
		}

		var isInside = true
		var expirationDate = Date(timeIntervalSinceNow: Self.holdDuration)
		highlight(true)
		defer {
			highlight(false)
		}

		while true {
			guard let nextEvent = window.nextEvent(matching: [.leftMouseUp, .leftMouseDragged], until: expirationDate, inMode: .eventTracking, dequeue: true) else {
				if isInside {
					showHoldMenu()
					return
				}
				// Dragged off the button: wait for mouse up.
				expirationDate = .distantFuture
				continue
			}

			isInside = bounds.contains(convert(nextEvent.locationInWindow, from: nil))
			highlight(isInside)
			if nextEvent.type == .leftMouseUp {
				if isInside {
					sendAction(action, to: target)
				}
				return
			}
		}
	}

	override func accessibilityPerformShowMenu() -> Bool {
		guard isEnabled else {
			return false
		}
		showHoldMenu()
		return true
	}

	private func showHoldMenu() {
		guard let menu = makeHoldMenu?() else {
			return
		}
		popUpMenu(menu)
	}
}
