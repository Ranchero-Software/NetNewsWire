//
//  DetailViewController.swift
//  NetNewsWire
//
//  Created by Brent Simmons on 7/26/15.
//  Copyright © 2015 Ranchero Software, LLC. All rights reserved.
//

import Foundation
import WebKit
import RSCore
import Articles
import ArticleExtractor
import RSWeb

enum DetailState: Equatable {
	case noSelection
	case multipleSelection
	case loading
	case article(Article, CGFloat?)
	case extracted(Article, ExtractedArticle, CGFloat?)
}

@MainActor protocol DetailViewControllerDelegate: AnyObject {
	func detailViewController(_ detailViewController: DetailViewController, mouseoverLinkDidChange link: String?)
}

final class DetailViewController: NSViewController, WKUIDelegate {

	@IBOutlet var containerView: DetailContainerView!
	@IBOutlet var linkOverlayView: DetailLinkOverlayView!

	weak var delegate: DetailViewControllerDelegate?

	/// Whether the hovered link shows in the floating overlay. The delegate gets the hovered link either way.
	var showsMouseoverLinkOverlay = true {
		didSet {
			if showsMouseoverLinkOverlay != oldValue {
				updateMouseoverLinkOverlay()
			}
		}
	}

	private lazy var regularWebViewController = createWebViewController()
	private var searchWebViewController: DetailWebViewController?

	var windowState: DetailWindowState {
		currentWebViewController.windowState
	}

	private var currentWebViewController: DetailWebViewController! {
		didSet {
			let webview = currentWebViewController.view
			if containerView.contentView === webview {
				return
			}
			mouseoverLink = nil
			containerView.contentView = webview
		}
	}

	private var mouseoverLink: String? {
		didSet {
			guard mouseoverLink != oldValue else {
				return
			}
			updateMouseoverLinkOverlay()
			delegate?.detailViewController(self, mouseoverLinkDidChange: mouseoverLink)
		}
	}

	private var currentSourceMode: TimelineSourceMode = .regular {
		didSet {
			currentWebViewController = webViewController(for: currentSourceMode)
		}
	}

	private var detailStateForRegular: DetailState = .noSelection {
		didSet {
			webViewController(for: .regular).state = detailStateForRegular
		}
	}

	private var detailStateForSearch: DetailState = .noSelection {
		didSet {
			webViewController(for: .search).state = detailStateForSearch
		}
	}

	convenience init() {
		self.init(nibName: "DetailView", bundle: nil)
	}

	@objc func handleToolbarBackgroundDidChange(_ notification: Notification) {
		containerView.updateContentViewTop()
	}

	override func viewDidLoad() {
		containerView.pinTopAndBottomConstraintsToSafeArea()
		NotificationCenter.default.addObserver(self, selector: #selector(handleToolbarBackgroundDidChange(_:)), name: .toolbarBackgroundDidChange, object: nil)
		currentWebViewController = regularWebViewController
		updateMouseoverLinkOverlay()
	}

	// MARK: - API

	func setState(_ state: DetailState, mode: TimelineSourceMode) {
		switch mode {
		case .regular:
			detailStateForRegular = state
		case .search:
			detailStateForSearch = state
		}
	}

	func state(for mode: TimelineSourceMode) -> DetailState {
		switch mode {
		case .regular:
			detailStateForRegular
		case .search:
			detailStateForSearch
		}
	}

	func showDetail(for mode: TimelineSourceMode) {
		currentSourceMode = mode
	}

	func stopMediaPlayback() {
		currentWebViewController.stopMediaPlayback()
	}

	func fetchSelectedHTML(_ completion: @escaping (String?) -> Void) {
		currentWebViewController.fetchSelectedHTML(completion)
	}

	func canScrollDown() async -> Bool {
		await currentWebViewController.canScrollDown()
	}

	func canScrollUp() async -> Bool {
		await currentWebViewController.canScrollUp()
	}

	override func scrollPageDown(_ sender: Any?) {
		currentWebViewController.scrollPageDown(sender)
	}

	override func scrollPageUp(_ sender: Any?) {
		currentWebViewController.scrollPageUp(sender)
	}

	// MARK: - Navigation

	func focus() {
		guard let window = currentWebViewController.webView.window else {
			return
		}
		window.makeFirstResponderUnlessDescendantIsFirstResponder(currentWebViewController.webView)
	}
}

// MARK: - DetailWebViewControllerDelegate

extension DetailViewController: DetailWebViewControllerDelegate {

	func mouseDidEnter(_ detailWebViewController: DetailWebViewController, link: String) {
		guard !link.isEmpty, detailWebViewController === currentWebViewController else {
			return
		}
		mouseoverLink = link
	}

	func mouseDidExit(_ detailWebViewController: DetailWebViewController) {
		guard detailWebViewController === currentWebViewController else {
			return
		}
		mouseoverLink = nil
	}
}

// MARK: - Private

private extension DetailViewController {

	func updateMouseoverLinkOverlay() {
		guard isViewLoaded else {
			return
		}
		linkOverlayView.mouseoverLink = showsMouseoverLinkOverlay ? mouseoverLink : nil
	}

	func createWebViewController() -> DetailWebViewController {
		let controller = DetailWebViewController()
		controller.delegate = self
		controller.state = .noSelection
		return controller
	}

	func webViewController(for mode: TimelineSourceMode) -> DetailWebViewController {
		switch mode {
		case .regular:
			return regularWebViewController
		case .search:
			if searchWebViewController == nil {
				searchWebViewController = createWebViewController()
			}
			return searchWebViewController!
		}
	}
}
