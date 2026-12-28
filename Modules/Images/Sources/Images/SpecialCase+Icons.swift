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

	private static let feedIconURLsByDomain = [
		"wired.com": "https://www.wired.com/apple-touch-icon.png", // Home page specifies only a 16 x 16 favicon
		"unsung.aresluna.org": "https://unsung.aresluna.org/_unsung/favicon.png" // Home page’s og:image is wide
	]

	/// An icon to use instead of the one the feed or its home page specifies.
	static func feedIconURL(feedURL: String) -> String? {
		feedIconURLsByDomain.first { urlStringMatchesDomain(feedURL, [$0.key]) }?.value
	}

	private static let feedDomainsWithPlaceholderAvatars = ["sixcolors.com", "coreint.org"]

	/// These feeds ask Gravatar for a generic silhouette (`d=mm`) when an author has no avatar.
	/// With `d=404` the download fails instead, and the feed’s icon is shown.
	static func avatarDownloadURL(_ avatarURL: String, feedURL: String?) -> String {
		guard let feedURL, urlStringMatchesDomain(feedURL, feedDomainsWithPlaceholderAvatars) else {
			return avatarURL
		}
		return avatarURL.replacingOccurrences(of: "d=mm", with: "d=404")
	}
}
