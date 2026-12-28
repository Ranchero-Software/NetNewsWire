//
//  TransparentIconImageTests.swift
//  ImagesTests
//
//  Created by Brent Simmons on 12/28/26.
//

import Foundation
import Testing
@testable import Images

@Suite struct TransparentIconImageTests {

	// The favicon for Charlie’s Diary (antipope.org) on 2026-12-28. Its transparency mask is cut short.
	@Test func faviconThatDecodesAsFullyTransparentIsNotUsed() async throws {
		let favicon = try #require(Data(base64Encoded: "AAABAAEAEBAQAAAAAAAIAQAAFgAAACgAAAAQAAAAIAAAAAEABAAAAAAAoAAAAAAAAAAAAAAAAAAAAAAAAAD///8A///3AOfv7wApvd4Azs7WAGu9zgAplMYArbW1AABrlACMjIwAUnN7AFpSUgAQMTkAMSkhABAICAAAAAAAAAR1lCKVcAAAVmaN3YZlQAIzM2JLgzNQADM2sABWM0AAJTogAFzJAAAHwgIgLfkgAALUAgAN+QAAAJkgIE3kAAAALUICrrAAAAAHciLdIAAAAACmOecAAAAAAJY80gAAAAAAuqvSAAAAAAC+zbAAAAAAAK/9cAAAAAAACZQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA="))
		#expect(await IconImage.decodedIconImage(favicon) == nil)
	}
}
