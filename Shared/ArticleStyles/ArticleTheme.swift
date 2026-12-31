//
//  ArticleTheme.swift
//  NetNewsWire
//
//  Created by Brent Simmons on 9/26/15.
//  Copyright © 2015 Ranchero Software, LLC. All rights reserved.
//

import Foundation

struct ArticleTheme: Equatable, Sendable {

	static let nnwThemeSuffix = ".nnwtheme"

	/// Default.nnwtheme, in the app bundle.
	static let defaultTheme: ArticleTheme = {
		guard let url = Bundle.main.url(forResource: AppDefaults.defaultThemeName, withExtension: nnwThemeSuffix), let theme = try? ArticleTheme(url: url, isAppTheme: true) else {
			preconditionFailure("Could not load the default theme from the app bundle.")
		}
		return theme
	}()

	static let defaultThemeDisplayName = NSLocalizedString("Default", comment: "Default")

	/// Used instead of template.html when present. Older versions of NetNewsWire ignore it,
	/// so a theme can use the 7.3 tags here and keep template.html free of them.
	private static let template7_3Filename = "template7.3.html"
	private static let templateFilename = "template.html"
	private static let stylesheetFilename = "stylesheet.css"

	let url: URL
	let template: String?
	let css: String?
	let isAppTheme: Bool

	var name: String {
		Self.themeNameForPath(url.path)
	}

	var displayName: String {
		Self.displayName(themeName: name, info: info, isAppTheme: isAppTheme)
	}

	var creatorHomePage: String {
		info.creatorHomePage
	}

	var creatorName: String {
		info.creatorName
	}

	var version: String {
		String(describing: info.version)
	}

	var usesGrayscaleIcon: Bool {
		info.grayscaleIcon ?? false
	}

	/// Whether hovering over a link shows its URL in a tooltip next to the link. macOS only.
	var showLinkTooltips: Bool {
		info.showLinkTooltips ?? false
	}

	private let info: ArticleThemePlist

	init(url: URL, isAppTheme: Bool) throws {
		_ = url.startAccessingSecurityScopedResource()
		defer {
			url.stopAccessingSecurityScopedResource()
		}

		self.url = url

		let coreURL = Bundle.main.url(forResource: "core", withExtension: "css")!
		let styleSheetURL = url.appendingPathComponent(Self.stylesheetFilename)
		if let stylesheetCSS = Self.stringAtPath(styleSheetURL.path) {
			self.css = Self.stringAtPath(coreURL.path)! + "\n" + stylesheetCSS
		} else {
			self.css = nil
		}

		let template7_3URL = url.appendingPathComponent(Self.template7_3Filename)
		let templateURL = url.appendingPathComponent(Self.templateFilename)
		self.template = Self.stringAtPath(template7_3URL.path) ?? Self.stringAtPath(templateURL.path)

		self.isAppTheme = isAppTheme
		self.info = try ArticleThemePlist(themeURL: url)
	}

	/// The default theme’s display name is localized. Other themes use the name in their Info.plist, else their filename.
	static func displayName(themeName: String, info: ArticleThemePlist?, isAppTheme: Bool) -> String {
		if isAppTheme && themeName == AppDefaults.defaultThemeName {
			return defaultThemeDisplayName
		}
		return info?.name ?? themeName
	}

	static func stringAtPath(_ f: String) -> String? {
		if !FileManager.default.fileExists(atPath: f) {
			return nil
		}

		var encoding = String.Encoding.utf8
		if let s = try? String(contentsOfFile: f, usedEncoding: &encoding) {
			return s
		}
		return nil
	}

	static func filenameWithThemeSuffixRemoved(_ filename: String) -> String {
		return filename.stripping(suffix: Self.nnwThemeSuffix)
	}

	static func themeNameForPath(_ f: String) -> String {
		let filename = (f as NSString).lastPathComponent
		return filenameWithThemeSuffixRemoved(filename)
	}

	static func pathIsPathForThemeName(_ themeName: String, path: String) -> Bool {
		let filename = (path as NSString).lastPathComponent
		return filenameWithThemeSuffixRemoved(filename) == themeName
	}
}
