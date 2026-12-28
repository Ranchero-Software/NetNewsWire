//
//  ArticleRenderingSpecialCases.swift
//  NetNewsWire
//
//  Created by Brent Simmons on 4/25/25.
//  Copyright © 2025 Ranchero Software. All rights reserved.
//

import Foundation
import RSCore
import RSWeb
import Articles

struct ArticleRenderingSpecialCases {

	// Content JavaScript is always disabled for articles from these domains,
	// regardless of the user setting. Subdomains match too.
	private static let domainsWithJavaScriptDisabled = ["slashdot.org", "blog.rust-lang.org"]

	/// True when any of the URL strings (article link, feed URL, feed home page URL)
	/// is on a domain whose article content must render without JavaScript.
	static func shouldDisableJavaScript(urlStrings: [String?]) -> Bool {
		anyURLStringMatchesAnyDomain(urlStrings, domainsWithJavaScriptDisabled)
	}

	@MainActor static func shouldDisableJavaScript(for article: Article) -> Bool {
		shouldDisableJavaScript(urlStrings: [article.link, article.feed?.url, article.feed?.homePageURL])
	}

	private static let feedDomainsWithParagraphsSeparatedByReturns = ["slashdot.org"]
	private static let consecutiveReturnsRegex = try? NSRegularExpression(pattern: "(?:\\r?\\n[ \\t]*){2,}")

	/// Checks the home page too, which catches a feed subscribed through a proxy such as FeedBurner.
	static func insertParagraphTagsIfNeeded(_ html: String, feedURL: String?, homePageURL: String?) -> String {
		guard anyURLStringMatchesAnyDomain([feedURL, homePageURL], feedDomainsWithParagraphsSeparatedByReturns) else {
			return html
		}
		guard html.utf8.contains(UInt8(ascii: "\n")), let consecutiveReturnsRegex else {
			return html
		}

		let range = NSRange(html.startIndex..., in: html)
		return consecutiveReturnsRegex.stringByReplacingMatches(in: html, range: range, withTemplate: "<p>")
	}

	private static let feedDomainsWithStrayLineBreaks = ["macrumors.com"]

	// One or more <br>s right after a tag where a <br> can't appear — between list items,
	// table rows, or table cells. Not after an opening <li>, <td>, or <th>: a <br> there is content.
	private static let strayLineBreaksRegex = try? NSRegularExpression(
		pattern: "(<(?:ul|ol|table|thead|tbody|tfoot|tr)\\b[^>]*>|</(?:li|tr|td|th|thead|tbody|tfoot)>)(?:\\s*<br\\s*/?>)+",
		options: [.caseInsensitive]
	)

	/// MacRumors puts a <br/> after every line of its feed HTML, including inside lists and tables.
	/// In lists each one renders as a blank line. In tables the HTML parser moves them all
	/// to just before the table, leaving a huge gap above it. Remove them before parsing,
	/// while they’re still recognizable.
	/// <https://github.com/Ranchero-Software/NetNewsWire/issues/5498>
	static func removeStrayLineBreaksIfNeeded(_ html: String, feedURL: String?, homePageURL: String?) -> String {
		guard anyURLStringMatchesAnyDomain([feedURL, homePageURL], feedDomainsWithStrayLineBreaks) else {
			return html
		}
		guard html.range(of: "<br", options: .caseInsensitive) != nil, let strayLineBreaksRegex else {
			return html
		}

		let range = NSRange(html.startIndex..., in: html)
		return strayLineBreaksRegex.stringByReplacingMatches(in: html, range: range, withTemplate: "$1")
	}

	private static let feedDomainsWithSmallBodyImages = ["flickr.com"]

	// A Flickr image’s `<img src="…" width="…" height="…"` — the URL up to the size suffix, then the dimensions.
	private static let flickrImageRegex = try? NSRegularExpression(
		pattern: "<img src=\"(https://live\\.staticflickr\\.com/[^\"]+_)[a-z]\\.jpg\" width=\"\\d+\" height=\"\\d+\"",
		options: [.caseInsensitive]
	)

	/// Flickr feeds embed a small copy of the photo (`_m.jpg`, 240 pixels) and list a large copy
	/// (`_b.jpg`, or `_z.jpg` for smaller photos) as the enclosure. Use the enclosure’s copy in the body,
	/// so the enclosure is skipped as a duplicate.
	static func enlargeFlickrImagesIfNeeded(_ html: String, feedURL: String?, attachmentURLs: [String]) -> String {
		guard anyURLStringMatchesAnyDomain([feedURL], feedDomainsWithSmallBodyImages) else {
			return html
		}
		guard !attachmentURLs.isEmpty, html.contains("staticflickr.com"), let flickrImageRegex else {
			return html
		}

		var result = ""
		var remainderStart = html.startIndex
		for match in flickrImageRegex.matches(in: html, range: NSRange(html.startIndex..., in: html)) {
			guard let tagRange = Range(match.range, in: html), let prefixRange = Range(match.range(at: 1), in: html) else {
				continue
			}
			let prefix = html[prefixRange]
			guard let largeImageURL = attachmentURLs.first(where: { $0.hasPrefix(prefix) }) else {
				continue
			}
			result += html[remainderStart..<tagRange.lowerBound]
			result += "<img src=\"\(largeImageURL.escapingSpecialXMLCharacters)\""
			remainderStart = tagRange.upperBound
		}
		result += html[remainderStart...]
		return result
	}

	private static let feedDomainsWithRightAlignedImages = ["scripting.com"]

	// An image, possibly linked, that starts a paragraph and has text after it in the same paragraph.
	// Matches up to the image’s attributes. A blank line ends a paragraph in HTML rendered from Markdown.
	private static let paragraphStartingImageRegex = try? NSRegularExpression(
		pattern: "<p>(?:<a [^>]*>)?<img (?=[^>]*>(?:</a>)?+(?!\\s*(?:\\n\\n|</p>|$)))"
	)

	/// Scripting News floats small images to the right of the text, but the Markdown in its feed can’t say so.
	/// Images in a paragraph of their own aren’t floated. The style is from the HTML version in the feed.
	static func floatImagesRightIfNeeded(_ html: String, feedURL: String?) -> String {
		guard anyURLStringMatchesAnyDomain([feedURL], feedDomainsWithRightAlignedImages) else {
			return html
		}
		guard html.contains("<img "), let paragraphStartingImageRegex else {
			return html
		}

		let range = NSRange(html.startIndex..., in: html)
		return paragraphStartingImageRegex.stringByReplacingMatches(in: html, range: range, withTemplate: "$0style=\"float: right; padding: 10px 15px 10px 25px;\" ")
	}

	private static let feedURLsWithTitleInContent = ["https://reactormag.com/feed/"]

	/// These feeds’ content starts with the article’s own styled title, so the article view doesn’t show a second one.
	static func contentIncludesTitle(feedURL: String?) -> Bool {
		guard let feedURL else {
			return false
		}
		return feedURLsWithTitleInContent.contains(feedURL)
	}

	// Hide clutter in Reactor’s post header.
	private static let reactorAdditionalCSS = """
		.post-hero-symbol, .post-hero-publish, .post-hero-caption-vertical, .post-hero-quick-access {
			display: none;
		}
		"""

	// NASA’s feeds include the whole page: a repeat of the title, navigation, social links, and related-content blocks.
	// <https://github.com/Ranchero-Software/NetNewsWire/issues/5640>
	private static let nasaAdditionalCSS = """
		.wp-block-nasa-blocks-article-intro,
		.wp-block-nasa-blocks-hdsnav,
		.wp-block-nasa-blocks-secondary-navigation,
		.wp-block-nasa-blocks-social-media-links,
		.wp-block-nasa-blocks-featured-link-list,
		.wp-block-nasa-blocks-related-articles,
		.wp-block-nasa-blocks-topic-cards,
		.button-primary svg,
		.button-primary br,
		.wp-block-smd-block-next-prev,
		.wp-block-nasa-blocks-credits-and-details .grid-col-12:has(.social-icons) {
			display: none !important;
		}
		"""

	private static let feedSpecificCSSByFeedURL = [
		"https://reactormag.com/feed/": reactorAdditionalCSS
	]

	// Subdomains match too.
	private static let feedSpecificCSSByFeedDomain = [
		"nasa.gov": nasaAdditionalCSS
	]

	static func feedSpecificCSS(feedURL: String?) -> String? {
		guard let feedURL else {
			return nil
		}
		if let css = feedSpecificCSSByFeedURL[feedURL] {
			return css
		}
		return feedSpecificCSSByFeedDomain.first { SpecialCase.urlStringMatchesDomain(feedURL, [$0.key]) }?.value
	}

	static func filterHTMLIfNeeded(baseURL: String, html: String) -> String {
		var filteredHTML = removeLocationHrefRedirectScripts(html)

		if let url = URL(string: baseURL), isVergeSpecialCase(url) {
			filteredHTML = filterVergeHTML(filteredHTML)
		}

		if shouldDisableJavaScript(urlStrings: [baseURL]) {
			filteredHTML = unwrappingNoscriptTags(filteredHTML)
		}

		return filteredHTML
	}

	// Even with content JavaScript disabled for the page, WebKit’s user agent style sheet
	// still hides <noscript> (display: none). Remove the tags so their content shows
	// (the Rust blog’s charts, for example).
	// <https://github.com/Ranchero-Software/NetNewsWire/issues/5518>
	private static let noscriptTagRegex = try? NSRegularExpression(pattern: "</?noscript\\b[^>]*>", options: [.caseInsensitive])

	static func unwrappingNoscriptTags(_ html: String) -> String {
		guard html.range(of: "<noscript", options: .caseInsensitive) != nil, let noscriptTagRegex else {
			return html
		}

		let range = NSRange(html.startIndex..., in: html)
		return noscriptTagRegex.stringByReplacingMatches(in: html, range: range, withTemplate: "")
	}

	// Matches a `<script>` that assigns to `location.href` — `location.href =` but not `==`
	// (a comparison) or a read like `location.href.includes(…)`.
	private static let redirectScriptRegex = try? NSRegularExpression(
		pattern: "<script[^>]*>[^<]*location\\.href\\s*=(?!=)[^<]*</script>",
		options: [.caseInsensitive]
	)

	// Remove any `<script>location.href='…'</script>`
	// <https://github.com/Ranchero-Software/NetNewsWire/issues/4150>
	static func removeLocationHrefRedirectScripts(_ html: String) -> String {
		guard html.contains("location.href"), let redirectScriptRegex else {
			return html
		}

		let range = NSRange(html.startIndex..., in: html)
		return redirectScriptRegex.stringByReplacingMatches(in: html, range: range, withTemplate: "")
	}

	// Some feeds embed an entire HTML document as item content. Rendered inside
	// the article template, the stray <html>/<body> attributes get merged onto
	// the page's real elements, clobbering the theme. Render only the body fragment.
	// <https://github.com/Ranchero-Software/NetNewsWire/issues/3008>
	static func extractBodyFragmentIfNeeded(_ html: String) -> String {
		guard html.range(of: "<body", options: .caseInsensitive) != nil ||
			  html.range(of: "<html", options: .caseInsensitive) != nil ||
			  html.range(of: "<!doctype", options: .caseInsensitive) != nil else {
			return html
		}

		if let fragment = bodyFragment(html) {
			return fragment
		}
		return removingDocumentWrapper(html)
	}

	static func isVergeSpecialCase(_ baseURL: URL) -> Bool {
		guard let host = baseURL.host() else {
			return false
		}

		return host.lowercased().contains("theverge.com")
	}

	// YouTube won’t play an embed whose host page is itself on youtube.com — the
	// embed’s Referer has to identify a third-party client. Articles from YouTube
	// channel feeds link to youtube.com/watch, so they render with NetNewsWire’s
	// site as the base URL instead.
	// <https://github.com/Ranchero-Software/NetNewsWire/issues/4860>
	private static let baseURLForYouTubeArticles = URL(string: "https://netnewswire.com/")

	static func baseURLForRendering(_ url: URL) -> URL {
		if url.isYoutubeURL, let baseURLForYouTubeArticles {
			return baseURLForYouTubeArticles
		}
		return url
	}

	private static let youTubeFlashPlayerPathPrefix = "/v/"
	private static let youTubeEmbedURLPrefix = "https://www.youtube-nocookie.com/embed/"
	private static let youTubeVideoIDCharacters = CharacterSet(charactersIn: "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-_")

	/// YouTube channel feeds list each video as a dead Flash player URL (youtube.com/v/ID).
	/// Returns the privacy-enhanced embed player URL for the same video.
	static func youTubeEmbedURL(forAttachmentURL urlString: String) -> String? {
		guard let url = URL(string: urlString), url.isYoutubeURL, url.path.hasPrefix(youTubeFlashPlayerPathPrefix) else {
			return nil
		}
		let videoID = url.path.dropFirst(youTubeFlashPlayerPathPrefix.count)
		guard !videoID.isEmpty, videoID.unicodeScalars.allSatisfy({ youTubeVideoIDCharacters.contains($0) }) else {
			return nil
		}
		return youTubeEmbedURLPrefix + videoID
	}

	private static let youTubeVideoIDLength = 11
	private static let youTubeEmbedPaths = ["youtube.com/embed/", "youtube-nocookie.com/embed/"]

	/// True when `body` embeds the YouTube video that the image at `stillImageURL` is a still of.
	/// Substack lists the still as an enclosure, as in `substackcdn.com/image/youtube/w_728,c_limit/VIDEO_ID`.
	/// YouTube’s own stills are like `i.ytimg.com/vi/VIDEO_ID/hqdefault.jpg`.
	static func bodyEmbedsYouTubeVideo(stillImageURL: String, body: String) -> Bool {
		guard let url = URL(string: stillImageURL) else {
			return false
		}
		let possibleVideoIDs = url.pathComponents.filter { pathComponent in
			pathComponent.count == youTubeVideoIDLength && pathComponent.unicodeScalars.allSatisfy { youTubeVideoIDCharacters.contains($0) }
		}
		for videoID in possibleVideoIDs {
			if youTubeEmbedPaths.contains(where: { body.contains($0 + videoID) }) {
				return true
			}
		}
		return false
	}

	private static let engadgetImageDomains = ["engadget.com"]
	private static let engadgetLargeImagePrefix = "l-"

	/// Engadget’s enclosure and `media:thumbnail` are the body’s image with an `l-` prefix,
	/// as in `l-intro-1794240937.jpg` and `intro-1794240937.jpg`.
	static func removingEngadgetImagePrefix(_ fileName: String, imageURL: String) -> String {
		guard fileName.hasPrefix(engadgetLargeImagePrefix), SpecialCase.urlStringMatchesDomain(imageURL, engadgetImageDomains) else {
			return fileName
		}
		return String(fileName.dropFirst(engadgetLargeImagePrefix.count))
	}

	private static let brettTerpstraImageDomains = ["brettterpstra.com"]

	/// Brett Terpstra’s `media:content` is the body’s image with a version number, often as a square `_fb` crop,
	/// as in `web-exc-map.7542.jpg` and `web-exc-map.jpg`, or `nvalt-extensions-rb_fb.7542.jpg` and `nvalt-extensions-rb.7542.jpg`.
	static func removingBrettTerpstraImageSuffixes(_ fileName: String, imageURL: String) -> String {
		guard SpecialCase.urlStringMatchesDomain(imageURL, brettTerpstraImageDomains) else {
			return fileName
		}
		// The `_fb` crop marker and the version number, as in `nvalt-extensions-rb_fb.7542.jpg`.
		let suffixRegex = #/(?:_fb)?(?:\.\d+)?(?=\.[A-Za-z0-9]+$)/#
		return fileName.replacing(suffixRegex, with: "")
	}

	private static let bloggerImageDomains = ["blogger.googleusercontent.com", "bp.blogspot.com"]
	private static let bloggerThumbnailSizePrefix = "s72-"

	/// Blogger’s `media:thumbnail` is a 72-pixel square crop of one of the body’s images,
	/// as in `…/s72-c/image.jpg` or `…/s72-w395-h279-c/image.png`.
	static func isBloggerThumbnail(_ urlString: String) -> Bool {
		guard SpecialCase.urlStringMatchesDomain(urlString, bloggerImageDomains), let url = URL(string: urlString) else {
			return false
		}
		return url.pathComponents.contains { $0.hasPrefix(bloggerThumbnailSizePrefix) }
	}

	private static let substackImageDomains = ["substackcdn.com", "substack-post-media.s3.amazonaws.com"]
	private static let substackTopImageMarker = "&quot;topImage&quot;:true"

	/// Substack’s enclosure is the post’s cover image, which is sometimes a separate upload of the body’s top image,
	/// as in `2c9ce7c8-…_2560x1440.png` and `55fb8931-…_848x444.webp`. The top image’s `data-attrs` has `"topImage":true`.
	static func bodyHasSubstackTopImage(imageURL: String, body: String) -> Bool {
		SpecialCase.urlStringMatchesDomain(imageURL, substackImageDomains) && body.contains(substackTopImageMarker)
	}

	private static func anyURLStringMatchesAnyDomain(_ urlStrings: [String?], _ domains: [String]) -> Bool {
		for urlString in urlStrings {
			if let urlString, SpecialCase.urlStringMatchesDomain(urlString, domains) {
				return true
			}
		}
		return false
	}

	// The content between a real <body …> tag and </body> (or the end of the string).
	// Returns nil when there's no body tag, or when content comes before it — NASA’s feeds
	// embed whole documents partway through an article, and the article is everything around them.
	// <https://github.com/Ranchero-Software/NetNewsWire/issues/5640>
	private static func bodyFragment(_ html: String) -> String? {
		guard let bodyOpen = rangeOfTag("<body", in: html, startingAt: html.startIndex) else {
			return nil
		}
		guard removingDocumentWrapper(String(html[..<bodyOpen.lowerBound])).allSatisfy(\.isWhitespace) else {
			return nil
		}
		guard let tagClose = html.range(of: ">", options: [], range: bodyOpen.upperBound..<html.endIndex) else {
			return nil
		}
		let contentStart = tagClose.upperBound
		let contentEnd = rangeOfTag("</body", in: html, startingAt: contentStart)?.lowerBound ?? html.endIndex
		return String(html[contentStart..<contentEnd])
	}

	// Remove every doctype, head block, and html and body tag, and keep the rest.
	private static func removingDocumentWrapper(_ html: String) -> String {
		var s = html

		while let doctype = s.range(of: "<!doctype", options: .caseInsensitive),
			  let closeBracket = s.range(of: ">", options: [], range: doctype.upperBound..<s.endIndex) {
			s.removeSubrange(doctype.lowerBound..<closeBracket.upperBound)
		}

		while let headOpen = rangeOfTag("<head", in: s, startingAt: s.startIndex),
			  let headClose = rangeOfTag("</head", in: s, startingAt: headOpen.upperBound),
			  let closeBracket = s.range(of: ">", options: [], range: headClose.upperBound..<s.endIndex) {
			s.removeSubrange(headOpen.lowerBound..<closeBracket.upperBound)
		}

		for tag in ["<html", "</html", "<body", "</body"] {
			while let tagOpen = rangeOfTag(tag, in: s, startingAt: s.startIndex),
				  let closeBracket = s.range(of: ">", options: [], range: tagOpen.upperBound..<s.endIndex) {
				s.removeSubrange(tagOpen.lowerBound..<closeBracket.upperBound)
			}
		}

		return s
	}

	// Case-insensitive range of a real tag — "<head" must not match "<header".
	private static func rangeOfTag(_ tag: String, in html: String, startingAt start: String.Index) -> Range<String.Index>? {
		var searchStart = start
		while let range = html.range(of: tag, options: .caseInsensitive, range: searchStart..<html.endIndex) {
			if range.upperBound == html.endIndex {
				return range
			}
			let next = html[range.upperBound]
			if next == ">" || next == "/" || next.isWhitespace {
				return range
			}
			searchStart = range.upperBound
		}
		return nil
	}

	static func filterVergeHTML(_ html: String) -> String {
		var filteredHTML = html

		// Right curly single quote
		filteredHTML = filteredHTML.replacingOccurrences(of: "â€™", with: "’")
		filteredHTML = filteredHTML.replacingOccurrences(of: "&acirc;&#128;&#153;", with: "’")

		// Left curly double quote
		filteredHTML = filteredHTML.replacingOccurrences(of: "â€œ", with: "“")
		filteredHTML = filteredHTML.replacingOccurrences(of: "â&#128;&#156;", with: "“")
		filteredHTML = filteredHTML.replacingOccurrences(of: "&acirc;&#128;&#156;", with: "“")

		// Right curly double quote
		filteredHTML = filteredHTML.replacingOccurrences(of: "â€", with: "”")
		filteredHTML = filteredHTML.replacingOccurrences(of: "â&#128;&#157;", with: "”")
		filteredHTML = filteredHTML.replacingOccurrences(of: "&acirc;&#128;&#157;", with: "”")

		// Em dash
		filteredHTML = filteredHTML.replacingOccurrences(of: "â€”", with: "—")
		filteredHTML = filteredHTML.replacingOccurrences(of: "&acirc;&#128;&#148;", with: "—")

		filteredHTML = filteredHTML.replacingOccurrences(of: "Â", with: "")
		filteredHTML = filteredHTML.replacingOccurrences(of: "&Acirc;&nbsp;", with: "")

		filteredHTML = filteredHTML.replacingOccurrences(of: " &amp;hellip;", with: "…")
		filteredHTML = filteredHTML.replacingOccurrences(of: "&amp;hellip;", with: "…")

		return filteredHTML
	}

	/// De-sanitize some parts of the HTML that FreshRSS sanitized.
	///
	/// Doing this allows inline footnotes to work, without it they are broken, since they rely on matching `id` and `class` attributes.
	static func desanitizeFreshRSSContent(_ content: String) -> String {
		let classRegex = /(?'open'<[^>]*?)data-sanitized-class(?'close'[^<]*?>)/
		let idRegex = /(?'open'<[^>]*?)data-sanitized-id(?'close'[^<]*?>)/
		return content
			.replacing(classRegex, with: { match in
				match.output.open + "class" + match.output.close
			})
			.replacing(idRegex, with: { match in
				match.output.open + "id" + match.output.close
			})
	}
}
