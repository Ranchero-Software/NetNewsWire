//
//  WebViewController.swift
//  NetNewsWire-iOS
//
//  Created by Maurice Parker on 12/28/19.
//  Copyright © 2019 Ranchero Software. All rights reserved.
//

import UIKit
@preconcurrency import WebKit
import RSCore
import RSWeb
import Account
import Articles
import ArticleExtractor
import SafariServices
import MessageUI
import Images

@MainActor protocol WebViewControllerDelegate: AnyObject {
	func webViewController(_: WebViewController, articleExtractorButtonStateDidUpdate: ArticleExtractorButtonState)
}

final class WebViewController: UIViewController {

	private static let arrowKeyScrollDistance: CGFloat = 60

	private struct MessageName {
		static let imageWasClicked = "imageWasClicked"
		static let imageWasShown = "imageWasShown"
		static let showFeedInspector = "showFeedInspector"
		static let mediaSourceURLs = "mediaSourceURLs"
	}

	private var topShowBarsView: UIView!
	private var bottomShowBarsView: UIView!
	private var topShowBarsViewConstraint: NSLayoutConstraint!
	private var bottomShowBarsViewConstraint: NSLayoutConstraint!

	private var webView: ArticleWebView? {
		return view.subviews[0] as? ArticleWebView
	}

	/// The navigation controller whose navigation bar is on screen. On iPhone the collapsed split view
	/// nests each column’s navigation controller inside the sidebar’s.
	private var outermostNavigationController: UINavigationController? {
		var result = navigationController
		while let parentNavigationController = result?.navigationController {
			result = parentNavigationController
		}
		return result
	}

	private var webViewProcessDidTerminate = false

	private lazy var contextMenuInteraction = UIContextMenuInteraction(delegate: self)
	private var isFullScreenAvailable: Bool {
		return AppDefaults.articleFullscreenAvailable && traitCollection.userInterfaceIdiom == .phone
	}
	private lazy var articleIconSchemeHandler = ArticleIconSchemeHandler(coordinator: coordinator)
	private lazy var transition = ImageTransition(controller: self)
	private var imageDownloadTask: Task<Void, Never>?
	private var mediaSourceURLs = Set<String>()
	private var clickedImageCompletion: (() -> Void)?

	private var articleExtractor: ArticleExtractor?
	var extractedArticle: ExtractedArticle? {
		didSet {
			windowScrollY = 0
		}
	}
	var isShowingExtractedArticle = false {
		didSet {
			if AppDefaults.isShowingExtractedArticle != isShowingExtractedArticle {
				AppDefaults.isShowingExtractedArticle = isShowingExtractedArticle
			}
		}
	}

	var articleExtractorButtonState: ArticleExtractorButtonState = .off {
		didSet {
			delegate?.webViewController(self, articleExtractorButtonStateDidUpdate: articleExtractorButtonState)
		}
	}

	weak var coordinator: SceneCoordinator!
	weak var delegate: WebViewControllerDelegate?

	private(set) var article: Article?

	let scrollPositionQueue = CoalescingQueue(name: "Article Scroll Position", interval: 0.3, maxInterval: 0.3)
	var windowScrollY = 0 {
		didSet {
			if windowScrollY != AppDefaults.articleWindowScrollY {
				AppDefaults.articleWindowScrollY = windowScrollY
			}
		}
	}
	private var restoreWindowScrollY: Int?
	private var isChangingSize = false
	private var lastLayoutWidth: CGFloat = 0
	private var isArticleContentJavascriptEnabled = AppDefaults.isArticleContentJavascriptEnabled

	override func viewDidLoad() {
		super.viewDidLoad()

		// Shows through the transparent web view until the article paints.
		// <https://github.com/Ranchero-Software/NetNewsWire/issues/5587>
		view.backgroundColor = .systemBackground

		NotificationCenter.default.addObserver(self, selector: #selector(handleFeedIconImageDidChange(_:)), name: .feedIconImageDidChange, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(handleGrayscaleIconsDidChange(_:)), name: .grayscaleIconsDidChange, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(handleAuthorAvatarImageDidChange(_:)), name: .authorAvatarImageDidChange, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(currentArticleThemeDidChangeNotification(_:)), name: .CurrentArticleThemeDidChangeNotification, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(handleSceneDidEnterBackground(_:)), name: UIScene.didEnterBackgroundNotification, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(handleUserDefaultsDidChange(_:)), name: UserDefaults.didChangeNotification, object: nil)

		// Configure the tap zones
		configureTopShowBarsView()
		configureBottomShowBarsView()

		loadWebView()
	}

	override func viewSafeAreaInsetsDidChange() {
		super.viewSafeAreaInsetsDidChange()
		if isFullScreenAvailable && AppDefaults.logicalArticleFullscreenEnabled {
			updateBottomSafeAreaForFullScreen()
		}
	}

	override func viewWillTransition(to size: CGSize, with coordinator: UIViewControllerTransitionCoordinator) {
		super.viewWillTransition(to: size, with: coordinator)
		beginSizeChange(coordinator: coordinator)
	}

	override func viewDidLayoutSubviews() {
		super.viewDidLayoutSubviews()

		// Split view display mode changes and full-screen modal dismissals change the
		// article’s width without calling viewWillTransition.
		// <https://github.com/Ranchero-Software/NetNewsWire/issues/5542>
		let width = view.safeAreaLayoutGuide.layoutFrame.width
		if lastLayoutWidth > 0 && width != lastLayoutWidth {
			beginSizeChange(coordinator: transitionCoordinator)
		}
		lastLayoutWidth = width
	}

	override func viewWillDisappear(_ animated: Bool) {
		super.viewWillDisappear(animated)
		findInteraction?.dismissFindNavigator()
		// Pause in-flight media before the view goes away. Leaving a video playing during
		// dismissal lets WebKit's full-screen entry continuation fire on a stale view
		// hierarchy and trip a RELEASE_ASSERT in WebFullScreenManagerProxy on iOS 26.
		stopWebViewActivity()
	}

	// MARK: Notifications

	@objc func handleSceneDidEnterBackground(_ notification: Notification) {
		// The share sheet is a popover on iPad. Opening the article in another browser
		// from it backgrounds NetNewsWire mid-presentation, orphaning the popover so it
		// can't be dismissed by tapping outside on return. Dismiss it on backgrounding. (#4269)
		if presentedViewController is UIActivityViewController {
			dismiss(animated: false)
		}
	}

	@objc func handleFeedIconImageDidChange(_ notification: Notification) {
		reloadArticleImageIfNeeded(notification)
	}

	@objc func handleAuthorAvatarImageDidChange(_ notification: Notification) {
		reloadArticleImageIfNeeded(notification)
	}

	@objc func handleGrayscaleIconsDidChange(_ notification: Notification) {
		reloadArticleImage()
	}

	@objc func currentArticleThemeDidChangeNotification(_ note: Notification) {
		loadWebView()
	}

	@objc nonisolated func handleUserDefaultsDidChange(_ note: Notification) {
		Task { @MainActor in
			self.userDefaultsDidChange()
		}
	}

	private func userDefaultsDidChange() {
		guard isArticleContentJavascriptEnabled != AppDefaults.isArticleContentJavascriptEnabled else {
			return
		}
		isArticleContentJavascriptEnabled = AppDefaults.isArticleContentJavascriptEnabled
		loadWebView()
	}

	// MARK: Actions

	@objc func showBars(_ sender: Any) {
		showBars()
	}

	// MARK: API

	func setArticle(_ article: Article?, updateView: Bool = true) {
		stopArticleExtractor()

		if article != self.article {
			// The find bar must not stay attached to the previous article.
			findInteraction?.dismissFindNavigator()
			self.article = article
			// A restoration offset belongs only to the article it was saved for.
			// <https://github.com/Ranchero-Software/NetNewsWire/issues/5243>
			restoreWindowScrollY = nil
			if updateView {
				if article?.feed?.readerViewAlwaysEnabled == true {
					startArticleExtractor()
				}
				windowScrollY = 0
				loadWebView()
			}
		}
	}

	func setScrollPosition(isShowingExtractedArticle: Bool, articleWindowScrollY: Int) {
		if isShowingExtractedArticle {
			switch articleExtractor?.state {
			case .ready:
				restoreWindowScrollY = articleWindowScrollY
				startArticleExtractor()
			case .complete:
				windowScrollY = articleWindowScrollY
				loadWebView()
			case .processing:
				restoreWindowScrollY = articleWindowScrollY
			default:
				restoreWindowScrollY = articleWindowScrollY
				startArticleExtractor()
			}
		} else {
			windowScrollY = articleWindowScrollY
			loadWebView()
		}
	}

	func canScrollDown() -> Bool {
		guard let webView = webView else { return false }
		return webView.scrollView.contentOffset.y < finalScrollPosition(scrollingUp: false)
	}

	func canScrollUp() -> Bool {
		guard let webView = webView else { return false }
		return webView.scrollView.contentOffset.y > finalScrollPosition(scrollingUp: true)
	}

	private func scrollPage(up scrollingUp: Bool) {
		guard let webView, let windowScene = webView.window?.windowScene else {
			return
		}

		let overlap = 2 * UIFont.systemFont(ofSize: UIFont.systemFontSize).lineHeight * windowScene.screen.scale
		let scrollDistance = webView.scrollView.layoutMarginsGuide.layoutFrame.height - overlap
		scroll(up: scrollingUp, distance: scrollDistance)
	}

	private func scroll(up scrollingUp: Bool, distance scrollDistance: CGFloat) {
		guard let webView else {
			return
		}

		let scrollToY: CGFloat = {
			let fullScroll = webView.scrollView.contentOffset.y + (scrollingUp ? -scrollDistance : scrollDistance)
			let final = finalScrollPosition(scrollingUp: scrollingUp)
			return (scrollingUp ? fullScroll > final : fullScroll < final) ? fullScroll : final
		}()

		let convertedPoint = self.view.convert(CGPoint(x: 0, y: 0), to: webView.scrollView)
		let scrollToPoint = CGPoint(x: convertedPoint.x, y: scrollToY)
		webView.scrollView.setContentOffset(scrollToPoint, animated: true)
	}

	func scrollPageDown() {
		scrollPage(up: false)
	}

	func scrollPageUp() {
		scrollPage(up: true)
	}

	func scrollLineDown() {
		scroll(up: false, distance: Self.arrowKeyScrollDistance)
	}

	func scrollLineUp() {
		scroll(up: true, distance: Self.arrowKeyScrollDistance)
	}

	func hideClickedImage() {
		webView?.evaluateJavaScript("hideClickedImage();")
	}

	func showClickedImage(completion: @escaping () -> Void) {
		clickedImageCompletion = completion
		webView?.evaluateJavaScript("showClickedImage();")
	}

	func fullReload() {
		loadWebView(replaceExistingWebView: true)
	}

	func showBars(animated: Bool = true) {
		AppDefaults.articleFullscreenEnabled = false
		restoreBars(animated: animated)
	}

	/// Shows the bars without leaving full screen mode, so the next article still opens full screen.
	func restoreBars(animated: Bool) {
		coordinator.showStatusBar()
		topShowBarsViewConstraint?.constant = 0
		bottomShowBarsViewConstraint?.constant = 0
		setBarsHidden(false, animated: animated)
		additionalSafeAreaInsets.bottom = 0
		setBottomScrollEdgeEffectHidden(false)
		configureContextMenuInteraction()
	}

	func hideBars() {
		if isFullScreenAvailable {
			AppDefaults.articleFullscreenEnabled = true
			coordinator.hideStatusBar()
			topShowBarsViewConstraint?.constant = -44.0
			bottomShowBarsViewConstraint?.constant = 44.0
			setBarsHidden(true, animated: true)
			setBottomScrollEdgeEffectHidden(true)
			configureContextMenuInteraction()
		}
	}

	/// Skips calls that wouldn’t change anything.
	private func setBarsHidden(_ hidden: Bool, animated: Bool) {
		if let outermostNavigationController, outermostNavigationController.isNavigationBarHidden != hidden {
			outermostNavigationController.setNavigationBarHidden(hidden, animated: animated)
		}
		if let navigationController, navigationController.isToolbarHidden != hidden {
			navigationController.setToolbarHidden(hidden, animated: animated)
		}
	}

	func toggleArticleExtractor() {

		guard let article = article else {
			return
		}

		guard articleExtractor?.state != .processing else {
			stopArticleExtractor()
			loadWebView()
			return
		}

		guard !isShowingExtractedArticle else {
			isShowingExtractedArticle = false
			loadWebView()
			articleExtractorButtonState = .off
			return
		}

		if let articleExtractor = articleExtractor {
			if article.preferredLink == articleExtractor.articleLink {
				isShowingExtractedArticle = true
				loadWebView()
				articleExtractorButtonState = .on
			}
		} else {
			startArticleExtractor()
		}

	}

	func stopArticleExtractorIfProcessing() {
		if articleExtractor?.state == .processing {
			stopArticleExtractor()
		}
	}

	func stopWebViewActivity() {
		imageDownloadTask?.cancel()
		imageDownloadTask = nil
		guard let webView = webView else {
			return
		}
		// Resetting iframe src during an element-fullscreen transition triggers a WebKit
		// RELEASE_ASSERT. Exit fullscreen first.
		// <https://github.com/Ranchero-Software/NetNewsWire/issues/5382>
		if webView.fullscreenState != .notInFullscreen {
			webView.closeAllMediaPresentations { [weak self] in
				guard let self else {
					return
				}
				self.stopMediaPlayback(webView)
				self.cancelImageLoad(webView)
			}
		} else {
			stopMediaPlayback(webView)
			cancelImageLoad(webView)
		}
	}

	func showActivityDialog(popOverBarButtonItem: UIBarButtonItem? = nil) {
		guard let url = article?.preferredURL else { return }
		let activityViewController = UIActivityViewController(url: url, title: article?.title, applicationActivities: [FindInArticleActivity(), OpenInBrowserActivity()])
		activityViewController.popoverPresentationController?.barButtonItem = popOverBarButtonItem
		present(activityViewController, animated: true)
	}

	func openInAppBrowser() {
		guard let url = article?.preferredURL else { return }
		if AppDefaults.useSystemBrowser {
			UIApplication.shared.open(url, options: [:])
		} else {
			openURLInSafariViewController(url)
		}
	}
}

// MARK: ArticleExtractorDelegate

extension WebViewController: ArticleExtractorDelegate {

	func articleExtractionDidFail(with: Error) {
		guard articleExtractor != nil else {
			return
		}
		stopArticleExtractor()
		articleExtractorButtonState = .error
		loadWebView()
	}

	func articleExtractionDidComplete(extractedArticle: ExtractedArticle) {
		guard let articleExtractor, articleExtractor.state != .cancelled else {
			return
		}
		self.extractedArticle = extractedArticle
		if let restoreWindowScrollY = restoreWindowScrollY {
			windowScrollY = restoreWindowScrollY
			self.restoreWindowScrollY = nil
		}
		isShowingExtractedArticle = true
		loadWebView()
		articleExtractorButtonState = .on
	}

}

// MARK: UIContextMenuInteractionDelegate

extension WebViewController: UIContextMenuInteractionDelegate {
    func contextMenuInteraction(_ interaction: UIContextMenuInteraction, configurationForMenuAtLocation location: CGPoint) -> UIContextMenuConfiguration? {

		return UIContextMenuConfiguration(identifier: nil, previewProvider: contextMenuPreviewProvider) { [weak self] _ in
			guard let self = self else { return nil }

			var menus = [UIMenu]()

			var navActions = [UIAction]()
			if let action = self.prevArticleAction() {
				navActions.append(action)
			}
			if let action = self.nextArticleAction() {
				navActions.append(action)
			}
			if !navActions.isEmpty {
				menus.append(UIMenu(title: "", options: .displayInline, children: navActions))
			}

			var toggleActions = [UIAction]()
			if let action = self.toggleReadAction() {
				toggleActions.append(action)
			}
			toggleActions.append(self.toggleStarredAction())
			menus.append(UIMenu(title: "", options: .displayInline, children: toggleActions))

			if let action = self.nextUnreadArticleAction() {
				menus.append(UIMenu(title: "", options: .displayInline, children: [action]))
			}

			menus.append(UIMenu(title: "", options: .displayInline, children: [self.toggleArticleExtractorAction()]))
			menus.append(UIMenu(title: "", options: .displayInline, children: [self.shareAction()]))

			return UIMenu(title: "", children: menus)
        }
    }

	func contextMenuInteraction(_ interaction: UIContextMenuInteraction, willPerformPreviewActionForMenuWith configuration: UIContextMenuConfiguration, animator: UIContextMenuInteractionCommitAnimating) {
		coordinator.showBrowserForCurrentArticle()
	}

}

// MARK: WKNavigationDelegate

extension WebViewController: WKNavigationDelegate {

	func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
		for (index, view) in view.subviews.enumerated() {
			if index != 0, let oldWebView = view as? ArticleWebView {
				oldWebView.removeFromSuperview()
			}
		}
	}

	func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction, preferences: WKWebpagePreferences, decisionHandler: @escaping @MainActor @Sendable (WKNavigationActionPolicy, WKWebpagePreferences) -> Void) {

		preferences.allowsContentJavaScript = WebViewConfiguration.allowsContentJavaScript(for: article)

		// Block an iframe’s script from navigating the whole article view (frame-busting).
		// Link taps inside an iframe still go through the link handling below.
		// sourceFrame is declared non-optional but has been reported nil for app-initiated loads.
		// <https://github.com/Ranchero-Software/NetNewsWire/issues/5543>
		let sourceFrame: WKFrameInfo? = navigationAction.sourceFrame
		if navigationAction.navigationType != .linkActivated, let targetFrame = navigationAction.targetFrame, targetFrame.isMainFrame, let sourceFrame, !sourceFrame.isMainFrame {
			decisionHandler(.cancel, preferences)
			return
		}

		if navigationAction.navigationType == .linkActivated {
			guard let url = navigationAction.request.url else {
				decisionHandler(.allow, preferences)
				return
			}

			// WebKit reports a tap on a not-yet-loaded video’s controls as a link activation
			// targeting the media source. The tap already operates the control — don’t open a browser.
			// <https://github.com/Ranchero-Software/NetNewsWire/issues/3788>
			if mediaSourceURLs.contains(url.absoluteString) {
				decisionHandler(.cancel, preferences)
				return
			}

			let components = URLComponents(url: url, resolvingAgainstBaseURL: false)
			if components?.scheme == "http" || components?.scheme == "https" {
				decisionHandler(.cancel, preferences)
				if AppDefaults.useSystemBrowser {
					UIApplication.shared.open(url, options: [:])
				} else {
					UIApplication.shared.open(url, options: [.universalLinksOnly: true]) { didOpen in
						guard didOpen == false else {
							return
						}
						self.openURLInSafariViewController(url)
					}
				}

			} else if components?.scheme == "mailto" {
				decisionHandler(.cancel, preferences)

				guard let emailAddress = url.percentEncodedEmailAddress else {
					return
				}

				if UIApplication.shared.canOpenURL(emailAddress) {
					UIApplication.shared.open(emailAddress, options: [.universalLinksOnly: false], completionHandler: nil)
				} else {
					let alert = UIAlertController(title: NSLocalizedString("Error", comment: "Error"), message: NSLocalizedString("This device cannot send emails.", comment: "This device cannot send emails."), preferredStyle: .alert)
					alert.addAction(.init(title: NSLocalizedString("Dismiss", comment: "Dismiss"), style: .cancel, handler: nil))
					self.present(alert, animated: true, completion: nil)
				}
			} else if components?.scheme == "tel" {
				decisionHandler(.cancel, preferences)

				if UIApplication.shared.canOpenURL(url) {
					UIApplication.shared.open(url, options: [.universalLinksOnly: false], completionHandler: nil)
				}

			} else if let externalURL = url.preparedForOpeningInExternalApplication(excluding: [ArticleRenderer.imageIconScheme, ArticleRenderer.articleImageScheme]) {
				decisionHandler(.cancel, preferences)
				UIApplication.shared.open(externalURL, options: [:], completionHandler: nil)
			} else {
				decisionHandler(url.scheme == nil ? .allow : .cancel, preferences)
			}
		} else {
			decisionHandler(.allow, preferences)
		}
	}

	func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
		webViewProcessDidTerminate = true
		fullReload()
	}

}

// MARK: WKUIDelegate

extension WebViewController: WKUIDelegate {

	func webView(_ webView: WKWebView, contextMenuForElement elementInfo: WKContextMenuElementInfo, willCommitWithAnimator animator: UIContextMenuInteractionCommitAnimating) {
		// We need to have at least an unimplemented WKUIDelegate assigned to the WKWebView.  This makes the
		// link preview launch Safari when the link preview is tapped.  In theory, you should be able to get
		// the link from the elementInfo above and transition to SFSafariViewController instead of launching
		// Safari.  As the time of this writing, the link in elementInfo is always nil.  ¯\_(ツ)_/¯
	}

	func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration, for navigationAction: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
		guard let url = navigationAction.request.url else {
			return nil
		}

		openURL(url)
		return nil
	}

}

// MARK: WKScriptMessageHandler

extension WebViewController: WKScriptMessageHandler {

	func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
		switch message.name {
		case MessageName.imageWasShown:
			clickedImageCompletion?()
		case MessageName.imageWasClicked:
			imageWasClicked(body: message.body as? String)
		case MessageName.showFeedInspector:
			if let feed = article?.feed {
				coordinator.showFeedInspector(for: feed)
			}
		case MessageName.mediaSourceURLs:
			mediaSourceURLs = Set((message.body as? [String]) ?? [])
		default:
			return
		}
	}

}

// MARK:

extension WebViewController: UIScrollViewDelegate {

	func scrollViewDidScroll(_ scrollView: UIScrollView) {
		guard !isChangingSize else {
			return
		}
		scrollPositionQueue.add(self, #selector(scrollPositionDidChange))
	}

	@objc func scrollPositionDidChange() {
		guard !isChangingSize else {
			return
		}
		let articleIDWhenAsked = article?.articleID
		webView?.evaluateJavaScript("recordScrollAnchor(); window.scrollY") { (scrollY, error) in
			guard error == nil else {
				return
			}
			// A late callback must not record the previous article’s offset.
			// <https://github.com/Ranchero-Software/NetNewsWire/issues/5243>
			guard articleIDWhenAsked == self.article?.articleID else {
				return
			}
			let javascriptScrollY = scrollY as? Int ?? 0
			// I don't know why this value gets returned sometimes, but it is in error
			guard javascriptScrollY != 33554432 else {
				return
			}
			self.windowScrollY = javascriptScrollY
		}
	}
}

// MARK: JSON

private struct ImageClickMessage: Codable {
	let x: Float
	let y: Float
	let width: Float
	let height: Float
	let imageTitle: String?
	let imageURL: String // The <img>’s src, which may be a routed timeline image
}

// MARK: Private

private extension WebViewController {

	func loadWebView(replaceExistingWebView: Bool = false) {
		guard isViewLoaded else { return }

		// Never render into a web view whose content process died — the load
		// can fail silently, leaving the article view blank.
		if !replaceExistingWebView, !webViewProcessDidTerminate, let webView = webView {
			self.renderPage(webView)
			return
		}

		webViewProcessDidTerminate = false
		installWebView(ArticleWebView(articleIconSchemeHandler: articleIconSchemeHandler))
	}

	func installWebView(_ webView: ArticleWebView) {
		// Add the webview
		webView.translatesAutoresizingMaskIntoConstraints = false
		view.insertSubview(webView, at: 0)
		NSLayoutConstraint.activate([
			view.leadingAnchor.constraint(equalTo: webView.leadingAnchor),
			view.trailingAnchor.constraint(equalTo: webView.trailingAnchor),
			view.topAnchor.constraint(equalTo: webView.topAnchor),
			view.bottomAnchor.constraint(equalTo: webView.bottomAnchor)
		])

		// UISplitViewController reports the wrong size to WKWebView which can cause horizontal
		// rubberbanding on the iPad.  This interferes with our UIPageViewController preventing
		// us from easily swiping between WKWebViews.  This hack fixes that.
		webView.scrollView.contentInset = UIEdgeInsets(top: 0, left: -1, bottom: 0, right: 0)

		webView.scrollView.setZoomScale(1.0, animated: false)

		view.setNeedsLayout()
		view.layoutIfNeeded()

		// Configure the webview
		webView.navigationDelegate = self
		webView.uiDelegate = self
		webView.scrollView.delegate = self
		configureContextMenuInteraction()

		// Add handlers
		webView.configuration.userContentController.add(WrapperScriptMessageHandler(self), name: MessageName.imageWasClicked)
		webView.configuration.userContentController.add(WrapperScriptMessageHandler(self), name: MessageName.imageWasShown)
		webView.configuration.userContentController.add(WrapperScriptMessageHandler(self), name: MessageName.showFeedInspector)
		webView.configuration.userContentController.add(WrapperScriptMessageHandler(self), name: MessageName.mediaSourceURLs)

		renderPage(webView)
	}

	func renderPage(_ webView: ArticleWebView?) {
		guard let webView = webView else { return }

		// Rendering during an element-fullscreen transition triggers a WebKit
		// RELEASE_ASSERT. Exit fullscreen first — the strong webView capture
		// keeps it alive until then.
		// <https://github.com/Ranchero-Software/NetNewsWire/issues/5382>
		if webView.fullscreenState != .notInFullscreen {
			webView.closeAllMediaPresentations { [weak self] in
				self?.renderPage(webView)
			}
			return
		}

		let theme = ArticleThemesManager.shared.currentTheme
		let rendering: ArticleRenderer.Rendering

		if let articleExtractor = articleExtractor, articleExtractor.state == .processing {
			rendering = ArticleRenderer.loadingHTML(theme: theme)
		} else if let articleExtractor = articleExtractor, articleExtractor.state == .failedToParse, let article = article {
			rendering = ArticleRenderer.articleHTML(article: article, theme: theme, routesThumbnailImages: true)
		} else if let article = article, let extractedArticle = extractedArticle {
			if isShowingExtractedArticle {
				rendering = ArticleRenderer.articleHTML(article: article, extractedArticle: extractedArticle, theme: theme, routesThumbnailImages: true)
			} else {
				rendering = ArticleRenderer.articleHTML(article: article, theme: theme, routesThumbnailImages: true)
			}
		} else if let article = article {
			rendering = ArticleRenderer.articleHTML(article: article, theme: theme, routesThumbnailImages: true)
		} else {
			rendering = ArticleRenderer.noSelectionHTML(theme: theme)
		}

		let html = ArticleRenderer.pageHTML(rendering, windowScrollY: windowScrollY)

		// Uncomment when you want to debug HTML and CSS for an article.
		// If you’re running in the simulator, this will write the file to a location on your Mac.
//		let debugFolderURL = AppConfig.dataSubfolder(named: "debug")
//		let fileURL = debugFolderURL.appendingPathComponent("article.html")
//		try? html.write(to: fileURL, atomically: true, encoding: .utf8)
//		print("article.html written to \(fileURL.path)")

		WebViewConfiguration.addContentBlockingRules(to: webView)
		webView.loadHTMLString(html, baseURL: URL(string: rendering.baseURL))
	}

	/// Ignores mid-reflow offsets, then scrolls back to the reader’s place once the new width is in effect.
	private func beginSizeChange(coordinator: UIViewControllerTransitionCoordinator?) {
		guard !isChangingSize else {
			return
		}
		isChangingSize = true
		if let coordinator {
			coordinator.animate(alongsideTransition: nil) { [weak self] _ in
				self?.endSizeChange()
			}
		} else {
			DispatchQueue.main.async { [weak self] in
				self?.endSizeChange()
			}
		}
	}

	private func endSizeChange() {
		isChangingSize = false
		restoreScrollAnchor()
		scrollPositionDidChange()
	}

	/// Scrolls back to the element that was at the top of the viewport before the article
	/// reflowed, so rotating doesn't lose the reader's place.
	func restoreScrollAnchor() {
		webView?.evaluateJavaScript("restoreScrollAnchor();")
	}

	func finalScrollPosition(scrollingUp: Bool) -> CGFloat {
		guard let webView = webView else { return 0 }

		if scrollingUp {
			return -webView.scrollView.safeAreaInsets.top
		} else {
			return webView.scrollView.contentSize.height - webView.scrollView.bounds.height + webView.scrollView.safeAreaInsets.bottom
		}
	}

	func startArticleExtractor() {
		guard articleExtractor == nil else { return }
		if let link = article?.preferredLink, let extractor = ArticleExtractor(link, delegate: self) {
			extractor.process()
			articleExtractor = extractor
			articleExtractorButtonState = .animated
		}
	}

	func stopArticleExtractor() {
		articleExtractor?.cancel()
		articleExtractor = nil
		isShowingExtractedArticle = false
		articleExtractorButtonState = .off
	}

	/// Each reload draws and encodes the icon again, so icons for other feeds and authors are skipped.
	func reloadArticleImageIfNeeded(_ notification: Notification) {
		guard let article, article.mightShowIcon(in: notification) else {
			return
		}
		reloadArticleImage()
	}

	func reloadArticleImage() {
		guard let article else {
			return
		}

		var components = URLComponents()
		components.scheme = ArticleRenderer.imageIconScheme
		components.path = article.articleID

		if let imageSrc = components.string {
			webView?.evaluateJavaScript("reloadArticleImage(\"\(imageSrc)\")")
		}
	}

	func imageWasClicked(body: String?) {
		guard let webView, let body else { return }

		let data = Data(body.utf8)
		guard let clickMessage = try? JSONDecoder().decode(ImageClickMessage.self, from: data) else {
			return
		}

		guard let imageURL = URL(string: clickMessage.imageURL) else { return }

		imageDownloadTask?.cancel()
		imageDownloadTask = Task { [weak self] in
			var data: Data?
			// Only a correctly signed routed URL uses the timeline’s copy, so page content can’t claim one.
			if imageURL.scheme?.caseInsensitiveCompare(ArticleRenderer.articleImageScheme) == .orderedSame, let timelineImageURL = ArticleImageSchemeHandler.imageURL(imageURL) {
				data = try? await ThumbnailDownloader.shared.fullSizeImageData(url: timelineImageURL, feedName: nil, articleTitle: nil)
			} else {
				data = try? await Downloader.shared.download(imageURL, userAgentStyle: .browser).data
			}
			// A late completion must not present the viewer over a different article
			// or a returning app.
			guard !Task.isCancelled, let self, let data, !data.isEmpty,
				  let image = UIImage(data: data) else {
				return
			}
			self.showFullScreenImage(image: image, clickMessage: clickMessage, webView: webView)
		}
	}

	private func showFullScreenImage(image: UIImage, clickMessage: ImageClickMessage, webView: WKWebView) {

		let y = CGFloat(clickMessage.y) + webView.safeAreaInsets.top
		let rect = CGRect(x: CGFloat(clickMessage.x), y: y, width: CGFloat(clickMessage.width), height: CGFloat(clickMessage.height))
		transition.originFrame = webView.convert(rect, to: nil)

		if outermostNavigationController?.navigationBar.isHidden ?? false {
			transition.maskFrame = webView.convert(webView.frame, to: nil)
		} else {
			transition.maskFrame = webView.convert(webView.safeAreaLayoutGuide.layoutFrame, to: nil)
		}

		transition.originImage = image

		coordinator.showFullScreenImage(image: image, imageTitle: clickMessage.imageTitle, transition: transition)
	}

	func stopMediaPlayback(_ webView: WKWebView) {
		webView.evaluateJavaScript("stopMediaPlayback();")
	}

	func cancelImageLoad(_ webView: WKWebView) {
		webView.evaluateJavaScript("cancelImageLoad();")
	}

	func configureTopShowBarsView() {
		topShowBarsView = UIView()
		topShowBarsView.backgroundColor = .clear
		topShowBarsView.translatesAutoresizingMaskIntoConstraints = false
		view.addSubview(topShowBarsView)

		if AppDefaults.logicalArticleFullscreenEnabled {
			topShowBarsViewConstraint = view.topAnchor.constraint(equalTo: topShowBarsView.bottomAnchor, constant: -44.0)
		} else {
			topShowBarsViewConstraint = view.topAnchor.constraint(equalTo: topShowBarsView.bottomAnchor, constant: 0.0)
		}

		NSLayoutConstraint.activate([
			topShowBarsViewConstraint,
			view.leadingAnchor.constraint(equalTo: topShowBarsView.leadingAnchor),
			view.trailingAnchor.constraint(equalTo: topShowBarsView.trailingAnchor),
			topShowBarsView.heightAnchor.constraint(equalToConstant: 44.0)
		])
		topShowBarsView.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(showBars(_:))))
	}

	func configureBottomShowBarsView() {
		bottomShowBarsView = UIView()
		bottomShowBarsView.backgroundColor = .clear
		bottomShowBarsView.translatesAutoresizingMaskIntoConstraints = false
		view.addSubview(bottomShowBarsView)
		if AppDefaults.logicalArticleFullscreenEnabled {
			bottomShowBarsViewConstraint = view.bottomAnchor.constraint(equalTo: bottomShowBarsView.topAnchor, constant: 44.0)
		} else {
			bottomShowBarsViewConstraint = view.bottomAnchor.constraint(equalTo: bottomShowBarsView.topAnchor, constant: 0.0)
		}
		NSLayoutConstraint.activate([
			bottomShowBarsViewConstraint,
			view.leadingAnchor.constraint(equalTo: bottomShowBarsView.leadingAnchor),
			view.trailingAnchor.constraint(equalTo: bottomShowBarsView.trailingAnchor),
			bottomShowBarsView.heightAnchor.constraint(equalToConstant: 44.0)
		])
		bottomShowBarsView.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(showBars(_:))))
	}

	func updateBottomSafeAreaForFullScreen() {
		let rawBottom = view.safeAreaInsets.bottom - additionalSafeAreaInsets.bottom
		additionalSafeAreaInsets.bottom = -rawBottom
	}

	/// Hide or show the toolbar scroll edge effect at the bottom of the web view.
	///
	/// Hidden when entering fullscreen so a residual effect doesn't obscure the
	/// bottom of the article.
	///
	/// <https://github.com/Ranchero-Software/NetNewsWire/issues/5298>
	func setBottomScrollEdgeEffectHidden(_ hidden: Bool) {
		guard #available(iOS 26, *) else {
			return
		}
		guard let scrollView = webView?.scrollView else {
			return
		}
		scrollView.bottomEdgeEffect.isHidden = hidden
	}

	func configureContextMenuInteraction() {
		if isFullScreenAvailable {
			if outermostNavigationController?.isNavigationBarHidden ?? false {
				webView?.addInteraction(contextMenuInteraction)
			} else {
				webView?.removeInteraction(contextMenuInteraction)
			}
		}
	}

	func contextMenuPreviewProvider() -> UIViewController {
		let previewProvider = UIStoryboard.main.instantiateController(ofType: ContextMenuPreviewViewController.self)
		previewProvider.article = article
		return previewProvider
	}

	func prevArticleAction() -> UIAction? {
		guard coordinator.isPrevArticleAvailable else { return nil }
		let title = NSLocalizedString("Previous Article", comment: "Previous Article")
		return UIAction(title: title, image: Assets.Images.prevArticle) { [weak self] _ in
			self?.coordinator.selectPrevArticle()
		}
	}

	func nextArticleAction() -> UIAction? {
		guard coordinator.isNextArticleAvailable else { return nil }
		let title = NSLocalizedString("Next Article", comment: "Next Article")
		return UIAction(title: title, image: Assets.Images.nextArticle) { [weak self] _ in
			self?.coordinator.selectNextArticle()
		}
	}

	func toggleReadAction() -> UIAction? {
		guard let article = article, !article.status.read || article.isAvailableToMarkUnread else { return nil }

		let title = article.status.read ? NSLocalizedString("Mark as Unread", comment: "Command") : NSLocalizedString("Mark as Read", comment: "Command")
		let readImage = article.status.read ? Assets.Images.circleClosed : Assets.Images.circleOpen
		return UIAction(title: title, image: readImage) { [weak self] _ in
			self?.coordinator.toggleReadForCurrentArticle()
		}
	}

	func toggleStarredAction() -> UIAction {
		let starred = article?.status.starred ?? false
		let title = starred ? NSLocalizedString("Mark as Unstarred", comment: "Command") : NSLocalizedString("Mark as Starred", comment: "Command")
		let starredImage = starred ? Assets.Images.starOpen : Assets.Images.starClosed
		return UIAction(title: title, image: starredImage) { [weak self] _ in
			self?.coordinator.toggleStarredForCurrentArticle()
		}
	}

	func nextUnreadArticleAction() -> UIAction? {
		guard coordinator.isNextUnreadAvailable else { return nil }
		let title = NSLocalizedString("Next Unread Article", comment: "Next Unread Article")
		return UIAction(title: title, image: Assets.Images.nextUnread) { [weak self] _ in
			self?.coordinator.selectNextUnread()
		}
	}

	func toggleArticleExtractorAction() -> UIAction {
		let extracted = articleExtractorButtonState == .on
		let title = extracted ? NSLocalizedString("Show Feed Article", comment: "Show Feed Article") : NSLocalizedString("Show Reader View", comment: "Show Reader View")
		let extractorImage = extracted ? Assets.Images.articleExtractorOff : Assets.Images.articleExtractorOn
		return UIAction(title: title, image: extractorImage) { [weak self] _ in
			self?.toggleArticleExtractor()
		}
	}

	func shareAction() -> UIAction {
		let title = NSLocalizedString("Share", comment: "Share button")
		return UIAction(title: title, image: Assets.Images.share) { [weak self] _ in
			self?.showActivityDialog()
		}
	}

	// Web URLs fall back to the web view when no installed app opens them.
	func openURL(_ url: URL) {
		if let externalURL = url.preparedForOpeningInExternalApplication(excluding: [ArticleRenderer.imageIconScheme, ArticleRenderer.articleImageScheme]) {
			UIApplication.shared.open(externalURL, options: [:], completionHandler: nil)
			return
		}
		guard url.isHTTPOrHTTPSURL() || url.scheme?.lowercased() == "mailto" || url.scheme?.lowercased() == "tel" else {
			return
		}

		UIApplication.shared.open(url, options: [.universalLinksOnly: true]) { didOpen in
			assert(Thread.isMainThread)
			guard didOpen == false else {
				return
			}
			self.openURLInSafariViewController(url)
		}
	}

	func openURLInSafariViewController(_ url: URL) {
		guard let viewController = SFSafariViewController.safeSafariViewController(url) else {
			return
		}
		// Apply the resolved userInterfaceStyle before presenting to avoid a white flash in dark mode.
		// <https://github.com/Ranchero-Software/NetNewsWire/issues/5383>
		viewController.overrideUserInterfaceStyle = traitCollection.userInterfaceStyle
		viewController.delegate = self
		coordinator?.beganBrowsing(url: url)
		present(viewController, animated: true)
	}
}

// MARK: SFSafariViewControllerDelegate

extension WebViewController: @preconcurrency SFSafariViewControllerDelegate {

	func safariViewControllerDidFinish(_ controller: SFSafariViewController) {
		coordinator?.endedBrowsing()
	}
}

// MARK: Find in Article

extension WebViewController {

	var findInteraction: UIFindInteraction? {
		webView?.findInteraction
	}

	/// Whether the article has selected text to search for.
	var canUseSelectionForFind: Bool {
		webView?.canPerformAction(#selector(UIResponder.useSelectionForFind(_:)), withSender: nil) ?? false
	}

	func useSelectionForFind() {
		webView?.useSelectionForFind(nil)
	}
}
