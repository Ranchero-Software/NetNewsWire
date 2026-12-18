//
//  MainWindowToolbarButton.swift
//  NetNewsWire
//
//  Created by Brent Simmons on 12/8/26.
//

import AppKit

/// A button in the main window’s toolbar. Validated like a menu item.
/// Its image is drawn centered on the symbol’s alignment rect rather than on the image’s bounds,
/// so every symbol in the toolbar sits on the same baseline, as symbols do in a line of text.
class MainWindowToolbarButton: NSButton, NSValidatedUserInterfaceItem {

	static let symbolConfiguration = NSImage.SymbolConfiguration(pointSize: 17, weight: .regular)
	static let imageCanvasSize = NSSize(width: 28, height: 28)
	static let labelFont = NSFont.systemFont(ofSize: NSFont.systemFontSize)

	/// The light and dark color choices.
	var colorPair = ToolbarButtonColorPair(light: .gray, dark: .gray) {
		didSet {
			if colorPair != oldValue {
				updateTintColor()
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

	/// The button’s name, shown in place of its image when `showsLabel` is true. Some change with state, such as Mark Read.
	var label = "" {
		didSet {
			if label != oldValue {
				labelDidChange()
			}
		}
	}

	/// Text Only shows the label instead of the image.
	var showsLabel = false {
		didSet {
			if showsLabel != oldValue {
				updateContent()
			}
		}
	}

	/// Drawn after the label, such as a menu button’s chevron. Already sized for the button.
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

	/// The width the label needs, the same whether or not it’s hidden, so the button doesn’t change width.
	var labelWidth: CGFloat {
		let textWidth = (label as NSString).size(withAttributes: [.font: Self.labelFont]).width
		let imageWidth = labelTrailingImage?.size.width ?? 0
		return (textWidth + imageWidth).rounded(.up)
	}

	// The image as set, before alignment. Validation sets the same image again and again, so this skips redundant work.
	private var sourceImage: NSImage?
	private var alignedSourceImage: NSImage?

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
				alignedSourceImage = Self.alignedImage(newValue, configuration: imageSymbolConfiguration)
			} else {
				alignedSourceImage = nil
			}
			updateContent()
		}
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
}

private extension MainWindowToolbarButton {

	/// The Light or Dark choice for the appearance the button is drawn in.
	func updateTintColor() {
		let isDark = effectiveAppearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
		let buttonColor = isDark ? colorPair.dark : colorPair.light
		contentTintColor = buttonColor.color
		if showsLabel {
			updateContent()
		}
	}

	/// The image, or the label in the button’s color, since a borderless button would otherwise draw its title in the system’s color.
	func updateContent() {
		guard showsLabel else {
			super.image = alignedSourceImage
			imagePosition = .imageOnly
			return
		}
		super.image = labelTrailingImage
		imagePosition = labelTrailingImage == nil ? .noImage : .imageTrailing
		let paragraphStyle = NSMutableParagraphStyle()
		paragraphStyle.lineBreakMode = .byTruncatingTail
		let attributes: [NSAttributedString.Key: Any] = [.font: Self.labelFont, .foregroundColor: contentTintColor ?? NSColor.labelColor, .paragraphStyle: paragraphStyle]
		attributedTitle = NSAttributedString(string: isLabelHidden ? "" : label, attributes: attributes)
	}

	func labelDidChange() {
		guard showsLabel else {
			return
		}
		updateContent()
		// The button’s width follows its label.
		superview?.needsLayout = true
	}
}

/// A toolbar button that shows a menu on mouse down.
final class MainWindowToolbarMenuButton: MainWindowToolbarButton {

	var pullDownMenu: NSMenu?
	/// Makes the menu each time it’s shown, in place of `pullDownMenu`.
	var makePullDownMenu: (@MainActor () -> NSMenu?)?

	// Space between the button’s bottom and the menu’s top.
	private static let menuOffset: CGFloat = 4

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
		let menuY = isFlipped ? bounds.maxY + Self.menuOffset : bounds.minY - Self.menuOffset
		highlight(true)
		pullDownMenu.popUp(positioning: nil, at: NSPoint(x: bounds.minX, y: menuY), in: self)
		highlight(false)
	}
}
