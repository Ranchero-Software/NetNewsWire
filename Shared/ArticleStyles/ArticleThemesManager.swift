//
//  ArticleThemesManager.sqift
//  NetNewsWire
//
//  Created by Brent Simmons on 9/26/15.
//  Copyright © 2015 Ranchero Software, LLC. All rights reserved.
//

import Foundation
import Synchronization
import RSCore

public extension Notification.Name {
	static let ArticleThemeNamesDidChangeNotification = Notification.Name("ArticleThemeNamesDidChangeNotification")
	static let CurrentArticleThemeDidChangeNotification = Notification.Name("CurrentArticleThemeDidChangeNotification")
}

final class ArticleThemesManager: NSObject, NSFilePresenter, Sendable {
	static let shared = ArticleThemesManager()
	public let folderPath: String

	/// User-facing message for a failed theme import.
	static func importErrorMessage(for error: Error) -> String {
		guard let decodingError = error as? DecodingError else {
			return error.localizedDescription
		}

		switch decodingError {
		case .typeMismatch(let type, _):
			let localizedError = NSLocalizedString("This theme cannot be used because the type “%@” is mismatched in the Info.plist.", comment: "Theme import error — type mismatch in Info.plist")
			return NSString.localizedStringWithFormat(localizedError as NSString, String(describing: type)) as String
		case .valueNotFound(let value, _):
			let localizedError = NSLocalizedString("This theme cannot be used because the value “%@” is not found in the Info.plist.", comment: "Theme import error — value missing from Info.plist")
			return NSString.localizedStringWithFormat(localizedError as NSString, String(describing: value)) as String
		case .keyNotFound(let codingKey, _):
			let localizedError = NSLocalizedString("This theme cannot be used because the key “%@” is not found in the Info.plist.", comment: "Theme import error — key missing from Info.plist")
			return NSString.localizedStringWithFormat(localizedError as NSString, codingKey.stringValue) as String
		case .dataCorrupted(let context):
			guard let underlyingError = context.underlyingError as NSError?,
				  let debugDescription = underlyingError.userInfo["NSDebugDescription"] as? String else {
				return error.localizedDescription
			}
			let localizedError = NSLocalizedString("This theme cannot be used because of data corruption in the Info.plist: %@.", comment: "Theme import error — Info.plist data corruption")
			return NSString.localizedStringWithFormat(localizedError as NSString, debugDescription) as String
		default:
			return error.localizedDescription
		}
	}

	let presentedItemOperationQueue = OperationQueue.main // NSFilePresenter
	let presentedItemURL: URL? // NSFilePresenter

	var currentThemeName: String {
		get {
			AppDefaults.currentThemeName ?? AppDefaults.defaultThemeName
		}
		set {
			if newValue != currentThemeName {
				AppDefaults.currentThemeName = newValue
				updateThemeNames()
				updateCurrentTheme()
			}
		}
	}

	var currentTheme: ArticleTheme {
		get {
			state.withLock { $0.currentTheme }
		}
		set {
			state.withLock { $0.currentTheme = newValue }
			NotificationCenter.default.postOnMainThread(name: .CurrentArticleThemeDidChangeNotification, object: self)
		}
	}

	/// Sorted by display name.
	var themeNames: [String] {
		state.withLock { $0.themeNames }
	}

	private struct State {
		var currentTheme = ArticleTheme.defaultTheme
		var themeNames = [AppDefaults.defaultThemeName]
		var displayNames = [AppDefaults.defaultThemeName: ArticleTheme.defaultThemeDisplayName]
	}
	private let state = Mutex(State())

	/// The old default theme. Existing users who were using Default switch to it once.
	private static let evergreenThemeName = "Evergreen"

	@MainActor private var didStart = false

	override init() {
		let folderPath = Platform.dataSubfolder(forApplication: nil, folderName: "Themes")!
		self.folderPath = folderPath
		self.presentedItemURL = URL(fileURLWithPath: folderPath)

		super.init()

		do {
			try FileManager.default.createDirectory(atPath: folderPath, withIntermediateDirectories: true, attributes: nil)
		} catch {
			assertionFailure("Could not create folder for Themes.")
			abort()
		}
	}

	@MainActor func start() {
		guard !didStart else {
			assertionFailure("ArticlesThemesManager.start called when already started.")
			return
		}
		didStart = true

		switchDefaultThemeToEvergreenIfNeeded()
		updateThemeNames()
		updateCurrentTheme()

		NSFileCoordinator.addFilePresenter(self)
	}

	func presentedSubitemDidChange(at url: URL) {
		updateThemeNames()
		updateCurrentTheme()
	}

	// MARK: API

	func themeExists(filename: String) -> Bool {
		let filenameLastPathComponent = (filename as NSString).lastPathComponent
		let toFilename = (folderPath as NSString).appendingPathComponent(filenameLastPathComponent)
		return FileManager.default.fileExists(atPath: toFilename)
	}

	func importTheme(filename: String) throws {
		let filenameLastPathComponent = (filename as NSString).lastPathComponent
		let toFilename = (folderPath as NSString).appendingPathComponent(filenameLastPathComponent)

		if FileManager.default.fileExists(atPath: toFilename) {
			try FileManager.default.removeItem(atPath: toFilename)
		}

		try FileManager.default.copyItem(atPath: filename, toPath: toFilename)
	}

	func displayName(forThemeName themeName: String) -> String {
		state.withLock { $0.displayNames[themeName] } ?? themeName
	}

	func articleThemeWithThemeName(_ themeName: String) -> ArticleTheme? {
		if themeName == AppDefaults.defaultThemeName {
			return ArticleTheme.defaultTheme
		}

		let url: URL
		let isAppTheme: Bool
		if let appThemeURL = Bundle.main.url(forResource: themeName, withExtension: ArticleTheme.nnwThemeSuffix) {
			url = appThemeURL
			isAppTheme = true
		} else if let installedPath = pathForThemeName(themeName, folder: folderPath) {
			url = URL(fileURLWithPath: installedPath)
			isAppTheme = false
		} else {
			return nil
		}

		do {
			return try ArticleTheme(url: url, isAppTheme: isAppTheme)
		} catch {
			NotificationCenter.default.post(name: .didFailToImportThemeWithError, object: nil, userInfo: ["error": error])
			return nil
		}
	}

	func deleteTheme(themeName: String) {
		if let filename = pathForThemeName(themeName, folder: folderPath) {
			try? FileManager.default.removeItem(atPath: filename)
		}
	}
}

// MARK: - Private

private extension ArticleThemesManager {

	func switchDefaultThemeToEvergreenIfNeeded() {
		guard !AppDefaults.didSwitchDefaultThemeToEvergreen else {
			return
		}
		AppDefaults.didSwitchDefaultThemeToEvergreen = true

		if !AppDefaults.isFirstRun && currentThemeName == AppDefaults.defaultThemeName {
			AppDefaults.currentThemeName = Self.evergreenThemeName
		}
	}

	func updateThemeNames() {
		var displayNames = [String: String]()

		func addDisplayName(themePath: String, isAppTheme: Bool) {
			let themeName = ArticleTheme.themeNameForPath(themePath)
			let info = try? ArticleThemePlist(themeURL: URL(fileURLWithPath: themePath))
			displayNames[themeName] = ArticleTheme.displayName(themeName: themeName, info: info, isAppTheme: isAppTheme)
		}

		// App themes come last because they take precedence over installed themes with the same name.
		for themePath in allThemePaths(folderPath) {
			addDisplayName(themePath: themePath, isAppTheme: false)
		}
		for themePath in Bundle.main.paths(forResourcesOfType: ArticleTheme.nnwThemeSuffix, inDirectory: nil) {
			addDisplayName(themePath: themePath, isAppTheme: true)
		}

		let sortedThemeNames = displayNames.keys.sorted { themeName1, themeName2 in
			displayNames[themeName1, default: themeName1].compare(displayNames[themeName2, default: themeName2], options: .caseInsensitive) == .orderedAscending
		}

		let didChange = state.withLock { state in
			guard sortedThemeNames != state.themeNames || displayNames != state.displayNames else {
				return false
			}
			state.themeNames = sortedThemeNames
			state.displayNames = displayNames
			return true
		}
		if didChange {
			NotificationCenter.default.postOnMainThread(name: .ArticleThemeNamesDidChangeNotification, object: self)
		}
	}

	func updateCurrentTheme() {
		var themeName = currentThemeName
		if !themeNames.contains(themeName) {
			themeName = AppDefaults.defaultThemeName
			currentThemeName = AppDefaults.defaultThemeName
		}

		var articleTheme = articleThemeWithThemeName(themeName)
		if articleTheme == nil {
			articleTheme = ArticleTheme.defaultTheme
			currentThemeName = AppDefaults.defaultThemeName
		}

		if let articleTheme = articleTheme, articleTheme != currentTheme {
			currentTheme = articleTheme
		}
	}

	func allThemePaths(_ folder: String) -> [String] {
		let filepaths = FileManager.default.filePaths(inFolder: folder)
		return filepaths?.filter { $0.hasSuffix(ArticleTheme.nnwThemeSuffix) } ?? []
	}

	func pathForThemeName(_ themeName: String, folder: String) -> String? {
		for onePath in allThemePaths(folder) {
			if ArticleTheme.pathIsPathForThemeName(themeName, path: onePath) {
				return onePath
			}
		}
		return nil
	}

}
