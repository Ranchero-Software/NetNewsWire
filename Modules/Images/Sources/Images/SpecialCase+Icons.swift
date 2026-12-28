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

	/// Keys are lowercase, and are matched anywhere in the lowercased feed URL.
	private static let feedIconURLsByFeedURLSubstring = [
		"wired.com/feed/": "https://www.wired.com/apple-touch-icon.png", // Home page specifies only a 16 x 16 favicon
		"unsung.aresluna.org/": "https://unsung.aresluna.org/_unsung/favicon.png", // Home page’s og:image is wide
		"slicingupeyeballs": "https://slicingupeyeballs.com/wp-content/uploads/2018/11/418303_10150637561753818_2119158170_n.jpg", // Home page icon is a thin black drawing with a transparent background
		"intertwingly.net/blog/": "https://github.com/rubys.png", // Site has only a 16 x 16 favicon
		"simonwillison.net/": "https://github.com/simonw.png", // Site has only a 16 x 16 favicon
		"tbray.org/ongoing/": "https://github.com/timbray.png", // Feed’s logo and home page’s og:image are wide
		"markbernstein.org/": "https://markbernstein.org/apple-touch-icon.png", // Feed’s image is wide
		"developer.apple.com/news/": "https://developer.apple.com/apple-touch-icon.png", // Home page’s og:image is wide
		"verynicewebsite.net/": "https://secure.gravatar.com/avatar/73896a436c4aa3bb24f50d4076d08981026a04f97ee7a2fc7c61fe84051ca5c7?s=512&d=404", // Site has only a 16 x 16 favicon
		"guyenglish.net/": "https://files.mastodon.social/accounts/avatars/000/411/087/original/a55f30b473cee547df56c260d49e975a.png", // Home page’s og:image is wide
		"bitsplitting.org/": "https://bitsplitting.org/wp-content/uploads/2013/03/bs-artwork-14001.png", // Home page’s og:image is wide
		"feedle.world/": "https://files.mastodon.social/accounts/avatars/110/050/235/795/384/512/original/53bfd4dcf651bb24.jpeg", // Feed’s image is small text
		"boredzo.org/blog/": "https://files.mastodon.social/accounts/avatars/000/028/328/original/89550b736ba2d079.jpg", // Site has only a 16 x 16 favicon
		"daveshea.com/": "https://m.f-h.co/cosocial-ca/accounts/avatars/111/740/644/442/994/254/original/464c89d26aa0099e.jpeg", // Home page’s og:image is wide
		"vincode.io/": "https://github.com/vincode-io.png", // Site has only a 32 x 32 favicon
		"brooker.co.za/blog/": "https://fediscience.org/system/accounts/avatars/109/299/638/594/444/863/original/e2a3b0fced45b713.jpg", // Site has only a 16 x 16 favicon
		"weekendreading.net/": "https://substack-post-media.s3.amazonaws.com/public/images/94d0dad6-94cd-4133-b994-50f8f56cfc1e_513x528.jpeg", // Feed’s icon is the Substack logo
		"xkcd.com/atom.xml": "https://xkcd.com/apple-touch-icon.png", // Home page’s og:image is the latest comic
		"xkcd.com/rss.xml": "https://xkcd.com/apple-touch-icon.png"
	]

	/// An icon to use instead of the one the feed or its home page specifies.
	static func feedIconURL(feedURL: String) -> String? {
		feedIconURLsByFeedURLSubstring.first { urlStringContainSpecialCase(feedURL, [$0.key]) }?.value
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
