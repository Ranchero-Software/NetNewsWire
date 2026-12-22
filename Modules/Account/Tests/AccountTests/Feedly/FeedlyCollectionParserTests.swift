//
//  FeedlyCollectionParserTests.swift
//  AccountTests
//
//  Created by Kiel Gillard on 29/1/20.
//  Copyright © 2020 Ranchero Software, LLC. All rights reserved.
//

import Testing
@testable import Account

@MainActor struct FeedlyCollectionParserTests {

	@Test func parsing() {
		let collection = FeedlyCollection(feeds: [], label: "Test Collection", id: "test/collection/1")
		let parser = FeedlyCollectionParser(collection: collection)
		#expect(parser.folderName == collection.label)
		#expect(parser.externalID == collection.id)
	}

	@Test func sanitization() {
		let name = "Test Collection"
		let collection = FeedlyCollection(feeds: [], label: "<div style=\"direction:rtl;text-align:right\">\(name)</div>", id: "test/collection/1")
		let parser = FeedlyCollectionParser(collection: collection)
		#expect(parser.folderName == name)
		#expect(parser.externalID == collection.id)
	}
}
