//
//  RSImageDecodedSizeTests.swift
//  RSCoreTests
//
//  Created by Brent Simmons on 12/28/26.
//

import Foundation
import ImageIO
import Testing
import UniformTypeIdentifiers
@testable import RSCore

@Suite struct RSImageDecodedSizeTests {

	// Same dimensions and resolution as the Rubenerd feed’s icon on 2026-12-28.
	@Test func highResolutionTagDoesNotShrinkImage() throws {
		let data = try pngData(dimension: 72, dotsPerInch: 288)
		let image = try #require(RSImage.decodedImage(data: data))
		#expect(image.size == CGSize(width: 72, height: 72))
	}
}

private extension RSImageDecodedSizeTests {

	func pngData(dimension: Int, dotsPerInch: Int) throws -> Data {
		let bitmapInfo = CGImageAlphaInfo.premultipliedLast.rawValue
		let context = try #require(CGContext(data: nil, width: dimension, height: dimension, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: bitmapInfo))
		context.fill(CGRect(x: 0, y: 0, width: dimension, height: dimension))
		let cgImage = try #require(context.makeImage())

		let data = NSMutableData()
		let destination = try #require(CGImageDestinationCreateWithData(data, UTType.png.identifier as CFString, 1, nil))
		let properties = [kCGImagePropertyDPIWidth: dotsPerInch, kCGImagePropertyDPIHeight: dotsPerInch] as CFDictionary
		CGImageDestinationAddImage(destination, cgImage, properties)
		#expect(CGImageDestinationFinalize(destination))
		return data as Data
	}
}
