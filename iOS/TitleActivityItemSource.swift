//
//  TitleActivityItemSource.swift
//  NetNewsWire-iOS
//
//  Created by Martin Hartl on 01/11/20.
//  Copyright © 2020 Ranchero Software. All rights reserved.
//

import UIKit

final class TitleActivityItemSource: NSObject, UIActivityItemSource {

	private let title: String?

	private static let activityTypes: Set<String> = [
		"com.omnigroup.OmniFocus3.iOS.QuickEntry",
		"com.culturedcode.ThingsiPhone.ShareExtension",
		"com.buffer.buffer.Buffer",
		"org.joinmastodon.app.ShareActionExtension",
		"com.tapbots.Ivory.shareextension",
		"com.thomasricouard.IceCubesApp.IceCubesShareExtension"
	]

	// An extension’s bundle ID always starts with its app’s bundle ID.
	private static let activityTypePrefixes = [
		"com.jonny.supermona.", // Mona
		"com.jonny.mona.", // Mona Classic
		"com.burbn.barcelona." // Threads
	]

	init(title: String?) {
		self.title = title
	}

	func activityViewControllerPlaceholderItem(_ activityViewController: UIActivityViewController) -> Any {
		return title as Any
	}

	func activityViewController(_ activityViewController: UIActivityViewController, itemForActivityType activityType: UIActivity.ActivityType?) -> Any? {
		guard let activityType, let title, Self.shouldShareTitle(with: activityType) else {
			return NSNull()
		}
		return title
	}

	private static func shouldShareTitle(with activityType: UIActivity.ActivityType) -> Bool {
		let identifier = activityType.rawValue
		return activityTypes.contains(identifier) || activityTypePrefixes.contains { identifier.hasPrefix($0) }
	}

}
