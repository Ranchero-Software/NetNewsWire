//
//  MainTimelineScrollPastFooterView.swift
//  NetNewsWire-iOS
//
//  Created by Brent Simmons on 12/15/26.
//

import UIKit

/// Empty space after the last row. When marking read on scroll, it lets every row scroll under the navigation bar.
final class MainTimelineScrollPastFooterView: UICollectionReusableView {

	var height: CGFloat {
		get {
			heightConstraint.constant
		}
		set {
			heightConstraint.constant = newValue
		}
	}

	private lazy var heightConstraint = heightAnchor.constraint(equalToConstant: 0)

	override init(frame: CGRect) {
		super.init(frame: frame)
		commonInit()
	}

	required init?(coder: NSCoder) {
		super.init(coder: coder)
		commonInit()
	}
}

private extension MainTimelineScrollPastFooterView {

	func commonInit() {
		// This covers the button in an empty timeline, so let taps through.
		isUserInteractionEnabled = false

		// The layout sets this view’s frame, which can briefly differ from the height. This gives way instead of conflicting.
		heightConstraint.priority = .required - 1
		heightConstraint.isActive = true
	}
}
