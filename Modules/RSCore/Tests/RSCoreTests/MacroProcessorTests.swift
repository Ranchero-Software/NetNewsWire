//
//  MacroProcessorTests.swift
//  RSCoreTests
//
//  Created by Nate Weaver on 2020-01-01.
//  Copyright © 2020 Ranchero Software, LLC. All rights reserved.
//

import Testing
@testable import RSCore

struct MacroProcessorTests {
	let substitutions = ["one": "1", "two": "2"]

	@Test func macroProcessor() throws {
		var template = "foo [[one]] bar [[two]] baz"
		var expected = "foo 1 bar 2 baz"
		var result = try MacroProcessor.renderedText(withTemplate: template, substitutions: substitutions)
		#expect(result == expected)

		template = "[[one]] foo [[two]] bar"
		expected = "1 foo 2 bar"
		result = try MacroProcessor.renderedText(withTemplate: template, substitutions: substitutions)
		#expect(result == expected)

		template = "foo [[one]] bar [[two]]"
		expected = "foo 1 bar 2"
		result = try MacroProcessor.renderedText(withTemplate: template, substitutions: substitutions)
		#expect(result == expected)

		// Nonexistent key
		template = "foo [[nonexistent]] bar"
		expected = template
		result = try MacroProcessor.renderedText(withTemplate: template, substitutions: substitutions)
		#expect(result == expected)

		// Equal delimiters
		template = "foo |one| bar |two| baz"
		expected = "foo 1 bar 2 baz"
		result = try MacroProcessor.renderedText(withTemplate: template, substitutions: substitutions, macroStart: "|", macroEnd: "|")
		#expect(result == expected)
	}

	@Test func emptyDelimiters() {
		let template = "foo bar"

		#expect(throws: (any Error).self) {
			try MacroProcessor.renderedText(withTemplate: template, substitutions: substitutions, macroStart: "")
		}

		#expect(throws: (any Error).self) {
			try MacroProcessor.renderedText(withTemplate: template, substitutions: substitutions, macroEnd: "")
		}
	}

	// Macro replacement shouldn't be recursive
	@Test func macroInSubstitutions() throws {
		let substitutions = ["one": "[[two]]", "two": "2"]
		let template = "foo [[one]] bar"
		let expected = "foo [[two]] bar"
		let result = try MacroProcessor.renderedText(withTemplate: template, substitutions: substitutions)
		#expect(result == expected)
	}
}
