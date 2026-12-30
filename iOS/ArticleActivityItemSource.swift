//
//  ArticleActivityItemSource.swift
//  NetNewsWire-iOS
//
//  Created by Maurice Parker on 9/20/19.
//  Copyright © 2019 Ranchero Software. All rights reserved.
//

import UIKit

final class ArticleActivityItemSource: NSObject, UIActivityItemSource {

	private let url: URL
	private let subject: String?

	private static let blueskyActivityType = UIActivity.ActivityType("xyz.blueskyweb.app.Share-with-Bluesky")

	init(url: URL, subject: String?) {
		self.url = url
		self.subject = subject
	}

	func activityViewControllerPlaceholderItem(_: UIActivityViewController) -> Any {
		return url
	}

	func activityViewController(_ activityViewController: UIActivityViewController, itemForActivityType activityType: UIActivity.ActivityType?) -> Any? {
		// Bluesky uses only the first shared item, so the title and URL have to be in the same item.
		if activityType == Self.blueskyActivityType, let subject, !subject.isEmpty {
			return "\(subject)\n\(url.absoluteString)"
		}
		return url
	}

	func activityViewController(_ activityViewController: UIActivityViewController, subjectForActivityType activityType: UIActivity.ActivityType?) -> String {
		return subject ?? ""
	}

}
