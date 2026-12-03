//
//  ArticleRenderer+Enclosures.swift
//  NetNewsWire
//
//  Created by Brent Simmons on 10/23/26.
//

import Foundation
import RSCore
import RSParser
import Articles

/// HTML for the `[[enclosures]]` substitution: players for audio and video, and images.
/// Styled with classes, since inline styles get stripped.
extension ArticleRenderer {

	private static let secondsPerMinute = 60
	private static let secondsPerHour = 3600
	/// A WordPress resized copy’s suffix, as in `heron-1024x683.jpg`, or a large upload’s scaled copy, as in `heron-scaled.jpg`.
	private static let wordPressSizeSuffix = #/-(?:\d+x\d+|scaled)(?=\.[A-Za-z0-9]+$)/#
	/// A high-resolution copy’s suffix, as in xkcd’s `home_advice_2x.png` or `icon@2x.png`.
	private static let highResolutionSuffix = #/[_@]([23])x(?=\.[A-Za-z0-9]+$)/#
	/// A smaller or cropped copy’s suffix, as in Hardware & Co’s `intel-core-logo_thumb.webp` and `intel-core-logo_preview.webp`.
	private static let thumbnailSuffix = #/_(?:thumb|preview)(?=\.[A-Za-z0-9]+$)/#

	/// Empty when there’s nothing to show. Skips attachments already in the body, including resized copies,
	/// since feeds often embed the same image they list as an enclosure.
	/// `posterURL` is the poster for video enclosures.
	static func enclosuresHTML(attachments: [Attachment]?, body: String, bodyImageIdentities: Set<String>, posterURL: String?) -> String {
		let enclosures = (attachments ?? []).filter { !bodyContains($0.url, body: body, bodyImageIdentities: bodyImageIdentities) }.compactMap { enclosureHTML($0, posterURL: posterURL) }
		guard !enclosures.isEmpty else {
			return ""
		}
		return "<div class=\"nnw-enclosures\">\n\(enclosures.joined(separator: "\n"))\n</div>"
	}

	static func dimensionAttributes(_ attachment: Attachment) -> String {
		guard let width = attachment.width, let height = attachment.height else {
			return ""
		}
		return " width=\"\(width)\" height=\"\(height)\""
	}

	/// The `imageIdentity` of each of the body’s images, for spotting resized copies.
	static func bodyImageIdentities(_ body: String, baseURL: URL?) -> Set<String> {
		Set(HTMLImageParser.significantImageURLStrings(html: body, baseURL: baseURL, maximumCount: Int.max).compactMap(imageIdentity))
	}

	/// True when the body has `url`, a resized copy of the image at `url`, the YouTube video the image at `url` is a still of,
	/// or the top image that the Substack cover image at `url` duplicates.
	static func bodyContains(_ url: String, body: String, bodyImageIdentities: Set<String>) -> Bool {
		if bodyContainsURL(body, url) {
			return true
		}
		if ArticleRenderingSpecialCases.bodyEmbedsYouTubeVideo(stillImageURL: url, body: body) {
			return true
		}
		if ArticleRenderingSpecialCases.bodyHasSubstackTopImage(imageURL: url, body: body) {
			return true
		}
		guard let identity = imageIdentity(url) else {
			return false
		}
		return bodyImageIdentities.contains(identity)
	}

	/// A player or image for one attachment. Nil when it’s not something that can be shown.
	static func enclosureHTML(_ attachment: Attachment, posterURL: String?) -> String? {
		if let youTubeEmbedURL = ArticleRenderingSpecialCases.youTubeEmbedURL(forAttachmentURL: attachment.url) {
			let iframe = "<iframe src=\"\(youTubeEmbedURL)\"" + dimensionAttributes(attachment) + " allowfullscreen></iframe>"
			return "<div class=\"nnw-enclosure nnw-enclosure-video\">\(iframe)</div>"
		}

		guard let displayMedium = attachment.displayMedium else {
			return nil
		}

		let src = attachment.url.escapingSpecialXMLCharacters
		let mediaElement: String
		let captionHTML: String?

		switch displayMedium {
		case .audio:
			mediaElement = "<audio controls preload=\"none\" src=\"\(src)\"></audio>"
			captionHTML = audioCaptionHTML(attachment)
		case .video:
			var attributes = "controls preload=\"metadata\" playsinline src=\"\(src)\"" + dimensionAttributes(attachment)
			if let posterURL, !posterURL.isEmpty {
				attributes += " poster=\"\(posterURL.escapingSpecialXMLCharacters)\""
			}
			mediaElement = "<video \(attributes)></video>"
			captionHTML = attachment.title?.escapingSpecialXMLCharacters
		case .image:
			mediaElement = "<img src=\"\(src)\" alt=\"\"" + dimensionAttributes(attachment) + ">"
			captionHTML = attachment.title?.escapingSpecialXMLCharacters
		case .document, .executable:
			return nil
		}

		var html = "<div class=\"nnw-enclosure nnw-enclosure-\(displayMedium.rawValue)\">\(mediaElement)"
		if let captionHTML, !captionHTML.isEmpty {
			html += "<div class=\"nnw-enclosure-caption\">\(captionHTML)</div>"
		}
		html += "</div>"
		return html
	}

	/// When the article image is a high-resolution copy of a body image, as in xkcd’s `home_advice_2x.png`,
	/// the body image gets it as its `srcset`, so Retina displays show the sharper copy at the same size.
	static func addingHighResolutionSource(_ body: String, imageURL: String?, baseURL: URL?) -> String {
		guard let imageURL, let scale = imageURL.firstMatch(of: highResolutionSuffix)?.output.1, let identity = imageIdentity(imageURL) else {
			return body
		}
		let bodyImageURLs = HTMLImageParser.significantImageURLStrings(html: body, baseURL: baseURL, maximumCount: Int.max)
		guard let bodyImageURL = bodyImageURLs.first(where: { $0 != imageURL && imageIdentity($0) == identity }) else {
			return body
		}
		let srcset = " srcset=\"\(imageURL.escapingSpecialXMLCharacters) \(scale)x\""
		return HTMLImageAttributeInserter.insertingAttributes(srcset, intoImagesWithSource: bodyImageURL, html: body, baseURL: baseURL)
	}

	/// The last two path components, lowercased, without a WordPress size suffix, high-resolution suffix, thumbnail suffix,
	/// Engadget size prefix, or Brett Terpstra version number and crop marker.
	/// Two components, since some sites name every image `original.jpg` in its own folder.
	/// Ignores the host and query, since resized copies are often served through a resizing service.
	static func imageIdentity(_ urlString: String) -> String? {
		guard let url = URL(string: urlString) else {
			return nil
		}
		let pathComponents = url.pathComponents.filter { $0 != "/" }
		guard let lastPathComponent = pathComponents.last else {
			return nil
		}
		let engadgetFileName = ArticleRenderingSpecialCases.removingEngadgetImagePrefix(lastPathComponent, imageURL: urlString)
		let fileName = ArticleRenderingSpecialCases.removingBrettTerpstraImageSuffixes(engadgetFileName, imageURL: urlString).replacing(wordPressSizeSuffix, with: "").replacing(highResolutionSuffix, with: "").replacing(thumbnailSuffix, with: "")
		let folderName = pathComponents.dropLast().suffix(1)
		return (folderName + [fileName]).joined(separator: "/").lowercased()
	}

}

private extension ArticleRenderer {

	/// Title (or file name, linked to the audio file), duration, and size, such as “Episode 311 · 1:54:09 · 54.9 MB”.
	static func audioCaptionHTML(_ attachment: Attachment) -> String {
		var components = [String]()
		if let title = attachment.title, !title.isEmpty {
			components.append(title.escapingSpecialXMLCharacters)
		} else if let fileName = fileName(attachment.url) {
			components.append("<a href=\"\(attachment.url.escapingSpecialXMLCharacters)\">\(fileName.escapingSpecialXMLCharacters)</a>")
		}
		if let durationInSeconds = attachment.durationInSeconds {
			components.append(durationString(durationInSeconds))
		}
		if let sizeInBytes = attachment.sizeInBytes {
			components.append(ByteCountFormatter.string(fromByteCount: Int64(sizeInBytes), countStyle: .file))
		}
		return components.joined(separator: " · ")
	}

	static func durationString(_ durationInSeconds: Int) -> String {
		let hours = durationInSeconds / secondsPerHour
		let minutes = (durationInSeconds % secondsPerHour) / secondsPerMinute
		let seconds = durationInSeconds % secondsPerMinute
		if hours > 0 {
			return String(format: "%d:%02d:%02d", hours, minutes, seconds)
		}
		return String(format: "%d:%02d", minutes, seconds)
	}

	static func fileName(_ urlString: String) -> String? {
		guard let lastPathComponent = URL(string: urlString)?.lastPathComponent, !lastPathComponent.isEmpty, lastPathComponent != "/" else {
			return nil
		}
		return lastPathComponent.removingPercentEncoding ?? lastPathComponent
	}

	/// Body HTML escapes `&` in attributes, so check both forms of the URL.
	static func bodyContainsURL(_ body: String, _ url: String) -> Bool {
		body.contains(url) || body.contains(url.escapingSpecialXMLCharacters)
	}
}
