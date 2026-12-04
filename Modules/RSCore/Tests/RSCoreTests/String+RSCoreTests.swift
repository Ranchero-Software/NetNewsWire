//
//  String+RSCore.swift
//  RSCoreTests
//
//  Created by Nate Weaver on 2020-01-14.
//  Copyright © 2020 Ranchero Software, LLC. All rights reserved.
//

import Testing
@testable import RSCore

struct StringRSCoreTests {

	@Test(arguments: [
		("   lots\t\tof   random\n\nwhitespace\r\n", "lots\t\tof   random\n\nwhitespace"),
		("\tfoo\n\n\t\r\t", "foo"),
		("\t\n\n\t\r\t", ""),
		("\t", ""),
		("", ""),
		("\nfoo\n", "foo"),
		("\nfoo", "foo"),
		("foo\n", "foo"),
		("fo\n\n\n\n\n\no\n", "fo\n\n\n\n\n\no")
	])
	func trimmingWhitespace(input: String, expected: String) {
		#expect(input.trimmingWhitespace == expected)
	}

	@Test func strippingPrefix() {
		let str = "foobar"
		let expected = "bar"

		#expect(str.stripping(prefix: "foo", caseSensitive: true) == expected)
		#expect(str.stripping(prefix: "FOO") == expected)
		#expect(str.stripping(prefix: "FOO", caseSensitive: true) == str)

		let s2 = "foofoobar"
		let expected2 = "foobar"
		#expect(s2.stripping(prefix: "foo", caseSensitive: true) == expected2)
		#expect(s2.stripping(prefix: "FOO") == expected2)
		#expect(s2.stripping(prefix: "FOO", caseSensitive: true) == s2)

		let s3 = "barfoo"
		let expected3 = "barfoo"
		#expect(s3.stripping(prefix: "foo", caseSensitive: true) == expected3)
		#expect(s3.stripping(prefix: "FOO") == expected3)
		#expect(s3.stripping(prefix: "FOO", caseSensitive: true) == expected3)
	}

	@Test func strippingSuffix() {
		let s = "foobar"
		let expected = "foo"
		#expect(s.stripping(suffix: "bar", caseSensitive: true) == expected)
		#expect(s.stripping(suffix: "BAR") == expected)
		#expect(s.stripping(suffix: "BAR", caseSensitive: true) == s)

		let s2 = "foobarbar"
		let expected2 = "foobar"
		#expect(s2.stripping(suffix: "bar", caseSensitive: true) == expected2)
		#expect(s2.stripping(suffix: "BAR") == expected2)
		#expect(s2.stripping(suffix: "BAR", caseSensitive: true) == s2)

		let s3 = "foobar"
		let expected3 = "foobar"
		#expect(s3.stripping(suffix: "foo", caseSensitive: true) == expected3)
		#expect(s3.stripping(suffix: "FOO") == expected3)
		#expect(s3.stripping(suffix: "FOO", caseSensitive: true) == expected3)
	}

	@Test func escapingSpecialXMLCharacters() {
		let str = #"<foo attr="value">bar&baz</foo>"#
		let expected = "&lt;foo attr=&quot;value&quot;&gt;bar&amp;baz&lt;/foo&gt;"
		#expect(str.escapingSpecialXMLCharacters == expected)
	}

	@Test func escapingSpecialXMLCharactersEscapesApostrophe() {
		let str = "it's a 'test'"
		#expect(str.escapingSpecialXMLCharacters == "it&apos;s a &apos;test&apos;")
	}

	@Test func escapingSpecialXMLCharactersDropsInvalidControlCharacters() {
		let str = "a\u{0}b\u{1}c\u{1F}d"
		#expect(str.escapingSpecialXMLCharacters == "abcd")
	}

	@Test func escapingSpecialXMLCharactersKeepsTabNewlineAndCarriageReturn() {
		let str = "a\tb\nc\rd"
		#expect(str.escapingSpecialXMLCharacters == "a\tb\nc\rd")
	}

	@Test func escapingSpecialXMLCharactersLeavesUnicodeIntact() {
		let str = "café — 🎉"
		#expect(str.escapingSpecialXMLCharacters == "café — 🎉")
	}

	@Test func strippingHTTPOrHTTPSScheme() {
		let http = "http://ranchero.com/"
		let expected = "ranchero.com/"
		#expect(http.strippingHTTPOrHTTPSScheme == expected)

		let https = "https://ranchero.com/"
		#expect(https.strippingHTTPOrHTTPSScheme == expected)

		let noreplacement = "example://ranchero.com/"
		#expect(noreplacement.strippingHTTPOrHTTPSScheme == noreplacement)
	}

	@Test(arguments: [
		("feeds:daringfireball.net", "https://daringfireball.net/"),
		("feeds:https://daringfireball.net/", "https://daringfireball.net/"),
		("feeds://https://daringfireball.net/", "https://daringfireball.net/"),
		("feed:daringfireball.net", "http://daringfireball.net/"),
		("feed:https://daringfireball.net/", "https://daringfireball.net/"),
		("feed://https://daringfireball.net/", "https://daringfireball.net/"),
		("https://daringfireball.net/", "https://daringfireball.net/"),
		("http://daringfireball.net/", "http://daringfireball.net/")
	])
	func normalizedURL(input: String, expected: String) {
		#expect(input.normalizedURL == expected)
	}
}
