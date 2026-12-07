//
//  ArticleIdentityKey.swift
//  Articles
//
//  Created by Brent Simmons on 12/7/26.
//

import Foundation

/// Identifies an article across accounts. Two accounts can have articles with the same articleID — the same feed in On My Mac and iCloud, for instance.
public struct ArticleIdentityKey: Hashable, Sendable {
	public let accountID: String
	public let articleID: String

	public init(accountID: String, articleID: String) {
		self.accountID = accountID
		self.articleID = articleID
	}

	public init(_ article: Article) {
		self.accountID = article.accountID
		self.articleID = article.articleID
	}
}

public extension Sequence where Element == Article {

	func articleIdentityKeys() -> Set<ArticleIdentityKey> {
		Set(map { ArticleIdentityKey($0) })
	}
}
