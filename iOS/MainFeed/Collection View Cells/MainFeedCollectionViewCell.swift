//
//  MainFeedCollectionViewCell.swift
//  NetNewsWire-iOS
//
//  Created by Stuart Breckenridge on 23/06/2025.
//  Copyright © 2025 Ranchero Software. All rights reserved.
//

import UIKit
import RSCore
import Account
import RSTree
import Images

final class MainFeedCollectionViewCell: UICollectionViewCell {
	@IBOutlet var feedTitle: UILabel!
	@IBOutlet var faviconView: IconView!
	@IBOutlet var unreadCountLabel: UILabel!
	@IBOutlet var faviconWidthConstraint: NSLayoutConstraint?
	@IBOutlet var feedTitleLeadingConstraint: NSLayoutConstraint?
	private var faviconLeadingConstraint: NSLayoutConstraint?

	private static let faviconWidth: CGFloat = 24
	private static let feedTitleSpacing: CGFloat = 8

	/// Without the icon, the title starts where the icon would be.
	var showsIcon = true {
		didSet {
			guard showsIcon != oldValue else {
				return
			}
			faviconView.isHidden = !showsIcon
			faviconWidthConstraint?.constant = showsIcon ? Self.faviconWidth : 0
			feedTitleLeadingConstraint?.constant = showsIcon ? Self.feedTitleSpacing : 0
		}
	}

	var iconImage: IconImage? {
		didSet {
			faviconView.iconImage = iconImage
			faviconView.tintColor = iconImage?.preferredColor ?? Assets.Colors.secondaryAccent
		}
	}

	private var _unreadCount: Int = 0

	var unreadCount: Int {
		get {
			return _unreadCount
		}
		set {
			_unreadCount = newValue
			unreadCountLabel.isHidden = AppDefaults.unreadCountDisplay.text(for: newValue) == nil
			unreadCountLabel.setUnreadCount(newValue)
			setNeedsUpdateConfiguration()
		}
	}

	/// If the feed is contained in a folder, the indentation level is 1
	/// and the cell's favicon leading constrain is increased. Otherwise,
	/// it has the standard leading constraint.
	///
	/// On the storyboard, no leading constraint is set.
	var indentationLevel: Int = 0 {
		didSet {
			if indentationLevel == 1 {
				faviconLeadingConstraint?.constant = 32
			} else {
				faviconLeadingConstraint?.constant = 16
			}
		}
	}

	override var accessibilityLabel: String? {
		get {
			let name = feedTitle.text ?? ""
			guard let unreadText = AppDefaults.unreadCountDisplay.accessibilityText(for: unreadCount) else {
				return name
			}
			return "\(name) \(unreadText)"
		}
		set {}
	}

    override func awakeFromNib() {
		MainActor.assumeIsolated {
			super.awakeFromNib()
			isAccessibilityElement = true
			feedTitle.isAccessibilityElement = false
			unreadCountLabel.isAccessibilityElement = false
			faviconView.isAccessibilityElement = false
			faviconLeadingConstraint = faviconView.leadingAnchor.constraint(equalTo: contentView.safeAreaLayoutGuide.leadingAnchor)
			faviconLeadingConstraint?.isActive = true
		}
    }

	override func updateConfiguration(using state: UICellConfigurationState) {
		var backgroundConfig = UIBackgroundConfiguration.listCell().updated(for: state)

		// Matches the timeline: selection color and white text when the feeds list is focused, and no highlight
		// while a row is pressed, unless it’s the same system gray as the selection, so the row goes straight to the selected style.
		let focusedSelectionColor = focusedSelectionColor(state)
		let isExpanded = isInExpandedSplitView
		let showsHighlight = !isExpanded && AppDefaults.selectionColor.backgroundColor(isExpanded: isExpanded) == nil
		let isHighlighted = state.isHighlighted && showsHighlight
		if state.isHighlighted && !state.isSelected && !showsHighlight {
			backgroundConfig.backgroundColor = .clear
		}

		switch (isHighlighted || state.isSelected || state.isFocused, traitCollection.userInterfaceIdiom) {
		case _ where focusedSelectionColor != nil:
			backgroundConfig.backgroundColor = focusedSelectionColor
			feedTitle.textColor = .white
			feedTitle.font = UIFont.systemFont(ofSize: UIFont.preferredFont(forTextStyle: .body).pointSize, weight: .semibold)
			unreadCountLabel.textColor = .white
			unreadCountLabel.font = UIFont.systemFont(ofSize: UIFont.preferredFont(forTextStyle: .body).pointSize, weight: .semibold)
			faviconView.tintColor = .white
		case (true, .pad):
			backgroundConfig.backgroundColor = .tertiarySystemFill
			feedTitle.textColor = Assets.Colors.primaryAccent
			feedTitle.font = UIFont.systemFont(ofSize: UIFont.preferredFont(forTextStyle: .body).pointSize,
											   weight: .semibold)
			unreadCountLabel.textColor = Assets.Colors.primaryAccent
			unreadCountLabel.font = UIFont.systemFont(ofSize: UIFont.preferredFont(forTextStyle: .body).pointSize, weight: .semibold)
			faviconView.tintColor = iconImage?.preferredColor ?? Assets.Colors.secondaryAccent
		default:
			feedTitle.textColor = .label
			feedTitle.font = UIFont.preferredFont(forTextStyle: .body)
			unreadCountLabel.font = UIFont.preferredFont(forTextStyle: .body)
			unreadCountLabel.textColor = .secondaryLabel
			faviconView.tintColor = iconImage?.preferredColor ?? Assets.Colors.secondaryAccent
		}
		self.backgroundConfiguration = backgroundConfig
	}
}
