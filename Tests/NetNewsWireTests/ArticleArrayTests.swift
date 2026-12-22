//
//  ArticleArrayTests.swift
//  NetNewsWire
//
//  Created by Brent Simmons on 12/20/26.
//

import Articles
import Foundation
import Testing

@testable import NetNewsWire

@MainActor struct ArticleArrayTests {

	@Test func nextArticleAfterRemovedSelection() {
		let articles = ["1", "2", "3", "4", "5"].map { makeArticle(articleID: $0) }
		let removedKeys = [articles[2]].articleIdentityKeys()

		// Below the removed article, skipping others that were removed too
		#expect(articles.nextArticle(afterRemoved: removedKeys, in: [articles[0], articles[4]]) == articles[4])
		// Nothing left below, so the closest above
		#expect(articles.nextArticle(afterRemoved: removedKeys, in: [articles[0], articles[1]]) == articles[1])
		// The selected article wasn’t removed
		#expect(articles.nextArticle(afterRemoved: removedKeys, in: [articles[2], articles[4]]) == nil)
		#expect(articles.nextArticle(afterRemoved: removedKeys, in: []) == nil)
	}
}

// MARK: - Helpers

@MainActor private func makeArticle(articleID: String) -> Article {
	Article(accountID: "test-account",
			articleID: articleID,
			feedID: "feed",
			uniqueID: articleID,
			title: nil,
			contentHTML: nil,
			contentText: nil,
			markdown: nil,
			url: nil,
			externalURL: nil,
			summary: nil,
			imageURL: nil,
			thumbnailURL: nil,
			datePublished: nil,
			dateModified: nil,
			authors: nil,
			attachments: nil,
			status: ArticleStatus(articleID: articleID, read: false, starred: false, dateArrived: Date()))
}
