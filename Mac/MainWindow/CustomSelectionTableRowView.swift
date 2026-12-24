//
//  CustomSelectionTableRowView.swift
//  NetNewsWire
//
//  Created by Brent Simmons on 12/18/26.
//

import AppKit

/// Shows a focused selection in the muted accent color or gray, with the system selection’s inset and continuous corners.
/// Uses the system’s selection when it’s unfocused, or when the selection color setting is Accent Color.
class CustomSelectionTableRowView: NSTableRowView {

	private let customSelectionView = CustomSelectionView()

	// The inset styles’ system selection, measured from a source list’s selection view.
	private static let selectionHorizontalInset: CGFloat = 10
	private static let selectionCornerRadius: CGFloat = 8

	override var isSelected: Bool {
		didSet {
			updateSelection()
		}
	}

	override var isEmphasized: Bool {
		didSet {
			updateSelection()
		}
	}

	override var isPreviousRowSelected: Bool {
		didSet {
			updateSelection()
		}
	}

	override var isNextRowSelected: Bool {
		didSet {
			updateSelection()
		}
	}

	override init(frame frameRect: NSRect) {
		super.init(frame: frameRect)
		commonInit()
	}

	required init?(coder: NSCoder) {
		super.init(coder: coder)
		commonInit()
	}

	override func layout() {
		super.layout()
		customSelectionView.frame = bounds.insetBy(dx: Self.selectionHorizontalInset, dy: 0)
	}

	override func drawSelection(in dirtyRect: NSRect) {
		guard !usesCustomSelection else {
			return
		}
		super.drawSelection(in: dirtyRect)
	}

	/// Whether a selection, if there is one, is custom rather than the system’s.
	var usesCustomSelection: Bool {
		isEmphasized && customSelectionColor != nil
	}

	func updateSelection() {
		let showsCustomSelection = isSelected && usesCustomSelection
		if showsCustomSelection {
			customSelectionView.color = customSelectionColor
			customSelectionView.roundedCorners = roundedSelectionCorners
		}
		customSelectionView.isHidden = !showsCustomSelection
		needsDisplay = true
	}

	// MARK: - Notifications

	@objc func handleSelectionColorDidChange(_ notification: Notification) {
		updateSelection()
	}

	@objc func handleSystemColorsDidChange(_ notification: Notification) {
		updateSelection()
	}
}

private extension CustomSelectionTableRowView {

	func commonInit() {
		customSelectionView.cornerRadius = Self.selectionCornerRadius
		customSelectionView.isHidden = true
		addSubview(customSelectionView, positioned: .below, relativeTo: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(handleSelectionColorDidChange(_:)), name: .selectionColorDidChange, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(handleSystemColorsDidChange(_:)), name: NSColor.systemColorsDidChangeNotification, object: nil)
	}

	/// Nil when the selection color setting is Accent Color, which uses the system’s selection.
	var customSelectionColor: NSColor? {
		switch AppDefaults.selectionColor {
		case .accentColor:
			nil
		case .mutedAccentColor:
			.mutedAccentSelection
		case .gray:
			.graySelection
		}
	}

	/// Adjacent selected rows join into one rounded rect, rounded only at the top and bottom of the run.
	var roundedSelectionCorners: CACornerMask {
		var corners: CACornerMask = []
		if !isPreviousRowSelected {
			corners.formUnion([.layerMinXMaxYCorner, .layerMaxXMaxYCorner])
		}
		if !isNextRowSelected {
			corners.formUnion([.layerMinXMinYCorner, .layerMaxXMinYCorner])
		}
		return corners
	}
}

// MARK: - CustomSelectionView

/// A rounded rect with continuous corners, like the system selection’s.
private final class CustomSelectionView: NSView {

	var color: NSColor? {
		didSet {
			needsDisplay = true
		}
	}

	var cornerRadius: CGFloat = 0 {
		didSet {
			layer?.cornerRadius = cornerRadius
		}
	}

	/// In this unflipped view’s layer, MaxY corners are the top corners.
	var roundedCorners: CACornerMask = [.layerMinXMinYCorner, .layerMaxXMinYCorner, .layerMinXMaxYCorner, .layerMaxXMaxYCorner] {
		didSet {
			layer?.maskedCorners = roundedCorners
		}
	}

	override init(frame frameRect: NSRect) {
		super.init(frame: frameRect)
		commonInit()
	}

	required init?(coder: NSCoder) {
		super.init(coder: coder)
		commonInit()
	}

	override var wantsUpdateLayer: Bool {
		true
	}

	/// Runs with this view’s appearance current, so a light and dark color resolves correctly.
	override func updateLayer() {
		layer?.backgroundColor = color?.cgColor
	}

	override func hitTest(_ point: NSPoint) -> NSView? {
		nil
	}

	private func commonInit() {
		wantsLayer = true
		layer?.cornerCurve = .continuous
	}
}
