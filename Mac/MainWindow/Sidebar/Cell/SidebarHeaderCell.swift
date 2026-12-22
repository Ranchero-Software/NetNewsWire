//
//  SidebarHeaderCell.swift
//  NetNewsWire
//
//  Created by Brent Simmons on 12/18/26.
//

import AppKit
import RSCore

/// A sidebar section heading, such as Smart Feeds or an account name.
///
/// The source list draws its heading text field in its own color, ignoring `textColor`. That color is too dim
/// on the app’s own dark backgrounds, so there a plain label takes the text field’s place.
final class SidebarHeaderCell: NSTableCellView {

	private let brighterLabel: NSTextField = {
		let label = NSTextField(labelWithString: "")
		label.lineBreakMode = .byTruncatingTail
		label.textColor = .secondaryLabelColor
		label.isHidden = true
		return label
	}()

	override init(frame frameRect: NSRect) {
		super.init(frame: frameRect)
		commonInit()
	}

	required init?(coder: NSCoder) {
		super.init(coder: coder)
		commonInit()
	}

	override func viewWillDraw() {
		updateBrighterLabel()
		super.viewWillDraw()
	}

	override func viewDidChangeEffectiveAppearance() {
		super.viewDidChangeEffectiveAppearance()
		needsDisplay = true
	}

	// MARK: - Notifications

	@objc func handleSidebarBackgroundDidChange(_ notification: Notification) {
		needsDisplay = true
	}
}

private extension SidebarHeaderCell {

	func commonInit() {
		addSubview(brighterLabel)
		NotificationCenter.default.addObserver(self, selector: #selector(handleSidebarBackgroundDidChange(_:)), name: .sidebarBackgroundDidChange, object: nil)
	}

	func updateBrighterLabel() {
		guard let textField else {
			return
		}
		let showsBrighterLabel = AppDefaults.sidebarBackground != .system && effectiveAppearance.isDarkMode
		brighterLabel.isHidden = !showsBrighterLabel
		textField.isHidden = showsBrighterLabel
		guard showsBrighterLabel else {
			return
		}

		// The source list draws the heading with this font, not the text field’s font.
		let headingText = textField.attributedStringValue
		let headingFont = headingText.length > 0 ? headingText.attribute(.font, at: 0, effectiveRange: nil) as? NSFont : nil
		brighterLabel.font = headingFont ?? textField.font
		brighterLabel.stringValue = textField.stringValue
		brighterLabel.frame = textField.frame
	}
}
