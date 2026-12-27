//
//  MainTimelineCellData.swift
//  NetNewsWire
//
//  Created by Brent Simmons on 2/6/16.
//  Copyright © 2016 Ranchero Software, LLC. All rights reserved.
//

import UIKit
import Articles
import Images

@MainActor struct MainTimelineCellData {

	private static let noText = NSLocalizedString("(No Text)", comment: "No Text")
	static let fullTitleMaximumNumberOfLines = 12
	static let firstSentenceMaximumNumberOfLines = 2

	let accountID: String
	let articleID: String
	let title: String // The first sentence of the summary when the article has no title
	let attributedTitle: NSAttributedString
	let titleIsFirstSentence: Bool
	let summary: String
	let dateString: String
	let feedName: String
	let byline: String
	let showFeedName: ShowFeedName
	let iconImage: IconImage? // feed icon, user avatar, or favicon
	let showIcon: Bool // Make space even when icon is nil
	let read: Bool
	let starred: Bool
	let numberOfLines: Int // Shared by the title and summary, or the title alone with showsFullTitles
	let iconSize: IconSize
	let thumbnail: UIImage?
	let showThumbnail: Bool // Make space even when thumbnail is nil
	let thumbnailsDisplay: TimelineThumbnailsDisplay
	let fadesReadArticles: Bool
	let feedNameAndDateAboveTitle: Bool
	let showsFullTitles: Bool

	/// With `showsFullTitles`, the title gets up to `fullTitleMaximumNumberOfLines` lines and there’s no summary.
	/// When the title is the first sentence of the summary, it gets up to `firstSentenceMaximumNumberOfLines` lines.
	init(article: Article, showFeedName: ShowFeedName, feedName: String?, byline: String?, iconImage: IconImage?, showIcon: Bool, numberOfLines: Int, iconSize: IconSize, thumbnail: UIImage?, showThumbnail: Bool, thumbnailsDisplay: TimelineThumbnailsDisplay, fadesReadArticles: Bool, feedNameAndDateAboveTitle: Bool, showsFullTitles: Bool) {

		self.accountID = article.accountID
		self.articleID = article.articleID

		let articleTitle = ArticleStringFormatter.shared.truncatedTitle(article)
		let (firstSentence, remainder) = articleTitle.isEmpty ? ArticleStringFormatter.shared.summarySplitAfterFirstSentence(article) : ("", "")
		if firstSentence.isEmpty {
			self.title = articleTitle
			self.attributedTitle = ArticleStringFormatter.shared.attributedTruncatedTitle(article)
			self.titleIsFirstSentence = false
			self.summary = articleTitle.isEmpty ? Self.noText : ArticleStringFormatter.shared.truncatedSummary(article)
		} else {
			self.title = firstSentence
			// Needs a font for applyingBaseFont to replace.
			self.attributedTitle = NSAttributedString(string: firstSentence, attributes: [.font: UIFont.systemFont(ofSize: UIFont.systemFontSize)])
			self.titleIsFirstSentence = true
			self.summary = remainder
		}

		self.dateString = ArticleStringFormatter.shared.dateString(article.logicalDatePublished)

		if let feedName = feedName {
			self.feedName = ArticleStringFormatter.shared.truncatedFeedName(feedName)
		} else {
			self.feedName = ""
		}

		// Falls back to the feed name so the line is never empty.
		if let byline, !byline.isEmpty {
			self.byline = byline
		} else {
			self.byline = self.feedName
		}

		self.showFeedName = showFeedName

		self.showIcon = showIcon
		self.iconImage = iconImage

		self.read = article.status.read
		self.starred = article.status.starred
		self.numberOfLines = showsFullTitles ? Self.fullTitleMaximumNumberOfLines : numberOfLines
		self.iconSize = iconSize
		self.thumbnail = thumbnail
		self.showThumbnail = showThumbnail
		self.thumbnailsDisplay = thumbnailsDisplay
		self.fadesReadArticles = fadesReadArticles
		self.feedNameAndDateAboveTitle = feedNameAndDateAboveTitle
		self.showsFullTitles = showsFullTitles
	}

	init() { // Empty
		self.accountID = ""
		self.articleID = ""
		self.title = ""
		self.attributedTitle = NSAttributedString()
		self.titleIsFirstSentence = false
		self.summary = ""
		self.dateString = ""
		self.feedName = ""
		self.byline = ""
		self.showFeedName = .none
		self.showIcon = false
		self.iconImage = nil
		self.read = true
		self.starred = false
		self.numberOfLines = 0
		self.iconSize = .medium
		self.thumbnail = nil
		self.showThumbnail = false
		self.thumbnailsDisplay = .none
		self.fadesReadArticles = false
		self.feedNameAndDateAboveTitle = false
		self.showsFullTitles = false
	}

}
