//
//  NSAttributedString+Link.swift
//  NetNewsWire
//
//  Created by Brent Simmons on 12/30/26.
//

import AppKit
import RSCore

extension NSAttributedString {

	private static let linkHostTerminators: Set<Character> = ["/", "?", "#"]

	/// A link without its http or https scheme, with the host emphasized, truncated in the middle to fit.
	/// Matches the link tooltip in the article view. See .nnw-link-tooltip in the Default theme.
	static func linkForDisplay(_ link: String, fontSize: CGFloat) -> NSAttributedString {
		let paragraphStyle = NSMutableParagraphStyle()
		paragraphStyle.lineBreakMode = .byTruncatingMiddle

		let strippedLink = link.strippingHTTPOrHTTPSScheme
		let host = strippedLink.prefix { !linkHostTerminators.contains($0) }
		let path = strippedLink.dropFirst(host.count)

		let attributedString = NSMutableAttributedString(string: String(host), attributes: [
			.font: NSFont.systemFont(ofSize: fontSize, weight: .semibold),
			.foregroundColor: NSColor.labelColor,
			.paragraphStyle: paragraphStyle
		])
		attributedString.append(NSAttributedString(string: String(path), attributes: [
			.font: NSFont.systemFont(ofSize: fontSize),
			.foregroundColor: NSColor.secondaryLabelColor,
			.paragraphStyle: paragraphStyle
		]))
		return attributedString
	}
}
