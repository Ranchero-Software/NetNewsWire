//
//  FeedlyEntryParserTests.swift
//  AccountTests
//
//  Created by Kiel Gillard on 29/1/20.
//  Copyright © 2020 Ranchero Software, LLC. All rights reserved.
//

import Foundation
import Testing
@testable import Account

@MainActor struct FeedlyEntryParserTests {

	@Test func parsing() throws {
		let content = FeedlyEntry.Content(content: "Test Content", direction: .leftToRight)
		let summary = FeedlyEntry.Content(content: "Test Summary", direction: .leftToRight)
		let origin = FeedlyOrigin(title: "Test Feed", streamID: "tests://feeds/1", htmlURL: nil)
		let canonicalLink = FeedlyLink(href: "tests://feeds/1/entries/1", type: "text/html")
		let tags = [
			FeedlyTag(id: "tests/tags/1", label: "Tag 1"),
			FeedlyTag(id: "tests/tags/2", label: "Tag 2")
		]
		let entry = FeedlyEntry(id: "tests/feeds/1/entries/1",
								title: "Test Entry 1",
								content: content,
								summary: summary,
								author: "Bob Alice",
								crawled: .distantPast,
								recrawled: Date(timeIntervalSinceReferenceDate: 0),
								published: nil,
								origin: origin,
								canonical: [canonicalLink],
								alternate: nil,
								unread: false,
								tags: tags,
								categories: nil,
								enclosure: nil,
								visual: nil)

		let parser = FeedlyEntryParser(entry: entry)

		#expect(parser.id == entry.id)
		#expect(parser.feedURL == origin.streamID)
		#expect(parser.externalURL == canonicalLink.href)
		#expect(parser.title == entry.title)
		#expect(parser.contentHTML == content.content)
		#expect(parser.summary == summary.content)
		#expect(parser.datePublished == .distantPast)
		#expect(parser.dateModified == Date(timeIntervalSinceReferenceDate: 0))

		let item = try #require(parser.parsedItemRepresentation)

		#expect(item.syncServiceID == entry.id)
		#expect(item.uniqueID == entry.id)

		// The following is not an error.
		// The feedURL must match the feedID for the article to be connected to its matching feed.
		#expect(item.feedURL == origin.streamID)
		#expect(item.title == entry.title)
		#expect(item.contentHTML == content.content)
		#expect(item.contentText == nil, "Is it now free of HTML characters?")
		#expect(item.summary == summary.content)
		#expect(item.datePublished == entry.crawled)
		#expect(item.dateModified == entry.recrawled)

		let expectedTags = Set(tags.compactMap { $0.label })
		#expect(item.tags == expectedTags)

		let expectedAuthors = Set([entry.author])
		let calculatedAuthors = Set(item.authors?.compactMap { $0.name } ?? [])
		#expect(calculatedAuthors == expectedAuthors)
	}

	@Test func sanitization() {
		let content = FeedlyEntry.Content(content: "<div style=\"direction:rtl;text-align:right\">Test Content</div>", direction: .rightToLeft)
		let summaryContent = "Test Summary"
		let summary = FeedlyEntry.Content(content: "<div style=\"direction:rtl;text-align:right\">\(summaryContent)</div>", direction: .rightToLeft)
		let origin = FeedlyOrigin(title: "Test Feed", streamID: "tests://feeds/1", htmlURL: nil)
		let title = "Test Entry 1"
		let entry = FeedlyEntry(id: "tests/feeds/1/entries/1",
								title: "<div style=\"direction:rtl;text-align:right\">\(title)</div>",
								content: content,
								summary: summary,
								author: nil,
								crawled: .distantPast,
								recrawled: nil,
								published: nil,
								origin: origin,
								canonical: nil,
								alternate: nil,
								unread: false,
								tags: nil,
								categories: nil,
								enclosure: nil,
								visual: nil)

		let parser = FeedlyEntryParser(entry: entry)

		// These should be sanitized
		#expect(parser.title == title)
		#expect(parser.summary == summaryContent)

		// These should not be sanitized because it is supposed to be HTML content.
		#expect(parser.contentHTML == content.content)
	}

	@Test func locatesCanonicalExternalURL() {
		let canonicalLink = FeedlyLink(href: "tests://feeds/1/entries/1", type: "text/html")
		let alternateLink = FeedlyLink(href: "tests://feeds/1/entries/alternate/1", type: "text/html")
		let entry = FeedlyEntry(id: "tests/feeds/1/entries/1",
								title: "Test Entry 1",
								content: nil,
								summary: nil,
								author: nil,
								crawled: .distantPast,
								recrawled: Date(timeIntervalSinceReferenceDate: 0),
								published: nil,
								origin: nil,
								canonical: [canonicalLink],
								alternate: [alternateLink],
								unread: false,
								tags: nil,
								categories: nil,
								enclosure: nil,
								visual: nil)

		let parser = FeedlyEntryParser(entry: entry)

		#expect(parser.externalURL == canonicalLink.href)
	}

	@Test func locatesAlternateExternalURL() {
		let canonicalLink = FeedlyLink(href: "tests://feeds/1/entries/1", type: "text/json")
		let alternateLink = FeedlyLink(href: "tests://feeds/1/entries/alternate/1", type: nil)
		let entry = FeedlyEntry(id: "tests/feeds/1/entries/1",
								title: "Test Entry 1",
								content: nil,
								summary: nil,
								author: nil,
								crawled: .distantPast,
								recrawled: Date(timeIntervalSinceReferenceDate: 0),
								published: nil,
								origin: nil,
								canonical: [canonicalLink],
								alternate: [alternateLink],
								unread: false,
								tags: nil,
								categories: nil,
								enclosure: nil,
								visual: nil)

		let parser = FeedlyEntryParser(entry: entry)

		#expect(parser.externalURL == alternateLink.href)
	}

	@Test func contentPreferredToSummary() {
		let content = FeedlyEntry.Content(content: "Test Content", direction: .leftToRight)
		let summary = FeedlyEntry.Content(content: "Test Summary", direction: .leftToRight)
		let entry = FeedlyEntry(id: "tests/feeds/1/entries/1",
								title: "Test Entry 1",
								content: content,
								summary: summary,
								author: nil,
								crawled: .distantPast,
								recrawled: Date(timeIntervalSinceReferenceDate: 0),
								published: nil,
								origin: nil,
								canonical: nil,
								alternate: nil,
								unread: false,
								tags: nil,
								categories: nil,
								enclosure: nil,
								visual: nil)

		let parser = FeedlyEntryParser(entry: entry)

		#expect(parser.contentHTML == content.content)
	}

	@Test func publishedDateUsedWhenNotAfterCrawlDate() {
		let crawled = Date(timeIntervalSinceReferenceDate: 1_000_000)
		let published = Date(timeIntervalSinceReferenceDate: 500_000)
		let entry = makeEntry(crawled: crawled, published: published)

		#expect(FeedlyEntryParser(entry: entry).datePublished == published)
	}

	@Test func futureDatedPublishedDateFallsBackToCrawlDate() {
		let crawled = Date(timeIntervalSinceReferenceDate: 1_000_000)
		let published = Date(timeIntervalSinceReferenceDate: 2_000_000)
		let entry = makeEntry(crawled: crawled, published: published)

		#expect(FeedlyEntryParser(entry: entry).datePublished == crawled)
	}

	@Test func summaryUsedAsContentWhenContentMissing() {
		let summary = FeedlyEntry.Content(content: "Test Summary", direction: .leftToRight)
		let entry = FeedlyEntry(id: "tests/feeds/1/entries/1",
								title: "Test Entry 1",
								content: nil,
								summary: summary,
								author: nil,
								crawled: .distantPast,
								recrawled: Date(timeIntervalSinceReferenceDate: 0),
								published: nil,
								origin: nil,
								canonical: nil,
								alternate: nil,
								unread: false,
								tags: nil,
								categories: nil,
								enclosure: nil,
								visual: nil)

		let parser = FeedlyEntryParser(entry: entry)

		#expect(parser.contentHTML == summary.content)
	}

	private func makeEntry(crawled: Date, published: Date?) -> FeedlyEntry {
		FeedlyEntry(id: "tests/feeds/1/entries/1",
					title: "Test Entry 1",
					content: nil,
					summary: nil,
					author: nil,
					crawled: crawled,
					recrawled: nil,
					published: published,
					origin: nil,
					canonical: nil,
					alternate: nil,
					unread: false,
					tags: nil,
					categories: nil,
					enclosure: nil,
					visual: nil)
	}
}
