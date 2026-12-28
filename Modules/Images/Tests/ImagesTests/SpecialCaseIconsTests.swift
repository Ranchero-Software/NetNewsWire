//
//  SpecialCaseIconsTests.swift
//  ImagesTests
//
//  Created by Brent Simmons on 12/28/26.
//

import Testing
import RSWeb
@testable import Images

@Suite struct SpecialCaseIconsTests {

	// Glenn Fleishman’s avatar URL from the Six Colors feed on 2026-12-28.
	@Test func sixColorsAvatarIsRequestedWithoutPlaceholder() {
		let avatarURL = "https://secure.gravatar.com/avatar/4f23f28338132a8b4a3691f85d7e16c5bd78dca354493a55143e0f18f02c7263?s=512&d=mm&r=g"
		let expected = "https://secure.gravatar.com/avatar/4f23f28338132a8b4a3691f85d7e16c5bd78dca354493a55143e0f18f02c7263?s=512&d=404&r=g"
		#expect(SpecialCase.avatarDownloadURL(avatarURL, feedURL: "https://sixcolors.com/?feed=json") == expected)
	}

	@Test func wiredFeedUsesLargeIcon() {
		#expect(SpecialCase.feedIconURL(feedURL: "https://www.wired.com/feed/rss") == "https://www.wired.com/apple-touch-icon.png")
	}
}
