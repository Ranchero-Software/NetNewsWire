//
//  SharingTests.swift
//  NetNewsWireTests
//
//  Created by Mathijs Bernson on 23/08/2019.
//  Copyright © 2019 Ranchero Software. All rights reserved.
//

import AppKit
import Articles
import Testing

@testable import NetNewsWire

@MainActor struct SharingTests {

	@Test func sharingSubject() {
		let sharingServiceDelegate = SharingServiceDelegate(nil)
		let sharingService = NSSharingService(title: "Chirpy", image: NSImage(size: NSSize.zero), alternateImage: nil, handler: {})

		sharingService.delegate = sharingServiceDelegate
		sharingService.perform(withItems: [
			ArticlePasteboardWriter(article: article(titled: "Immunization"))
		])

		#expect(sharingService.subject == "Immunization")
	}

	@Test func sharingSubjectMultipleArticles() {
		let sharingServiceDelegate = SharingServiceDelegate(nil)
		let sharingService = NSSharingService(title: "Chirpy", image: NSImage(size: NSSize.zero), alternateImage: nil, handler: {})

		sharingService.delegate = sharingServiceDelegate
		sharingService.perform(withItems: [
			ArticlePasteboardWriter(article: article(titled: "NetNewsWire Status: Almost Beta")),
			ArticlePasteboardWriter(article: article(titled: "No Algorithms Follow-Up"))
		])

		#expect(sharingService.subject == "NetNewsWire Status: Almost Beta, No Algorithms Follow-Up")
	}
}

// MARK: - Helpers

private extension SharingTests {

	func article(titled title: String) -> Article {
		let articleID = randomID()
		return Article(accountID: randomID(), articleID: articleID, feedID: randomID(), uniqueID: randomID(), title: title, contentHTML: nil, contentText: nil, markdown: nil, url: nil, externalURL: nil, summary: nil, imageURL: nil, thumbnailURL: nil, datePublished: nil, dateModified: nil, authors: nil, attachments: nil, status: ArticleStatus(articleID: articleID, read: true, dateArrived: Date()))
	}

	func randomID() -> String {
		UUID().uuidString
	}
}
