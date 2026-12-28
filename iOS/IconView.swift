//
//  IconView.swift
//  NetNewsWire-iOS
//
//  Created by Maurice Parker on 9/17/19.
//  Copyright © 2019 Ranchero Software. All rights reserved.
//

import UIKit
import RSCore
import Images

@IBDesignable
final class IconView: UIView {

	var iconImage: IconImage? {
		didSet {
			guard iconImage !== oldValue else {
				return
			}
			imageView.image = iconImage?.image
			updateIsDiscernable()
			setNeedsLayout()
		}
	}

	private var isDiscernable = true

	// Light enough for a black icon to show up on a dark background.
	private static let darkIconBackingColor = UIColor(white: 1, alpha: 0.3)

	private let imageView: UIImageView = {
		let imageView = NonIntrinsicImageView(frame: .zero)
		imageView.contentMode = .scaleAspectFit
		imageView.clipsToBounds = true
		imageView.layer.cornerRadius = 2.0
		imageView.layer.cornerCurve = .continuous
		return imageView
	}()

	private var isVerticalBackgroundExposed: Bool {
		return imageView.frame.size.height < bounds.size.height
	}

	private var isSymbolImage: Bool {
		return iconImage?.isSymbol ?? false
	}

	private var isBackgroundSuppressed: Bool {
		return iconImage?.isBackgroundSuppressed ?? false
	}

	override init(frame: CGRect) {
		super.init(frame: frame)
		commonInit()
	}

	required init?(coder: NSCoder) {
		super.init(coder: coder)
		commonInit()
	}

	convenience init() {
		self.init(frame: .zero)
	}

	override func didMoveToSuperview() {
		setNeedsLayout()
	}

	override func layoutSubviews() {
		imageView.setFrameIfNotEqual(rectForImageView())
		updateBackgroundColor()
	}
}

private extension IconView {

	func commonInit() {
		layer.cornerRadius = 4
		clipsToBounds = true
		addSubview(imageView)
		registerForTraitChanges([UITraitUserInterfaceStyle.self], target: self, action: #selector(userInterfaceStyleDidChange))
	}

	/// A cell can get its icon before it’s on screen, and light and dark can switch while it’s showing.
	@objc func userInterfaceStyleDidChange() {
		updateIsDiscernable()
		setNeedsLayout()
	}

	var isDarkMode: Bool {
		traitCollection.userInterfaceStyle == .dark
	}

	/// Whether the icon stands out from the background without a fill behind it.
	func updateIsDiscernable() {
		guard let iconImage, !iconImage.isBackgroundSuppressed else {
			isDiscernable = true
			return
		}
		isDiscernable = isDarkMode ? !iconImage.isDark : !iconImage.isBright
	}

	func rectForImageView() -> CGRect {
		guard !(iconImage?.isSymbol ?? false) else {
			return CGRect(x: 0.0, y: 0.0, width: bounds.size.width, height: bounds.size.height)
		}

		guard let image = iconImage?.image else {
			return CGRect.zero
		}

		let imageSize = image.size
		let viewSize = bounds.size
		guard imageSize.width > 0.0, imageSize.height > 0.0 else {
			return CGRect.zero
		}

		// Aspect-fit, but never scale up — small icons render at natural size, centered.
		let factor = min(viewSize.width / imageSize.width, viewSize.height / imageSize.height, 1.0)
		let width = imageSize.width * factor
		let height = imageSize.height * factor
		let originX = floor((viewSize.width - width) / 2.0)
		let originY = floor((viewSize.height - height) / 2.0)
		return CGRect(x: originX, y: originY, width: width, height: height)
	}

	func updateBackgroundColor() {
		if !isBackgroundSuppressed && ((iconImage != nil && isVerticalBackgroundExposed) || !isDiscernable) {
			backgroundColor = !isDiscernable && isDarkMode ? Self.darkIconBackingColor : Assets.Colors.iconBackground
		} else {
			backgroundColor = nil
		}
	}
}
