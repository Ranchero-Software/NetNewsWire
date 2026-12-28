//
//  CGImage+RSCore.swift
//  RSCore
//
//  Created by Brent Simmons on 11/19/25.
//

import Foundation
import CoreGraphics

public enum ImageLuminanceType: Sendable {
	case regular, bright, dark
}

public extension CGImage {

	/// True when every pixel’s alpha is 0, so drawing the image shows nothing.
	var isFullyTransparent: Bool {
		switch alphaInfo {
		case .none, .noneSkipFirst, .noneSkipLast:
			return false
		default:
			break
		}

		guard let context = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.alphaOnly.rawValue) else {
			return false
		}
		context.draw(self, in: CGRect(x: 0, y: 0, width: width, height: height))
		guard let data = context.data else {
			return false
		}

		let alphas = UnsafeRawBufferPointer(start: data, count: context.bytesPerRow * height)
		for y in 0..<height {
			let rowStart = y * context.bytesPerRow
			if alphas[rowStart..<(rowStart + width)].contains(where: { $0 != 0 }) {
				return false
			}
		}
		return true
	}

	func calculateLuminanceType() -> ImageLuminanceType? {
		// This has been rewritten with information from https://christianselig.com/2021/04/efficient-average-color/

		// First, resize the image. We do this for two reasons, 1) less pixels to deal with means faster
		// calculation and a resized image still has the "gist" of the colors, and 2) the image we're dealing
		// with may come in any of a variety of color formats (CMYK, ARGB, RGBA, etc.) which complicates things,
		// and redrawing it normalizes that into a base color format we can deal with.
		// 20x20 provides good accuracy while being 4x faster than 40x40
		let size = CGSize(width: 20, height: 20)

		let width = Int(size.width)
		let height = Int(size.height)
		let totalPixels = width * height

		let colorSpace = CGColorSpaceCreateDeviceRGB()

		// ARGB format
		let bitmapInfo: UInt32 = CGBitmapInfo.byteOrder32Little.rawValue | CGImageAlphaInfo.premultipliedFirst.rawValue

		// 8 bits for each color channel, we're doing ARGB so 32 bits (4 bytes) total, and thus if the image is n pixels wide,
		// and has 4 bytes per pixel, the total bytes per row is 4n. That gives us 2^8 = 256 color variations for each RGB channel
		// or 256 * 256 * 256 = ~16.7M color options in total. That seems like a lot, but lots of HDR movies are in 10 bit, which
		// is (2^10)^3 = 1 billion color options!
		guard let context = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4, space: colorSpace, bitmapInfo: bitmapInfo) else { return nil }

		// We only need an average, so nearest-neighbor sampling is plenty — and much faster
		// than the default interpolation when downscaling a large source image.
		context.interpolationQuality = .none

		// Draw our resized image
		context.draw(self, in: CGRect(origin: .zero, size: size))

		guard let pixelBuffer = context.data else { return nil }

		// Bind the pixel buffer's memory location to a pointer we can use/access
		let pointer = pixelBuffer.bindMemory(to: UInt32.self, capacity: width * height)

		var totalLuminance = 0.0
		var pixelsProcessed = 0

		// Process pixels one at a time (faster than SIMD for this small loop)
		for i in 0 ..< totalPixels {
			let pixel = pointer[i]

			let a = alpha(for: pixel)
			if a == 0 {
				// Transparent pixels carry no color, so skip them. Counting them
				// as black would drag a bright icon on a transparent background
				// down into the .regular (or .dark) range.
				continue
			}

			// Channels are premultiplied by alpha, so un-premultiply to recover
			// the icon's true color before measuring luminance.
			let r = Double(red(for: pixel)) * 255.0 / Double(a)
			let g = Double(green(for: pixel)) * 255.0 / Double(a)
			let b = Double(blue(for: pixel)) * 255.0 / Double(a)

			let luminance = (0.299 * r + 0.587 * g + 0.114 * b)

			totalLuminance += luminance
			pixelsProcessed += 1

			// Early exit optimization: check after processing 25% of pixels
			if pixelsProcessed == totalPixels / 4 {
				let currentAvg = totalLuminance / Double(pixelsProcessed)
				if currentAvg < 30 {
					return .dark
				} else if currentAvg > 190 {
					return .bright
				}
			}
		}

		// No visible pixels — there's nothing to draw a background behind.
		guard pixelsProcessed > 0 else {
			return .regular
		}

		let avgLuminance = totalLuminance / Double(pixelsProcessed)

		if avgLuminance < 40 {
			return .dark
		} else if avgLuminance > 180 {
			return .bright
		} else {
			return .regular
		}
	}

	@inline(__always)
	func alpha(for pixelData: UInt32) -> UInt8 {
		return UInt8((pixelData >> 24) & 255)
	}

	@inline(__always)
	func red(for pixelData: UInt32) -> UInt8 {
		return UInt8((pixelData >> 16) & 255)
	}

	@inline(__always)
	func green(for pixelData: UInt32) -> UInt8 {
		return UInt8((pixelData >> 8) & 255)
	}

	@inline(__always)
	func blue(for pixelData: UInt32) -> UInt8 {
		return UInt8((pixelData >> 0) & 255)
	}
}
