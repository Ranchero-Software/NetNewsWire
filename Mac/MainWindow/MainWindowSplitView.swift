//
//  MainWindowSplitView.swift
//  NetNewsWire
//
//  Created by Brent Simmons on 12/10/26.
//

import AppKit

/// A main window split view. Its dividers stay within the safe area, so they don’t run under the toolbar or status bar
/// when the split view extends under them.
final class MainWindowSplitView: NSSplitView {

	override func drawDivider(in rect: NSRect) {
		super.drawDivider(in: rect.intersection(safeAreaRect))
	}
}
