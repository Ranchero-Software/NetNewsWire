//
//  AuthorAvatarDownloader.swift
//  Images
//
//  Created by Brent Simmons on 11/26/17.
//  Copyright © 2017 Ranchero Software. All rights reserved.
//

import Foundation
import Articles
import RSCore
import RSWeb
import ActivityLog

extension Notification.Name {
	/// userInfo key: `AuthorAvatarDownloader.avatarURLKey`.
	public static let avatarDidChange = Notification.Name("AvatarDidChange")
}

@MainActor public final class AuthorAvatarDownloader {
	public static let shared = AuthorAvatarDownloader()
	public static let avatarURLKey = "avatarURL"

	private var avatarURLs = [String: String]() // download URL: author’s avatar URL, for every avatar looked up, so a changed image is posted too

	private init() {
		NotificationCenter.default.addObserver(self, selector: #selector(handleIconImageDidBecomeAvailable(_:)), name: .iconImageDidBecomeAvailable, object: IconImageDownloader.shared)
	}

	public func avatar(for author: Author, feedURL: String?) -> IconLookup {
		guard let avatarURL = author.avatarURL else {
			return .unavailable
		}
		let downloadURL = SpecialCase.avatarDownloadURL(avatarURL, feedURL: feedURL)
		avatarURLs[downloadURL] = avatarURL
		return IconImageDownloader.shared.iconImage(for: downloadURL, activityOwner: .avatarDownloader, activityKind: .downloadAvatar(avatarURL: downloadURL), activityDetail: author.name)
	}

	@objc func handleIconImageDidBecomeAvailable(_ notification: Notification) {
		guard let downloadURL = notification.userInfo?[IconImageDownloader.urlKey] as? String, let avatarURL = avatarURLs[downloadURL] else {
			return
		}
		NotificationCenter.default.post(name: .avatarDidChange, object: self, userInfo: [Self.avatarURLKey: avatarURL])
	}
}
