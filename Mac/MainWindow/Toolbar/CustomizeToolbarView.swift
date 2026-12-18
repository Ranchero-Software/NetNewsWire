//
//  CustomizeToolbarView.swift
//  NetNewsWire
//
//  Created by Brent Simmons on 12/17/26.
//

import AppKit
import SwiftUI

/// The Customize Toolbar window’s content: a grouped form, like System Settings.
struct CustomizeToolbarView: View {

	/// Called once, with the form’s full height, so the window can start that tall.
	let onFirstContentHeight: @MainActor (CGFloat) -> Void
	@State private var model = CustomizeToolbarModel()
	@Environment(\.colorScheme) private var colorScheme
	@State private var isConfirmingReset = false
	/// The form’s full height, down to and including its bottom padding. The window grows no taller.
	@State private var contentHeight: CGFloat?

	private static let symbolWidth: CGFloat = 22
	private static let colorPickerWidth: CGFloat = 150
	private static let switchWidth: CGFloat = 44
	private static let resetButtonTopPadding: CGFloat = 8
	// Wide enough that no name or button label wraps.
	private static let minimumWidth: CGFloat = 640
	private static let minimumHeight: CGFloat = 400
	private static let colorButtonSpacing: CGFloat = 8

	var body: some View {
		form
		.onScrollGeometryChange(for: CGFloat.self) { geometry in
			// Before the form has a size, it reports heights far larger than its content.
			guard geometry.containerSize.height > 0 else {
				return 0
			}
			return geometry.contentSize.height + geometry.contentInsets.top + geometry.contentInsets.bottom
		} action: { _, newContentHeight in
			guard newContentHeight > 0 else {
				return
			}
			let isFirstContentHeight = contentHeight == nil
			contentHeight = newContentHeight
			if isFirstContentHeight {
				onFirstContentHeight(newContentHeight)
			}
		}
		.frame(minWidth: Self.minimumWidth, minHeight: Self.minimumHeight, maxHeight: contentHeight ?? .infinity)
		.confirmationDialog(NSLocalizedString("Reset the toolbar to its defaults?", comment: "Title of the alert that confirms resetting the Customize Toolbar settings"), isPresented: $isConfirmingReset) {
			Button(NSLocalizedString("Reset", comment: "Button that confirms resetting the Customize Toolbar settings"), role: .destructive) {
				AppDefaults.resetToolbarToDefaults()
			}
			Button(NSLocalizedString("Cancel", comment: "Cancel button"), role: .cancel) {
			}
		} message: {
			Text(NSLocalizedString("The toolbar’s style, background, buttons, and button colors go back to their defaults.", comment: "Message of the alert that confirms resetting the Customize Toolbar settings"))
		}
	}
}

// MARK: - Private

private extension CustomizeToolbarView {

	var form: some View {
		Form {
			Section(NSLocalizedString("Toolbar", comment: "Toolbar")) {
				glassToggle
				Picker(NSLocalizedString("Background", comment: "Background"), selection: backgroundBinding) {
					Text(NSLocalizedString("Translucent", comment: "Translucent")).tag(ToolbarBackground.translucent)
					Text(NSLocalizedString("Solid", comment: "Solid")).tag(ToolbarBackground.solid)
					Text(NSLocalizedString("Gradient", comment: "Gradient")).tag(ToolbarBackground.gradient)
				}
				Picker(NSLocalizedString("Buttons show", comment: "Label for the Customize Toolbar setting that chooses icons, text, or both"), selection: displayModeBinding) {
					Text(NSLocalizedString("Icon and Text", comment: "Icon and Text")).tag(ToolbarDisplayMode.iconAndText)
					Text(NSLocalizedString("Icon Only", comment: "Icon Only")).tag(ToolbarDisplayMode.iconOnly)
					Text(NSLocalizedString("Text Only", comment: "Text Only")).tag(ToolbarDisplayMode.textOnly)
				}
				Toggle(NSLocalizedString("Full-height sidebar", comment: "Full-height sidebar"), isOn: fullHeightSidebarBinding)
					.toggleStyle(.switch)
			}

			Section {
				buttonsHeader
				ForEach(MainWindowToolbarItem.allCases, id: \.self) { item in
					itemRow(item)
				}
				HStack {
					EqualWidthHStack(spacing: Self.colorButtonSpacing) {
						Button {
							model.setButtonColors(MainWindowToolbarItem.allGrayButtonColors)
						} label: {
							Text(NSLocalizedString("Make All Buttons Gray", comment: "Make All Buttons Gray"))
								.lineLimit(1)
								.frame(maxWidth: .infinity)
						}
						.disabled(model.buttonColors == MainWindowToolbarItem.allGrayButtonColors)
						Button {
							model.setButtonColors(MainWindowToolbarItem.defaultButtonColors)
						} label: {
							Text(NSLocalizedString("Use Default Colors", comment: "Use Default Colors"))
								.lineLimit(1)
								.frame(maxWidth: .infinity)
						}
						.disabled(model.buttonColors == MainWindowToolbarItem.defaultButtonColors)
					}
					Spacer()
				}
			} header: {
				Text(NSLocalizedString("Buttons", comment: "Buttons"))
			} footer: {
				// Below the last box, not in one, since it resets the whole window. In the footer, so it scrolls with the form.
				HStack {
					Spacer()
					Button(NSLocalizedString("Reset to Defaults", comment: "Reset to Defaults")) {
						isConfirmingReset = true
					}
					.disabled(model.isAtDefaults)
				}
				.padding(.top, Self.resetButtonTopPadding)
			}
		}
		.formStyle(.grouped)
	}

	var isGlassAvailable: Bool {
		if #available(macOS 26, *) {
			return true
		}
		return false
	}

	/// Glass needs macOS 26. Earlier, the switch is off, which is what the toolbar draws, and disabled.
	var glassToggle: some View {
		Toggle(NSLocalizedString("Liquid Glass buttons", comment: "Liquid Glass buttons"), isOn: glassBinding)
			.toggleStyle(.switch)
			.disabled(!isGlassAvailable)
	}

	var buttonsHeader: some View {
		HStack {
			Spacer()
			// Centered over the pop-ups, whose contents are inset from their edges.
			Text(NSLocalizedString("Light", comment: "Light"))
				.frame(width: Self.colorPickerWidth)
			Text(NSLocalizedString("Dark", comment: "Dark"))
				.frame(width: Self.colorPickerWidth)
			Color.clear
				.frame(width: Self.switchWidth, height: 1)
		}
		.foregroundStyle(.secondary)
	}

	/// The button’s symbol in its color, its name, its Light and Dark color pop-ups, and a switch to show it.
	func itemRow(_ item: MainWindowToolbarItem) -> some View {
		let colorPair = model.colorPair(for: item)
		let tintColor = colorScheme == .dark ? colorPair.dark.color : colorPair.light.color
		let lightFormat = NSLocalizedString("%@, Light", comment: "Accessibility label for a toolbar button’s light mode color pop-up, such as “Refresh, Light”")
		let darkFormat = NSLocalizedString("%@, Dark", comment: "Accessibility label for a toolbar button’s dark mode color pop-up, such as “Refresh, Dark”")

		return HStack {
			Image(nsImage: item.image)
				.renderingMode(.template)
				.foregroundStyle(Color(nsColor: tintColor))
				.frame(width: Self.symbolWidth)
				.accessibilityHidden(true)
			Text(item.title)
				.lineLimit(1)
			Spacer()
			ToolbarColorPopUp(accessibilityTitle: String(format: lightFormat, item.title), selection: colorBinding(for: item, isDark: false), swatches: CustomizeToolbarSwatches.light)
				.frame(width: Self.colorPickerWidth)
			ToolbarColorPopUp(accessibilityTitle: String(format: darkFormat, item.title), selection: colorBinding(for: item, isDark: true), swatches: CustomizeToolbarSwatches.dark)
				.frame(width: Self.colorPickerWidth)
			Toggle(item.title, isOn: visibilityBinding(for: item))
				.toggleStyle(.switch)
				.labelsHidden()
				.frame(width: Self.switchWidth, alignment: .trailing)
		}
	}

	// MARK: - Bindings

	var glassBinding: Binding<Bool> {
		Binding(get: { isGlassAvailable && model.buttonStyle == .glass }, set: { AppDefaults.toolbarButtonStyle = $0 ? .glass : .plain })
	}

	var backgroundBinding: Binding<ToolbarBackground> {
		Binding(get: { model.background }, set: { AppDefaults.toolbarBackground = $0 })
	}

	var displayModeBinding: Binding<ToolbarDisplayMode> {
		Binding(get: { model.displayMode }, set: { AppDefaults.toolbarDisplayMode = $0 })
	}

	var fullHeightSidebarBinding: Binding<Bool> {
		Binding(get: { model.fullHeightSidebar }, set: { AppDefaults.fullHeightSidebar = $0 })
	}

	func visibilityBinding(for item: MainWindowToolbarItem) -> Binding<Bool> {
		Binding(get: { model.visibleItems.contains(item) }, set: { model.setVisible($0, item) })
	}

	func colorBinding(for item: MainWindowToolbarItem, isDark: Bool) -> Binding<ToolbarButtonColor> {
		Binding(get: {
			let colorPair = model.colorPair(for: item)
			return isDark ? colorPair.dark : colorPair.light
		}, set: { color in
			model.setColor(color, for: item, isDark: isDark)
		})
	}
}

// MARK: - CustomizeToolbarModel

/// The toolbar settings, kept current from their change notifications. Setters write to AppDefaults, which posts those notifications.
@MainActor @Observable final class CustomizeToolbarModel {

	private(set) var visibleItems = AppDefaults.toolbarVisibleItems
	private(set) var buttonColors = AppDefaults.toolbarButtonColors
	private(set) var buttonStyle = AppDefaults.toolbarButtonStyle
	private(set) var background = AppDefaults.toolbarBackground
	private(set) var displayMode = AppDefaults.toolbarDisplayMode
	private(set) var fullHeightSidebar = AppDefaults.fullHeightSidebar
	private(set) var isAtDefaults = AppDefaults.isToolbarAtDefaults

	init() {
		NotificationCenter.default.addObserver(self, selector: #selector(handleToolbarVisibleItemsDidChange(_:)), name: .toolbarVisibleItemsDidChange, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(handleToolbarButtonColorsDidChange(_:)), name: .toolbarButtonColorsDidChange, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(handleToolbarButtonStyleDidChange(_:)), name: .toolbarButtonStyleDidChange, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(handleToolbarBackgroundDidChange(_:)), name: .toolbarBackgroundDidChange, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(handleToolbarDisplayModeDidChange(_:)), name: .toolbarDisplayModeDidChange, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(handleFullHeightSidebarDidChange(_:)), name: .fullHeightSidebarDidChange, object: nil)
	}

	func colorPair(for item: MainWindowToolbarItem) -> ToolbarButtonColorPair {
		buttonColors[item] ?? ToolbarButtonColorPair(light: item.defaultColor, dark: item.defaultColor)
	}

	func setVisible(_ isVisible: Bool, _ item: MainWindowToolbarItem) {
		var updatedItems = visibleItems
		if isVisible {
			updatedItems.insert(item)
		} else {
			updatedItems.remove(item)
		}
		AppDefaults.toolbarVisibleItems = updatedItems
	}

	func setColor(_ color: ToolbarButtonColor, for item: MainWindowToolbarItem, isDark: Bool) {
		var updatedColors = buttonColors
		let colorPair = colorPair(for: item)
		updatedColors[item] = isDark ? ToolbarButtonColorPair(light: colorPair.light, dark: color) : ToolbarButtonColorPair(light: color, dark: colorPair.dark)
		AppDefaults.toolbarButtonColors = updatedColors
	}

	func setButtonColors(_ colors: [MainWindowToolbarItem: ToolbarButtonColorPair]) {
		AppDefaults.toolbarButtonColors = colors
	}

	// MARK: - Notifications

	@objc func handleToolbarVisibleItemsDidChange(_ notification: Notification) {
		visibleItems = AppDefaults.toolbarVisibleItems
		isAtDefaults = AppDefaults.isToolbarAtDefaults
	}

	@objc func handleToolbarButtonColorsDidChange(_ notification: Notification) {
		buttonColors = AppDefaults.toolbarButtonColors
		isAtDefaults = AppDefaults.isToolbarAtDefaults
	}

	@objc func handleToolbarButtonStyleDidChange(_ notification: Notification) {
		buttonStyle = AppDefaults.toolbarButtonStyle
		isAtDefaults = AppDefaults.isToolbarAtDefaults
	}

	@objc func handleToolbarBackgroundDidChange(_ notification: Notification) {
		background = AppDefaults.toolbarBackground
		isAtDefaults = AppDefaults.isToolbarAtDefaults
	}

	@objc func handleToolbarDisplayModeDidChange(_ notification: Notification) {
		displayMode = AppDefaults.toolbarDisplayMode
		isAtDefaults = AppDefaults.isToolbarAtDefaults
	}

	@objc func handleFullHeightSidebarDidChange(_ notification: Notification) {
		fullHeightSidebar = AppDefaults.fullHeightSidebar
		isAtDefaults = AppDefaults.isToolbarAtDefaults
	}
}

// MARK: - EqualWidthHStack

/// Lays out its views in a row, each as wide as the widest. Each button’s label needs `.frame(maxWidth: .infinity)` to fill that width.
struct EqualWidthHStack: Layout {

	let spacing: CGFloat

	func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
		let largestSize = largestSize(subviews)
		let totalSpacing = spacing * CGFloat(max(subviews.count - 1, 0))
		return CGSize(width: (largestSize.width * CGFloat(subviews.count)) + totalSpacing, height: largestSize.height)
	}

	func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
		let largestSize = largestSize(subviews)
		var x = bounds.minX
		for subview in subviews {
			subview.place(at: CGPoint(x: x, y: bounds.midY), anchor: .leading, proposal: ProposedViewSize(largestSize))
			x += largestSize.width + spacing
		}
	}

	private func largestSize(_ subviews: Subviews) -> CGSize {
		subviews.reduce(CGSize.zero) { largestSize, subview in
			let size = subview.sizeThatFits(.unspecified)
			return CGSize(width: max(largestSize.width, size.width), height: max(largestSize.height, size.height))
		}
	}
}

// MARK: - ToolbarColorPopUp

/// An AppKit pop-up, which keeps the swatch and name at its leading edge and its arrows at its trailing edge.
struct ToolbarColorPopUp: NSViewRepresentable {

	let accessibilityTitle: String
	@Binding var selection: ToolbarButtonColor
	/// Each color’s swatch, drawn as it looks in the column’s appearance.
	let swatches: [ToolbarButtonColor: NSImage]

	func makeNSView(context: Context) -> NSPopUpButton {
		let popup = NSPopUpButton(frame: .zero, pullsDown: false)
		for color in ToolbarButtonColor.allCases {
			let menuItem = NSMenuItem(title: color.title, action: nil, keyEquivalent: "")
			menuItem.tag = Self.tag(for: color)
			menuItem.image = swatches[color]
			#if compiler(>=6.4)
			// preferredImageVisibility is new in macOS 27, which hides menu item images by default.
			if #available(macOS 27, *) {
				menuItem.preferredImageVisibility = .visible
			}
			#endif
			popup.menu?.addItem(menuItem)
		}
		popup.target = context.coordinator
		popup.action = #selector(Coordinator.popUpDidChange(_:))
		popup.setAccessibilityLabel(accessibilityTitle)
		return popup
	}

	func updateNSView(_ popup: NSPopUpButton, context: Context) {
		context.coordinator.selection = $selection
		popup.selectItem(withTag: Self.tag(for: selection))
	}

	func makeCoordinator() -> Coordinator {
		Coordinator(selection: $selection)
	}

	static func tag(for color: ToolbarButtonColor) -> Int {
		ToolbarButtonColor.allCases.firstIndex(of: color) ?? 0
	}

	@MainActor final class Coordinator: NSObject {

		var selection: Binding<ToolbarButtonColor>

		init(selection: Binding<ToolbarButtonColor>) {
			self.selection = selection
		}

		@objc func popUpDidChange(_ sender: NSPopUpButton) {
			let colors = ToolbarButtonColor.allCases
			let tag = sender.selectedTag()
			guard colors.indices.contains(tag) else {
				return
			}
			selection.wrappedValue = colors[tag]
		}
	}
}

// MARK: - CustomizeToolbarSwatches

/// A round swatch per color, resolved for light or dark mode so each column shows its own appearance.
struct CustomizeToolbarSwatches {

	@MainActor static let light = makeSwatches(.aqua)
	@MainActor static let dark = makeSwatches(.darkAqua)

	private static let swatchDiameter: CGFloat = 12
	// The closed pop-up puts its title right against the image, so the image carries its own space after the circle.
	private static let spaceAfterSwatch: CGFloat = 4
	// Keeps a swatch close to the menu’s background, such as Gray in the Dark column, visible.
	@MainActor private static let borderColor = NSColor(white: 0, alpha: 0.2)
	private static let borderWidth: CGFloat = 1

	@MainActor private static func makeSwatches(_ appearanceName: NSAppearance.Name) -> [ToolbarButtonColor: NSImage] {
		var swatches = [ToolbarButtonColor: NSImage]()
		for color in ToolbarButtonColor.allCases {
			swatches[color] = makeSwatch(color.color, appearanceName: appearanceName)
		}
		return swatches
	}

	@MainActor private static func makeSwatch(_ dynamicColor: NSColor, appearanceName: NSAppearance.Name) -> NSImage {
		var resolvedColor = dynamicColor
		NSAppearance(named: appearanceName)?.performAsCurrentDrawingAppearance {
			resolvedColor = dynamicColor.usingColorSpace(.sRGB) ?? dynamicColor
		}
		let swatchColor = resolvedColor
		let swatchBorderColor = borderColor
		let swatchBorderWidth = borderWidth
		let circleRect = NSRect(x: 0, y: 0, width: swatchDiameter, height: swatchDiameter)
		return NSImage(size: NSSize(width: swatchDiameter + spaceAfterSwatch, height: swatchDiameter), flipped: false) { _ in
			let path = NSBezierPath(ovalIn: circleRect.insetBy(dx: swatchBorderWidth / 2, dy: swatchBorderWidth / 2))
			swatchColor.setFill()
			path.fill()
			swatchBorderColor.setStroke()
			path.lineWidth = swatchBorderWidth
			path.stroke()
			return true
		}
	}
}
