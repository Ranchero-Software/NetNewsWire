//
//  FeedValidator.swift
//  NetNewsWire
//
//  Created by Brent Simmons on 12/30/26.
//

import Foundation
import RSParser
import RSWeb

/// Finds the web page that validates a given feed.
@MainActor struct FeedValidator {

	private static let rssValidatorPrefix = "https://www.rssboard.org/rss-validator/check.cgi?url="
	private static let jsonFeedValidatorPrefix = "https://validator.jsonfeed.org/?url="
	private static let downloadTimeout: TimeInterval = 10

	/// Detected feed types, keyed by feed URL.
	private static var feedTypes = [String: FeedType]()

	/// Downloads the feed, if its type isn’t already known, to choose the right validator.
	static func validatorURL(feedURL: String) async -> URL? {
		let feedType = await fetchFeedType(feedURL: feedURL)
		return validatorURL(feedURL: feedURL, feedType: feedType)
	}

	/// The RSS validator also handles Atom. It’s used for unknown types too, since its page reports what’s wrong.
	static func validatorURL(feedURL: String, feedType: FeedType) -> URL? {
		guard let encodedFeedURL = feedURL.addingPercentEncoding(withAllowedCharacters: .alphanumerics) else {
			return nil
		}
		let prefix = feedType == .jsonFeed ? jsonFeedValidatorPrefix : rssValidatorPrefix
		return URL(string: prefix + encodedFeedURL)
	}
}

private extension FeedValidator {

	static func fetchFeedType(feedURL: String) async -> FeedType {
		if let cachedFeedType = feedTypes[feedURL] {
			return cachedFeedType
		}

		guard let url = URL(string: feedURL) else {
			return .unknown
		}
		let urlRequest = URLRequest(url: url, timeoutInterval: downloadTimeout)
		guard let downloadResponse = try? await Downloader.shared.download(urlRequest),
			  let data = downloadResponse.data,
			  let response = downloadResponse.response, response.statusIsOK else {
			return .unknown
		}

		let detectedFeedType = feedType(ParserData(url: feedURL, data: data))
		switch detectedFeedType {
		case .rss, .atom, .jsonFeed, .rssInJSON:
			feedTypes[feedURL] = detectedFeedType
		case .unknown, .notAFeed:
			break
		}
		return detectedFeedType
	}
}
