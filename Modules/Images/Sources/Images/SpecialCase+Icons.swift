//
//  SpecialCase+Icons.swift
//  Images
//
//  Created by Brent Simmons on 11/3/26.
//

import Foundation
import RSWeb

extension SpecialCase {
	/// Matched anywhere in the feed URL or home page URL. A match means neither the feed icon nor the home page icon is used.
	static let hostNamesWithoutFeedOrHomePageIcons = ["macsparky.com", "xkcd.com", SpecialCase.rachelByTheBayHostName, SpecialCase.openRSSOrgHostName]

	private static let wiredHostName = "wired.com"

	/// An icon to use instead of the one the feed or its home page specifies.
	/// Wired’s home page specifies only a 16 x 16 favicon.
	static func feedIconURL(feedURL: String) -> String? {
		guard urlStringMatchesDomain(feedURL, [wiredHostName]) else {
			return nil
		}
		return "https://www.wired.com/apple-touch-icon.png"
	}

	private static let feedDomainsWithPlaceholderAvatars = ["sixcolors.com"]

	/// Six Colors asks Gravatar for a generic silhouette (`d=mm`) when an author has no avatar.
	/// With `d=404` the download fails instead, and the feed’s icon is shown.
	static func avatarDownloadURL(_ avatarURL: String, feedURL: String?) -> String {
		guard let feedURL, urlStringMatchesDomain(feedURL, feedDomainsWithPlaceholderAvatars) else {
			return avatarURL
		}
		return avatarURL.replacingOccurrences(of: "d=mm", with: "d=404")
	}
}
