//
//  ArticleExtractor.swift
//  ArticleExtractor
//
//  Created by Maurice Parker on 9/18/19.
//  Copyright © 2019 Ranchero Software. All rights reserved.
//

import Foundation
import RSCore
import Secrets

public enum ArticleExtractorState: Sendable {
    case ready
    case processing
    case failedToParse
    case complete
	case cancelled
}

@MainActor public protocol ArticleExtractorDelegate {
	func articleExtractionDidFail(with: Error)
	func articleExtractionDidComplete(extractedArticle: ExtractedArticle)
}

@MainActor public final class ArticleExtractor {
	public let articleLink: String
	public private(set) var article: ExtractedArticle?
	public private(set) var state = ArticleExtractorState.ready

	private let delegate: ArticleExtractorDelegate
    private let url: URL
	private var dataTask: URLSessionDataTask?

	public init?(_ articleLink: String, delegate: ArticleExtractorDelegate) {
		self.articleLink = articleLink
		self.delegate = delegate

		let clientURL = "https://extract.feedbin.com/parser"
		let username = SecretKey.mercuryClientID
		let articleLinkToUse = ArticleExtractor.specialCaseExtractionLink(for: articleLink) ?? articleLink
		let signature = articleLinkToUse.hmacUsingSHA1(key: SecretKey.mercuryClientSecret)

		if let base64URL = ArticleExtractor.base64URLEncodedString(articleLinkToUse) {
			let fullURL = "\(clientURL)/\(username)/\(signature)?base64_url=\(base64URL)"
			if let url = URL(string: fullURL) {
				self.url = url
				return
			}
		}

		return nil
    }

	public func process() {

        state = .processing

		dataTask = URLSession.shared.dataTask(with: url) { [weak self] data, _, error in
			Task { @MainActor in
				guard let self else {
					return
				}
				guard self.state != .cancelled else {
					return
				}

				if let error = error {
					self.state = .failedToParse
					DispatchQueue.main.async {
						self.delegate.articleExtractionDidFail(with: error)
					}
					return
				}

				guard let data = data else {
					self.state = .failedToParse
					DispatchQueue.main.async {
						self.delegate.articleExtractionDidFail(with: URLError(.cannotDecodeContentData))
					}
					return
				}

				do {
					let decoder = JSONDecoder()
					decoder.dateDecodingStrategy = .iso8601
					let decodedArticle = try decoder.decode(ExtractedArticle.self, from: data)

					Task { @MainActor in
						self.article = decodedArticle
						if decodedArticle.content == nil {
							self.state = .failedToParse
							self.delegate.articleExtractionDidFail(with: URLError(.cannotDecodeContentData))
						} else {
							self.state = .complete
							self.delegate.articleExtractionDidComplete(extractedArticle: decodedArticle)
						}
					}
				} catch {
					self.state = .failedToParse
					Task { @MainActor in
						self.delegate.articleExtractionDidFail(with: error)
					}
				}
			}
		}

        dataTask!.resume()
    }

	public func cancel() {
		state = .cancelled
		dataTask?.cancel()
	}

	/// Base64URL encoding, as required by Feedbin’s `base64_url` parameter.
	// TODO: When the deployment target reaches macOS/iOS 26.4, use `base64EncodedString(options: .base64URLAlphabet)`.
	static func base64URLEncodedString(_ string: String) -> String? {
		string.data(using: .utf8)?.base64EncodedString()
			.replacingOccurrences(of: "+", with: "-")
			.replacingOccurrences(of: "/", with: "_")
	}
}

private extension ArticleExtractor {

	/// Returns a URL string optimized for extraction, applying site-specific transformations where needed.
	static func specialCaseExtractionLink(for articleLink: String) -> String? {
		guard let url = URL(string: articleLink),
			  let host = url.host()?.lowercased() else {
			return nil
		}

		// Naver Blog desktop URLs use a JavaScript-heavy SPA that extractors can't parse.
		// The mobile site (m.blog.naver.com) renders as static HTML and works correctly.
		if host == "blog.naver.com" {
			var components = URLComponents(url: url, resolvingAgainstBaseURL: false)
			components?.host = "m.blog.naver.com"
			components?.query = nil
			if let mobileURL = components?.url {
				return mobileURL.absoluteString
			}
		}

		return nil
	}
}
