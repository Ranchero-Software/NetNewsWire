//
//  FaviconGeneratorTests.swift
//  ImagesTests
//
//  Created by Brent Simmons on 12/18/26.
//

import Testing
@testable import Images

@MainActor @Suite struct FaviconGeneratorTests {

	@Test func characterIsFirstLetterOrNumberInName() {
		#expect(FaviconGenerator.character(for: "inessential") == "I")
		#expect(FaviconGenerator.character(for: "#rss") == "R")
		#expect(FaviconGenerator.character(for: "99% Invisible") == "9")
		#expect(FaviconGenerator.character(for: "★") == "★")
	}

	@Test func leadingTheIsSkipped() {
		#expect(FaviconGenerator.character(for: "The Verge") == "V")
		#expect(FaviconGenerator.character(for: "The") == "T")
		#expect(FaviconGenerator.character(for: "Theory") == "T")
	}
}
