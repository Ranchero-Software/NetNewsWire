//
//  ArticleArray.swift
//  NetNewsWire
//
//  Created by Brent Simmons on 11/1/17.
//  Copyright © 2017 Ranchero Software. All rights reserved.
//

import Foundation
import Articles

typealias ArticleArray = [Article]

@MainActor extension Array where Element == Article {

	func articleAtRow(_ row: Int) -> Article? {
		if row < 0 || row == NSNotFound || row > count - 1 {
			return nil
		}
		return self[row]
	}

	/// Matches by identity, since an article’s content may have changed in a refresh.
	func row(for article: Article) -> Int? {
		let articleKey = ArticleIdentityKey(article)
		return firstIndex { ArticleIdentityKey($0) == articleKey }
	}

	func article(matching articleSpecifier: ArticleSpecifier) -> Article? {
		first { articleSpecifier.matchesArticle($0) }
	}

	func orderedRowIndexes(fromIndex startIndex: Int, wrappingToTop wrapping: Bool) -> [Int] {
		if startIndex >= self.count {
			// Wrap around to the top if specified
			return wrapping ? [Int](0..<self.count) : []
		} else {
			// Start at the selection and wrap around to the beginning
			return [Int](startIndex..<self.count) + (wrapping ? [Int](0..<startIndex) : [])
		}
	}
	func rowOfNextUnreadArticle(_ selectedRow: Int, wrappingToTop wrapping: Bool) -> Int? {
		if isEmpty {
			return nil
		}

		for rowIndex in orderedRowIndexes(fromIndex: selectedRow + 1, wrappingToTop: wrapping) {
			let article = articleAtRow(rowIndex)!
			if !article.status.read {
				return rowIndex
			}
		}

		return nil
	}

	/// The article to select after removing the selected articles: the closest remaining one below them, or else above.
	/// Nil if any of the removed articles is still in the remaining articles.
	func nextArticle(afterRemoved removedArticleKeys: Set<ArticleIdentityKey>, in remainingArticles: ArticleArray) -> Article? {
		guard removedArticleKeys.isDisjoint(with: remainingArticles.articleIdentityKeys()), let lastRemovedRow = lastIndex(where: { removedArticleKeys.contains(ArticleIdentityKey($0)) }) else {
			return nil
		}
		let remainingArticlesByKey = Dictionary(remainingArticles.map { (ArticleIdentityKey($0), $0) }, uniquingKeysWith: { first, _ in first })
		let candidates = articlesBelow(position: lastRemovedRow) + articlesAbove(position: lastRemovedRow).reversed()
		for article in candidates {
			if let remainingArticle = remainingArticlesByKey[ArticleIdentityKey(article)] {
				return remainingArticle
			}
		}
		return nil
	}

	func articlesForIndexes(_ indexes: IndexSet) -> [Article] {
		return indexes.compactMap { (oneIndex) -> Article? in
			return articleAtRow(oneIndex)
		}
	}

	func sortedByDate(_ sortDirection: ComparisonResult, groupByFeed: Bool = false) -> ArticleArray {
		return ArticleSorter.sortedByDate(articles: self, sortDirection: sortDirection, groupByFeed: groupByFeed)
	}

	func sorted(by parameters: ArticleSortParameters) -> ArticleArray {
		ArticleSorter.sorted(articles: self, parameters: parameters)
	}

	func canMarkAllAsRead() -> Bool {
		return anyArticleIsUnread()
	}

	func anyArticlePassesTest(_ test: ((Article) -> Bool)) -> Bool {
		for article in self {
			if test(article) {
				return true
			}
		}
		return false
	}

	func anyArticleIsReadAndCanMarkUnread() -> Bool {
		return anyArticlePassesTest { $0.status.read && $0.isAvailableToMarkUnread }
	}

	func anyArticleIsUnread() -> Bool {
		return anyArticlePassesTest { !$0.status.read }
	}

	func anyArticleIsStarred() -> Bool {
		return anyArticlePassesTest { $0.status.starred }
	}

	func anyArticleIsUnstarred() -> Bool {
		return anyArticlePassesTest { !$0.status.starred }
	}

	func unreadArticles() -> [Article]? {
		let articles = self.filter { !$0.status.read }
		return articles.isEmpty ? nil : articles
	}

	func representSameArticlesInSameOrder(as otherArticles: [Article]) -> Bool {
		if self.count != otherArticles.count {
			return false
		}
		var i = 0
		for article in self {
			let otherArticle = otherArticles[i]
			if article.account != otherArticle.account || article.articleID != otherArticle.articleID {
				return false
			}
			i += 1
		}
		return true
	}

	func articlesAbove(article: Article) -> [Article] {
		guard let position = row(for: article) else {	return [] }
		return articlesAbove(position: position)
	}

	func articlesAbove(position: Int) -> [Article] {
		guard position < count else { return [] }
		let articlesAbove = self[..<position]
		return Array(articlesAbove)
	}

	func articlesBelow(article: Article) -> [Article] {
		guard let position = row(for: article) else {	return [] }
		return articlesBelow(position: position)
	}

	func articlesBelow(position: Int) -> [Article] {
		guard position < count else { return [] }
		var articlesBelow = Array(self[position...])
		guard !articlesBelow.isEmpty else {
			return []
		}
		articlesBelow.removeFirst()
		return articlesBelow
	}
}
