//
//  ArticleExtractor.swift
//  ArticleExtractor
//
//  Created by Maurice Parker on 9/18/19.
//  Copyright © 2019 Ranchero Software. All rights reserved.
//

import Foundation
import RSCore
import RSWeb
import ActivityLog
import ErrorLog
import Secrets

public enum ArticleExtractorState: Sendable {
    case ready
    case processing
    case failedToParse
    case complete
	case cancelled
}

public enum ArticleExtractorError: LocalizedError {
	case noContent
	/// The extraction service’s `messages` text, such as “Cannot extract this URL.”
	case serverMessage(String, httpError: WebserviceError?)

	public var errorDescription: String? {
		switch self {
		case .noContent:
			"No article content found"
		case .serverMessage(let message, let httpError?):
			"\(httpError.localizedDescription) — \(message)"
		case .serverMessage(let message, nil):
			message
		}
	}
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
	private var extractionTask: Task<Void, Never>?
	private var activityID: Int?

	private static let errorLogSourceID = 103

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

		let activityID = ActivityLog.shared.createActivity(owner: .articleExtractor, kind: .extractArticle(articleURL: articleLink))
		ActivityLog.shared.didStart(id: activityID)
		self.activityID = activityID

		extractionTask = Task {
			do {
				let (data, response) = try await URLSession.shared.data(from: url)
				guard state != .cancelled else {
					return
				}
				guard response.statusIsOK else {
					let httpError = WebserviceError.httpError(status: response.forcedStatusCode, responseBody: URLSession.responseBodyForError(data))
					if let serverMessage = Self.serverMessage(in: data) {
						throw ArticleExtractorError.serverMessage(serverMessage, httpError: httpError)
					}
					throw httpError
				}

				let decoder = JSONDecoder()
				decoder.dateDecodingStrategy = .iso8601
				let extractedArticle = try decoder.decode(ExtractedArticle.self, from: data)
				article = extractedArticle
				guard extractedArticle.content != nil else {
					if let serverMessage = Self.serverMessage(in: data) {
						throw ArticleExtractorError.serverMessage(serverMessage, httpError: nil)
					}
					throw ArticleExtractorError.noContent
				}

				state = .complete
				ActivityLog.shared.didComplete(id: activityID, message: ActivityLog.dataSizeMessage(data))
				delegate.articleExtractionDidComplete(extractedArticle: extractedArticle)
			} catch {
				guard state != .cancelled else {
					return
				}
				state = .failedToParse
				ActivityLog.shared.didFail(id: activityID, error: error)
				postErrorLogNotification(error)
				delegate.articleExtractionDidFail(with: error)
			}
		}
	}

	public func cancel() {
		if state == .processing, let activityID {
			ActivityLog.shared.didFail(id: activityID, error: CocoaError(.userCancelled))
		}
		state = .cancelled
		extractionTask?.cancel()
	}

	/// Base64URL encoding, as required by Feedbin’s `base64_url` parameter.
	// TODO: When the deployment target reaches macOS/iOS 26.4, use `base64EncodedString(options: .base64URLAlphabet)`.
	static func base64URLEncodedString(_ string: String) -> String? {
		string.data(using: .utf8)?.base64EncodedString()
			.replacingOccurrences(of: "+", with: "-")
			.replacingOccurrences(of: "/", with: "_")
	}
}

private struct ServerErrorResponse: Decodable {
	let messages: String
}

private extension ArticleExtractor {

	/// The `messages` text from an extraction service error response.
	static func serverMessage(in data: Data) -> String? {
		try? JSONDecoder().decode(ServerErrorResponse.self, from: data).messages
	}

	func postErrorLogNotification(_ error: Error, fileName: String = #fileID, functionName: String = #function, lineNumber: Int = #line) {
		let userInfo = ErrorLogUserInfoKey.userInfo(sourceName: "Reader View", sourceID: Self.errorLogSourceID, operation: "Extracting article: \(articleLink)", errorMessage: Self.errorLogMessage(error), fileName: fileName, functionName: functionName, lineNumber: lineNumber)
		NotificationCenter.default.post(name: .appDidEncounterError, object: self, userInfo: userInfo)
	}

	/// HTTP failures show the status and response body, which includes any server message.
	static func errorLogMessage(_ error: Error) -> String {
		var errorToLog = error
		if case ArticleExtractorError.serverMessage(_, let httpError?) = error {
			errorToLog = httpError
		}
		return errorToLog.localizedDescription + (WebserviceError.serverResponseSuffix(for: errorToLog) ?? "")
	}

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
