//
//  Browser.swift
//  Evergren
//
//  Created by Brent Simmons on 2/23/16.
//  Copyright © 2016 Ranchero Software, LLC. All rights reserved.
//

import AppKit
import RSWeb

@MainActor struct Browser {
	private static let maximumLinksToOpenWithoutConfirming = 10

	/// The user-specified default browser for opening web pages.
	///
	/// The user-assigned default browser, or `nil` if none was assigned
	/// (i.e., the system default should be used).
	static var defaultBrowser: MacWebBrowser? {
		guard let browserID = AppDefaults.defaultBrowserID else {
			return nil
		}
		// Older versions stored a bundle ID rather than a path.
		// Paths always start with "/" and bundle IDs never do.
		if browserID.hasPrefix("/") {
			return MacWebBrowser(path: browserID)
		}
		return MacWebBrowser(bundleIdentifier: browserID)
	}

	/// Opens a URL in the default browser.
	///
	/// - Parameters:
	///   - urlString: The URL to open.
	///   - invert: Whether to invert the "open in background in browser" preference
	static func open(_ urlString: String, invertPreference invert: Bool = false) {
		// Opens according to prefs.
		open(urlString, inBackground: invert ? !AppDefaults.openInBrowserInBackground : AppDefaults.openInBrowserInBackground)
	}

	/// Opens a URL in the default browser.
	///
	/// - Parameters:
	///   - urlString: The URL to open.
	///   - inBackground: Whether to open the URL in the background or not.
	/// - Note: Some browsers (specifically Chromium-derived ones) will ignore the request
	///   to open in the background.
	static func open(_ urlString: String, inBackground: Bool) {
		guard let url = URL(string: urlString), let preparedURL = url.preparedForOpeningInBrowser() else { return }

		// Non-web links (mailto, magnet) go to the system handler, not a browser.
		guard preparedURL.isHTTPOrHTTPSURL() else {
			NSWorkspace.shared.open(preparedURL)
			return
		}

		let configuration = NSWorkspace.OpenConfiguration()
		configuration.requiresUniversalLinks = true
		configuration.promptsUserIfNeeded = false
		if inBackground {
			configuration.activates = false
		}

		NSWorkspace.shared.open(preparedURL, configuration: configuration) { _, error in
			Task { @MainActor in
				guard error != nil else {
					return
				}
				if let defaultBrowser = defaultBrowser {
					defaultBrowser.openURL(url, inBackground: inBackground)
				} else {
					MacWebBrowser.openURL(url, inBackground: inBackground)
				}
			}
		}
	}
}

extension Browser {

	/// Opens URLs in the default browser, asking first if there are a lot of them.
	///
	/// - Parameters:
	///   - urlStrings: The URLs to open.
	///   - inBackground: Whether to open the URLs in the background or not.
	///   - window: The window for the confirmation sheet.
	static func open(_ urlStrings: [String], inBackground: Bool, window: NSWindow) {
		guard urlStrings.count > maximumLinksToOpenWithoutConfirming else {
			openWithoutConfirming(urlStrings, inBackground: inBackground)
			return
		}

		let alert = confirmationAlert(articleCount: urlStrings.count)
		alert.beginSheetModal(for: window) { response in
			guard response == .alertFirstButtonReturn else {
				return
			}
			openWithoutConfirming(urlStrings, inBackground: inBackground)
		}
	}

	static var titleForOpenInBrowserInverted: String {
		let openInBackgroundPref = AppDefaults.openInBrowserInBackground

		return openInBackgroundPref ?
			NSLocalizedString("Open in Browser in Foreground", comment: "Open in Browser in Foreground menu item title") :
			NSLocalizedString("Open in Browser in Background", comment: "Open in Browser in Background menu item title")
	}
}

private extension Browser {

	static func openWithoutConfirming(_ urlStrings: [String], inBackground: Bool) {
		for urlString in urlStrings {
			open(urlString, inBackground: inBackground)
		}
	}

	static func confirmationAlert(articleCount: Int) -> NSAlert {
		let alert = NSAlert()
		alert.messageText = NSLocalizedString("Open in Browser", comment: "Open in Browser")
		let localizedInformativeText = NSLocalizedString("Are you sure you want to open %d articles in your browser?", comment: "Open in Browser confirmation text")
		alert.informativeText = NSString.localizedStringWithFormat(localizedInformativeText as NSString, articleCount) as String
		alert.addButton(withTitle: NSLocalizedString("Open", comment: "Open"))
		alert.addButton(withTitle: NSLocalizedString("Cancel", comment: "Cancel button"))
		return alert
	}
}
