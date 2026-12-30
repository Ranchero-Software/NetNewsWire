//
//  FeedValidatorTests.swift
//  NetNewsWireTests
//
//  Created by Brent Simmons on 12/30/26.
//

import Foundation
import RSParser
import Testing

@testable import NetNewsWire

@MainActor struct FeedValidatorTests {

	@Test func validatorURL() {
		let rssValidatorURL = FeedValidator.validatorURL(feedURL: "https://example.com/feed?tag=a+b&format=rss", feedType: .rss)
		#expect(rssValidatorURL?.absoluteString == "https://www.rssboard.org/rss-validator/check.cgi?url=https%3A%2F%2Fexample%2Ecom%2Ffeed%3Ftag%3Da%2Bb%26format%3Drss")

		let jsonFeedValidatorURL = FeedValidator.validatorURL(feedURL: "https://www.jsonfeed.org/feed.json", feedType: .jsonFeed)
		#expect(jsonFeedValidatorURL?.absoluteString == "https://validator.jsonfeed.org/?url=https%3A%2F%2Fwww%2Ejsonfeed%2Eorg%2Ffeed%2Ejson")
	}
}
