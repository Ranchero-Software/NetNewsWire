//
//  FaviconGenerator.swift
//  Images
//
//  Created by Maurice Parker on 4/29/19.
//  Copyright © 2019 Ranchero Software. All rights reserved.
//

#if os(macOS)
import AppKit
#else
import UIKit
#endif
import RSCore
import Account

/// Makes an icon for a feed without one: the first letter of its name on a tile.
/// The color and typeface are chosen by the feed’s URL, so they’re always the same for a given feed.
@MainActor public final class FaviconGenerator {
	public static let shared = FaviconGenerator()

	private var cache = [Tile: IconImage]()

	private init() {
		NotificationCenter.default.addObserver(self, selector: #selector(handleLowMemory(_:)), name: .lowMemory, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(handleAppDidGoToBackground(_:)), name: .appDidGoToBackground, object: nil)
	}

	@objc func handleLowMemory(_ notification: Notification) {
		cache.removeAll()
	}

	@objc func handleAppDidGoToBackground(_ notification: Notification) {
		cache.removeAll()
	}

	public func favicon(_ feed: Feed) -> IconImage {
		let tile = Self.tile(name: feed.nameForDisplay, feedURL: feed.url)
		if let iconImage = cache[tile] {
			return iconImage
		}

		guard let image = Self.image(for: tile) else {
			return IconImage(RSImage(), isBackgroundSuppressed: true)
		}
		let iconImage = IconImage(image, isBackgroundSuppressed: true)
		cache[tile] = iconImage
		return iconImage
	}
}

extension FaviconGenerator {

	struct Tile: Hashable {
		/// Nil when the feed’s name is blank.
		let character: String?
		let color: TileColor
		let typeface: Typeface
	}

	enum Typeface: CaseIterable {
		case sansSerif
		case serif
		case serifItalic
	}

	struct TileColor: Hashable {
		let red: Int
		let green: Int
		let blue: Int

		init(_ red: Int, _ green: Int, _ blue: Int) {
			self.red = red
			self.green = green
			self.blue = blue
		}

		var cgColor: CGColor {
			let maximumComponent: CGFloat = 255
			return CGColor(srgbRed: CGFloat(red) / maximumComponent, green: CGFloat(green) / maximumComponent, blue: CGFloat(blue) / maximumComponent, alpha: 1)
		}
	}

	static func tile(name: String, feedURL: String) -> Tile {
		let hash = hash(feedURL)
		let colorCount = UInt64(tileColors.count)
		let color = tileColors[Int(hash % colorCount)]

		// A different part of the hash, so that color doesn’t determine typeface.
		let typefaces = Typeface.allCases
		let typeface = typefaces[Int((hash / colorCount) % UInt64(typefaces.count))]

		return Tile(character: character(for: name), color: color, typeface: typeface)
	}

	/// The first letter or number, uppercased, skipping punctuation, symbols, and a leading “The”: “R” for “#rss”, “V” for “The Verge”.
	/// The first character of any kind when the name has no letters or numbers.
	static func character(for name: String) -> String? {
		// Each word starts with its first letter or number.
		let words = name.split(whereSeparator: \.isWhitespace)
			.map { $0.drop { !$0.isLetter && !$0.isNumber } }
			.filter { !$0.isEmpty }
		let startsWithThe = words.first?.lowercased() == "the"
		guard let word = startsWithThe && words.count > 1 ? words[1] : words.first else {
			return name.first { !$0.isWhitespace }.map { String($0) }
		}
		return String(word.uppercased().prefix(1))
	}

	static func image(for tile: Tile) -> RSImage? {
		#if os(macOS)
		// Several sizes, because a large bitmap has jagged edges when drawn at sidebar size.
		let size = NSSize(width: tileDimension, height: tileDimension)
		let image = NSImage(size: size)
		for dimension in smallerTileDimensions + [tileDimension] {
			guard let cgImage = cgImage(for: tile, dimension: dimension) else {
				return nil
			}
			let imageRep = NSBitmapImageRep(cgImage: cgImage)
			imageRep.size = size
			image.addRepresentation(imageRep)
		}
		return image
		#else
		guard let cgImage = cgImage(for: tile, dimension: tileDimension) else {
			return nil
		}
		return UIImage(cgImage: cgImage)
		#endif
	}
}

private extension FaviconGenerator {

	static let tileDimension = 144
	#if os(macOS)
	static let smallerTileDimensions = [16, 20, 24, 32, 40, 48, 56, 64, 80, 96]
	#endif

	// Fractions of the tile’s width.
	static let cornerRadiusFraction: CGFloat = 0.2
	static let fontSizeFraction: CGFloat = 0.62

	static let white = CGColor(srgbRed: 1, green: 1, blue: 1, alpha: 1)

	// No blue, since it would disappear into a selected row.
	static let tileColors = [
		TileColor(108, 111, 207), // Indigo
		TileColor(149, 104, 189), // Purple
		TileColor(171, 99, 156), // Plum
		TileColor(196, 94, 119), // Rose
		TileColor(202, 108, 85), // Coral
		TileColor(58, 146, 176), // Cyan
		TileColor(78, 142, 100), // Green
		TileColor(60, 142, 136), // Teal
		TileColor(109, 125, 146) // Slate
	]

	// Standard values for 64-bit FNV-1a.
	static let fnvOffsetBasis: UInt64 = 0xcbf29ce484222325
	static let fnvPrime: UInt64 = 0x100000001b3

	/// FNV-1a. Always the same for a given string, unlike `hashValue`, which differs at each launch.
	static func hash(_ string: String) -> UInt64 {
		string.utf8.reduce(fnvOffsetBasis) { ($0 ^ UInt64($1)) &* fnvPrime }
	}

	static func cgImage(for tile: Tile, dimension: Int) -> CGImage? {
		guard let colorSpace = CGColorSpace(name: CGColorSpace.sRGB), let context = CGContext(data: nil, width: dimension, height: dimension, bitsPerComponent: 8, bytesPerRow: 0, space: colorSpace, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else {
			return nil
		}
		let bounds = CGRect(x: 0, y: 0, width: dimension, height: dimension)
		let cornerRadius = bounds.width * cornerRadiusFraction
		context.addPath(CGPath(roundedRect: bounds, cornerWidth: cornerRadius, cornerHeight: cornerRadius, transform: nil))
		context.setFillColor(tile.color.cgColor)
		context.fillPath()

		if let character = tile.character {
			context.setFillColor(white)
			drawCharacter(character, typeface: tile.typeface, in: bounds, context: context)
		}
		return context.makeImage()
	}

	static func drawCharacter(_ character: String, typeface: Typeface, in bounds: CGRect, context: CGContext) {
		let font = font(typeface, size: bounds.width * fontSizeFraction)
		let useContextColor = NSAttributedString.Key(kCTForegroundColorFromContextAttributeName as String)
		let line = CTLineCreateWithAttributedString(NSAttributedString(string: character, attributes: [.font: font, useContextColor: true]))
		let characterBounds = CTLineGetBoundsWithOptions(line, .useGlyphPathBounds)

		// Capitals are centered by cap height, so that a Q’s tail doesn’t move it up.
		let isUppercase = character.first?.isUppercase ?? false
		let middleY = isUppercase ? font.capHeight / 2 : characterBounds.midY
		context.textPosition = CGPoint(x: bounds.midX - characterBounds.midX, y: bounds.midY - middleY)
		CTLineDraw(line, context)
	}

	#if os(macOS)
	static func font(_ typeface: Typeface, size: CGFloat) -> NSFont {
		let systemFont = NSFont.systemFont(ofSize: size, weight: .semibold)
		guard typeface != .sansSerif, var descriptor = systemFont.fontDescriptor.withDesign(.serif) else {
			return systemFont
		}
		if typeface == .serifItalic {
			descriptor = descriptor.withSymbolicTraits(descriptor.symbolicTraits.union(.italic))
		}
		return NSFont(descriptor: descriptor, size: size) ?? systemFont
	}
	#else
	static func font(_ typeface: Typeface, size: CGFloat) -> UIFont {
		let systemFont = UIFont.systemFont(ofSize: size, weight: .semibold)
		guard typeface != .sansSerif, var descriptor = systemFont.fontDescriptor.withDesign(.serif) else {
			return systemFont
		}
		if typeface == .serifItalic {
			descriptor = descriptor.withSymbolicTraits(descriptor.symbolicTraits.union(.traitItalic)) ?? descriptor
		}
		return UIFont(descriptor: descriptor, size: size)
	}
	#endif
}
