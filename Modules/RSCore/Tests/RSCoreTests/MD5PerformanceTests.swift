//
//  MD5PerformanceTests.swift
//  RSCoreTests
//
//  Created by Brent Simmons on 4/19/26.
//

import XCTest
@testable import RSCore

// Performance tests stay in XCTest — Swift Testing doesn't have a `measure { }` equivalent yet.

final class MD5PerformanceTests: XCTestCase {

	/// Benchmark the md5String hot path with feed-guid-sized inputs (calculated
	/// article uniqueIDs: concatenations of permalink + date, ~60–120 bytes typically).
	func testMD5HexPerformance() {
		let inputs = (0..<1000).map { i in
			"https://example.com/article/\(i)1234567890"
		}
		self.measure {
			for s in inputs {
				_ = s.md5String
			}
		}
	}

	func testMD5StringPerformance() {
		let s1 = "These are the times that try men’s souls."
		let s2 = "These are the times that men’s souls."
		let s3 = "These ar th time that try men’s souls."
		let s4 = "These are the times that try men’s."
		let s5 = "These are the that try men’s souls."
		let s6 = "These are times that try men’s souls."
		let s7 = "are the times that try men’s souls."
		let s8 = "These the times that try men’s souls."
		let s9 = "These are the times tht try men’s souls."
		let s10 = "These are the times that try men's souls."

		self.measure {
			for _ in 0..<1000 {
				_ = s1.md5String
				_ = s2.md5String
				_ = s3.md5String
				_ = s4.md5String
				_ = s5.md5String
				_ = s6.md5String
				_ = s7.md5String
				_ = s8.md5String
				_ = s9.md5String
				_ = s10.md5String
			}
		}
	}
}
