//
//  TimelineSettingsViewController.swift
//  NetNewsWire-iOS
//
//  Created by Stuart Breckenridge on 27/01/2026.
//  Copyright © 2026 Ranchero Software. All rights reserved.
//

import UIKit
import Articles
import Images

final class TimelineSettingsViewController: UICollectionViewController {

	private enum Section: Int, CaseIterable {
		case general
		case hideReadArticles
		case layout
		case preview
		case previewWithThumbnail
		case previewWithFeedIcon
		case previewWithFeedIconAndThumbnail

		static let previews: [Section] = [.preview, .previewWithThumbnail, .previewWithFeedIcon, .previewWithFeedIconAndThumbnail]

		var showsFeedIcon: Bool {
			self == .previewWithFeedIcon || self == .previewWithFeedIconAndThumbnail
		}

		var showsThumbnail: Bool {
			self == .previewWithThumbnail || self == .previewWithFeedIconAndThumbnail
		}
	}

	private enum GeneralRow: Int, CaseIterable {
		case sortOrder
		case groupByFeed
		case refreshClearsReadArticles
		case keepSelectedArticles
		case confirmMarkAllAsRead
		case showPreviewInContextMenu
	}

	/// Same order as the Mac Timeline settings.
	private enum LayoutRow: Int, CaseIterable {
		case feedIcons
		case feedIconSize
		case thumbnails
		case unreadIndicator
		case rows
		case numberOfLines
		case fadeReadArticles
	}

	private static let numberOfLinesChoices = 1...6

	private var previewArticle: Article {
		var components = DateComponents()
		components.year = 1954
		components.month = 7
		components.day = 29

		let calendar = Calendar.current
		let date = calendar.date(from: components)!

		return Article(accountID: "_testID",
				articleID: "_testArticleID",
				feedID: "_testFeedID",
				uniqueID: UUID().uuidString,
				title: "At The Sign Of The Prancing Pony",
				contentHTML: nil,
				contentText: "Bree was the chief village of Bree-land, a small country a few miles broad whose chief claim to fame was its aluminum siding industry. The Men of Bree were cheerful and independent: they belonged to nobody but themselves. In the lands beyond Bree there were mysterious wanderers.",
				markdown: nil,
				url: nil,
				externalURL: nil,
				summary: nil,
				imageURL: nil,
				thumbnailURL: nil,
				datePublished: date,
				dateModified: nil,
				authors: Set([Author(authorID: "_testAuthorID", name: "J. R. R. Tolkien", url: nil, avatarURL: nil, emailAddress: nil)!]),
				attachments: nil,
				status: ArticleStatus(articleID: "_testArticleID", read: false, starred: false, dateArrived: .now))
	}

	// Created up front, since UIKit disallows creating a registration in cellForItemAt.
	private let generalCellRegistration = UICollectionView.CellRegistration<TimelineSettingsOptionsCell, GeneralRow> { cell, _, generalRow in
		TimelineSettingsViewController.configureGeneralCell(cell, generalRow: generalRow)
	}

	private let hideReadArticlesCellRegistration = UICollectionView.CellRegistration<TimelineSettingsOptionsCell, HideReadArticlesPlace> { cell, _, place in
		TimelineSettingsViewController.configureHideReadArticlesCell(cell, place: place)
	}

	private let layoutCellRegistration = UICollectionView.CellRegistration<TimelineSettingsOptionsCell, LayoutRow> { cell, _, layoutRow in
		TimelineSettingsViewController.configureLayoutCell(cell, layoutRow: layoutRow)
	}

	init() {
		// The layout is replaced in configureCollectionView.
		super.init(collectionViewLayout: UICollectionViewFlowLayout())
	}

	required init?(coder: NSCoder) {
		fatalError("init(coder:) has not been implemented")
	}

	override func viewDidLoad() {
		super.viewDidLoad()
		title = NSLocalizedString("Timeline", comment: "Timeline")

		NotificationCenter.default.addObserver(self, selector: #selector(handleTimelineFeedIconsDisplayDidChange(_:)), name: .timelineFeedIconsDisplayDidChange, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(handleTimelineIconSizeDidChange(_:)), name: .timelineIconSizeDidChange, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(handleTimelineThumbnailsDisplayDidChange(_:)), name: .timelineThumbnailsDisplayDidChange, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(handleTimelineNumberOfLinesDidChange(_:)), name: .timelineNumberOfLinesDidChange, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(handleTimelineShowFullTitlesDidChange(_:)), name: .timelineShowFullTitlesDidChange, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(handleTimelineFadeReadArticlesDidChange(_:)), name: .timelineFadeReadArticlesDidChange, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(handleTimelineUnreadIndicatorDidChange(_:)), name: .timelineUnreadIndicatorDidChange, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(handleTimelineKeepSelectedArticlesDidChange(_:)), name: .timelineKeepSelectedArticlesDidChange, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(handleHideReadArticlesDidChange(_:)), name: .hideReadArticlesDidChange, object: nil)

		configureCollectionView()
	}

	private func configureCollectionView() {
		collectionView.backgroundColor = .systemBackground

		collectionView.register(
			TimelineHeaderView.self,
			forSupplementaryViewOfKind: UICollectionView.elementKindSectionHeader,
			withReuseIdentifier: TimelineHeaderView.reuseIdentifier
		)

		collectionView.register(MainTimelineCell.self, forCellWithReuseIdentifier: MainTimelineCell.reuseIdentifier)

		let layout = UICollectionViewCompositionalLayout { sectionIndex, layoutEnvironment in
			var config = UICollectionLayoutListConfiguration(appearance: .insetGrouped)
			let sectionID = Section(rawValue: sectionIndex)
			config.showsSeparators = sectionID == .general || sectionID == .hideReadArticles || sectionID == .layout
			let isHidden = Self.isHidden(sectionID)
			config.headerMode = (isHidden || sectionID == .general) ? .none : .supplementary
			let section = NSCollectionLayoutSection.list(using: config, layoutEnvironment: layoutEnvironment)
			if isHidden {
				// An empty section still has insets, which would leave a gap.
				section.contentInsets = .zero
			}
			return section
		}

		collectionView.setCollectionViewLayout(layout, animated: false)
	}

	// MARK: UICollectionViewDataSource

	override func numberOfSections(in collectionView: UICollectionView) -> Int {
		Section.allCases.count
	}

	override func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
		let section = Section(rawValue: section)
		if Self.isHidden(section) {
			return 0
		}
		if section == .general {
			return GeneralRow.allCases.count
		}
		if section == .hideReadArticles {
			return HideReadArticlesPlace.allCases.count
		}
		if section == .layout {
			return LayoutRow.allCases.count
		}
		return 1
	}

	override func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {

		switch Section(rawValue: indexPath.section) {
		case .general:
			let generalRow = GeneralRow(rawValue: indexPath.item) ?? .sortOrder
			return collectionView.dequeueConfiguredReusableCell(using: generalCellRegistration, for: indexPath, item: generalRow)
		case .hideReadArticles:
			let place = HideReadArticlesPlace.allCases[indexPath.item]
			return collectionView.dequeueConfiguredReusableCell(using: hideReadArticlesCellRegistration, for: indexPath, item: place)
		case .layout:
			let layoutRow = LayoutRow(rawValue: indexPath.item) ?? .feedIcons
			return collectionView.dequeueConfiguredReusableCell(using: layoutCellRegistration, for: indexPath, item: layoutRow)
		case .preview, .previewWithThumbnail, .previewWithFeedIcon, .previewWithFeedIconAndThumbnail:
			return previewCell(section: Section(rawValue: indexPath.section) ?? .preview, indexPath: indexPath)
		case .none:
			return collectionView.dequeueReusableCell(withReuseIdentifier: MainTimelineCell.reuseIdentifier, for: indexPath)
		}
	}

	// MARK: UICollectionViewDelegate

	override func collectionView(_ collectionView: UICollectionView, viewForSupplementaryElementOfKind kind: String, at indexPath: IndexPath
	) -> UICollectionReusableView {

		guard kind == UICollectionView.elementKindSectionHeader else {
			return UICollectionReusableView()
		}

		let header = collectionView.dequeueReusableSupplementaryView(
			ofKind: kind,
			withReuseIdentifier: TimelineHeaderView.reuseIdentifier,
			for: indexPath
		) as! TimelineHeaderView

		switch Section(rawValue: indexPath.section) {
		case .preview, .previewWithThumbnail, .previewWithFeedIcon, .previewWithFeedIconAndThumbnail:
			header.label.text = Self.previewHeaderTitle(Section(rawValue: indexPath.section) ?? .preview)
		case .hideReadArticles:
			header.label.text = HideReadArticlesPlace.localizedListTitle
		case .layout:
			header.label.text = NSLocalizedString("Layout", comment: "Layout")
		case .general, .none:
			header.label.text = nil
		}
		return header
	}

	func collectionView(_ collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout, referenceSizeForHeaderInSection section: Int
	) -> CGSize {
		CGSize(width: collectionView.bounds.width, height: 50)
	}

	override func collectionView(_ collectionView: UICollectionView, shouldSelectItemAt indexPath: IndexPath) -> Bool {
		false
	}

	// MARK: Notifications

	@objc func handleTimelineFeedIconsDisplayDidChange(_ notification: Notification) {
		reloadLayoutRowsAndPreviews()
	}

	@objc func handleTimelineIconSizeDidChange(_ notification: Notification) {
		reloadLayoutRowsAndPreviews()
	}

	@objc func handleTimelineThumbnailsDisplayDidChange(_ notification: Notification) {
		reloadLayoutRowsAndPreviews()
	}

	@objc func handleTimelineNumberOfLinesDidChange(_ notification: Notification) {
		reloadLayoutRowsAndPreviews()
	}

	@objc func handleTimelineShowFullTitlesDidChange(_ notification: Notification) {
		reloadLayoutRowsAndPreviews()
	}

	@objc func handleTimelineFadeReadArticlesDidChange(_ notification: Notification) {
		reloadLayoutRowsAndPreviews()
	}

	@objc func handleTimelineUnreadIndicatorDidChange(_ notification: Notification) {
		reloadLayoutRowsAndPreviews()
	}

	@objc func handleTimelineKeepSelectedArticlesDidChange(_ notification: Notification) {
		collectionView.reconfigureItems(at: [IndexPath(item: GeneralRow.keepSelectedArticles.rawValue, section: Section.general.rawValue)])
	}

	@objc func handleHideReadArticlesDidChange(_ notification: Notification) {
		let indexPaths = HideReadArticlesPlace.allCases.indices.map { IndexPath(item: $0, section: Section.hideReadArticles.rawValue) }
		collectionView.reconfigureItems(at: indexPaths)
	}
}

// MARK: - Private

private extension TimelineSettingsViewController {

	/// Hides a preview that the Feed Icons and Thumbnail Size settings mean would never be seen.
	/// Thumbnails don’t hide previews without one, since not every article has a thumbnail.
	static private func isHidden(_ section: Section?) -> Bool {
		guard let section, Section.previews.contains(section) else {
			return false
		}
		if section.showsThumbnail && AppDefaults.timelineThumbnailsDisplay == .none {
			return true
		}
		switch AppDefaults.timelineFeedIconsDisplay {
		case .automatic:
			return false
		case .always:
			return !section.showsFeedIcon
		case .never:
			return section.showsFeedIcon
		}
	}

	/// Names only what differs among the visible previews.
	static private func previewHeaderTitle(_ section: Section) -> String {
		let mentionsFeedIcon = section.showsFeedIcon && AppDefaults.timelineFeedIconsDisplay == .automatic
		switch (mentionsFeedIcon, section.showsThumbnail) {
		case (false, false):
			return NSLocalizedString("Preview", comment: "Preview")
		case (false, true):
			return NSLocalizedString("Preview with Thumbnail", comment: "Timeline Layout: header for the preview that shows a thumbnail")
		case (true, false):
			return NSLocalizedString("Preview with Feed Icon", comment: "Timeline Layout: header for the preview that shows a feed icon")
		case (true, true):
			return NSLocalizedString("Preview with Feed Icon and Thumbnail", comment: "Timeline Layout: header for the preview that shows a feed icon and a thumbnail")
		}
	}

	private func previewCell(section: Section, indexPath: IndexPath) -> MainTimelineCell {
		guard let cell = collectionView.dequeueReusableCell(withReuseIdentifier: MainTimelineCell.reuseIdentifier, for: indexPath) as? MainTimelineCell else {
			assertionFailure("Expected MainTimelineCell")
			return MainTimelineCell()
		}
		cell.cellData = MainTimelineCellData(article: previewArticle,
											 showFeedName: .byline,
											 feedName: "The Fellowship of the Ring",
											 byline: "J. R. R. Tolkien",
											 iconImage: IconImageCache.shared.displayedIconImage(IconImage.nnwFeedIcon),
											 showIcon: section.showsFeedIcon,
											 numberOfLines: AppDefaults.timelineNumberOfLines,
											 iconSize: AppDefaults.timelineIconSize,
											 thumbnail: Assets.Images.timelinePreviewThumbnail,
											 showThumbnail: section.showsThumbnail,
											 thumbnailsDisplay: AppDefaults.timelineThumbnailsDisplay,
											 fadesReadArticles: AppDefaults.timelineFadeReadArticles,
											 showsFullTitles: AppDefaults.timelineShowFullTitles)
		cell.isPreview = true
		return cell
	}

	static private func configureGeneralCell(_ cell: TimelineSettingsOptionsCell, generalRow: GeneralRow) {
		var content = UIListContentConfiguration.cell()
		switch generalRow {
		case .sortOrder:
			content.text = NSLocalizedString("Sort Oldest to Newest", comment: "Sort Oldest to Newest")
			configureSwitch(cell, isOn: AppDefaults.timelineSortDirection == .orderedAscending) { isOn in
				AppDefaults.timelineSortDirection = isOn ? .orderedAscending : .orderedDescending
			}
		case .groupByFeed:
			content.text = NSLocalizedString("Group by Feed", comment: "Group by Feed")
			configureSwitch(cell, isOn: AppDefaults.timelineGroupByFeed) { isOn in
				AppDefaults.timelineGroupByFeed = isOn
			}
		case .refreshClearsReadArticles:
			content.text = NSLocalizedString("Refresh to Clear Read Articles", comment: "Refresh to Clear Read Articles")
			configureSwitch(cell, isOn: AppDefaults.refreshClearsReadArticles) { isOn in
				AppDefaults.refreshClearsReadArticles = isOn
			}
		case .keepSelectedArticles:
			content.text = NSLocalizedString("Keep Selected Articles When Filtering", comment: "Keep Selected Articles When Filtering")
			configureSwitch(cell, isOn: AppDefaults.timelineKeepSelectedArticles) { isOn in
				AppDefaults.timelineKeepSelectedArticles = isOn
			}
		case .confirmMarkAllAsRead:
			content.text = NSLocalizedString("Confirm Mark All as Read", comment: "Confirm Mark All as Read")
			configureSwitch(cell, isOn: AppDefaults.confirmMarkAllAsRead) { isOn in
				AppDefaults.confirmMarkAllAsRead = isOn
			}
		case .showPreviewInContextMenu:
			content.text = NSLocalizedString("Show Previews in Context Menus", comment: "Show Previews in Context Menus")
			configureSwitch(cell, isOn: AppDefaults.showPreviewInTimelineContextMenu) { isOn in
				AppDefaults.showPreviewInTimelineContextMenu = isOn
			}
		}
		cell.contentConfiguration = content
		configureBackground(cell)
	}

	static private func configureHideReadArticlesCell(_ cell: TimelineSettingsOptionsCell, place: HideReadArticlesPlace) {
		var content = UIListContentConfiguration.cell()
		content.text = place.localizedName
		configureSwitch(cell, isOn: AppDefaults.hidesReadArticles(in: place)) { isOn in
			AppDefaults.setHidesReadArticles(isOn, in: place)
		}
		cell.contentConfiguration = content
		configureBackground(cell)
	}

	static private func configureLayoutCell(_ cell: TimelineSettingsOptionsCell, layoutRow: LayoutRow) {
		var content = UIListContentConfiguration.cell()
		switch layoutRow {
		case .feedIcons:
			let title = NSLocalizedString("Feed Icons", comment: "Feed Icons")
			content.text = title
			configurePopUpButton(cell, title: title, value: AppDefaults.timelineFeedIconsDisplay.description, menu: timelineFeedIconsDisplayMenu())
		case .feedIconSize:
			let title = NSLocalizedString("Feed Icon Size", comment: "Feed Icon Size")
			content.text = title
			configurePopUpButton(cell, title: title, value: iconSizeTitle(AppDefaults.timelineIconSize), menu: timelineIconSizeMenu())
		case .thumbnails:
			let title = NSLocalizedString("Thumbnails", comment: "Thumbnails")
			content.text = title
			configurePopUpButton(cell, title: title, value: AppDefaults.timelineThumbnailsDisplay.description, menu: timelineThumbnailsDisplayMenu())
		case .unreadIndicator:
			let title = NSLocalizedString("Unread Indicator", comment: "Unread Indicator")
			content.text = title
			configurePopUpButton(cell, title: title, value: AppDefaults.timelineUnreadIndicator.description, menu: timelineUnreadIndicatorMenu())
		case .rows:
			let title = NSLocalizedString("Rows", comment: "Rows")
			content.text = title
			configurePopUpButton(cell, title: title, value: AppDefaults.timelineShowFullTitles ? fullTitleTitle : titleAndPreviewTitle, menu: timelineRowsMenu())
		case .numberOfLines:
			let title = NSLocalizedString("Lines", comment: "Lines")
			content.text = title
			// The number of lines applies only to the title and preview.
			let isEnabled = !AppDefaults.timelineShowFullTitles
			if !isEnabled {
				content.textProperties.color = .secondaryLabel
			}
			configurePopUpButton(cell, title: title, value: AppDefaults.timelineNumberOfLines.formatted(), menu: timelineNumberOfLinesMenu(), isEnabled: isEnabled)
		case .fadeReadArticles:
			content.text = NSLocalizedString("Fade Read Articles", comment: "Timeline Layout: switch that fades read articles in the timeline")
			configureSwitch(cell, isOn: AppDefaults.timelineFadeReadArticles) { isOn in
				AppDefaults.timelineFadeReadArticles = isOn
			}
		}
		cell.contentConfiguration = content
		configureBackground(cell)
	}

	static func configureBackground(_ cell: TimelineSettingsOptionsCell) {
		cell.configurationUpdateHandler = { cell, state in
			var backgroundConfig = UIBackgroundConfiguration.listCell().updated(for: state)
			backgroundConfig.backgroundColor = cell.traitCollection.userInterfaceStyle == .dark ? .secondarySystemBackground : .white
			backgroundConfig.cornerRadius = 20
			cell.backgroundConfiguration = backgroundConfig
		}
	}

	static func configureSwitch(_ cell: TimelineSettingsOptionsCell, isOn: Bool, switchDidChange: @escaping (Bool) -> Void) {
		cell.switchControl.isOn = isOn
		cell.switchDidChange = switchDidChange
		cell.accessories = [.customView(configuration: .init(customView: cell.switchControl, placement: .trailing()))]
	}

	/// The button’s title is only the current choice, so the accessibility label names the setting.
	static func configurePopUpButton(_ cell: TimelineSettingsOptionsCell, title: String, value: String, menu: UIMenu, isEnabled: Bool = true) {
		let popUpButton = cell.popUpButton
		popUpButton.menu = menu
		popUpButton.isEnabled = isEnabled
		popUpButton.accessibilityLabel = title
		popUpButton.accessibilityValue = value
		cell.accessories = [.customView(configuration: .init(customView: popUpButton, placement: .trailing(), reservedLayoutWidth: .actual))]
	}

	static func timelineFeedIconsDisplayMenu() -> UIMenu {
		let currentFeedIconsDisplay = AppDefaults.timelineFeedIconsDisplay
		let actions = TimelineFeedIconsDisplay.allCases.map { feedIconsDisplay in
			UIAction(title: String(describing: feedIconsDisplay), subtitle: feedIconsDisplay.subtitle, state: feedIconsDisplay == currentFeedIconsDisplay ? .on : .off) { _ in
				AppDefaults.timelineFeedIconsDisplay = feedIconsDisplay
			}
		}
		return UIMenu(options: .singleSelection, children: actions)
	}

	static let titleAndPreviewTitle = NSLocalizedString("Title and Preview", comment: "Title and Preview")
	static let fullTitleTitle = NSLocalizedString("Full Title, No Preview", comment: "Timeline Layout: Rows choice that shows the whole title, without the article preview, in the timeline")

	static func iconSizeTitle(_ iconSize: IconSize) -> String {
		switch iconSize {
		case .small:
			NSLocalizedString("Small", comment: "Small")
		case .medium:
			NSLocalizedString("Medium", comment: "Medium")
		case .large:
			NSLocalizedString("Large", comment: "Large")
		}
	}

	static func timelineIconSizeMenu() -> UIMenu {
		let currentIconSize = AppDefaults.timelineIconSize
		let actions = IconSize.allCases.map { iconSize in
			UIAction(title: iconSizeTitle(iconSize), state: iconSize == currentIconSize ? .on : .off) { _ in
				AppDefaults.timelineIconSize = iconSize
			}
		}
		return UIMenu(options: .singleSelection, children: actions)
	}

	static func timelineRowsMenu() -> UIMenu {
		let showFullTitles = AppDefaults.timelineShowFullTitles
		let titleAndPreviewAction = UIAction(title: titleAndPreviewTitle, state: showFullTitles ? .off : .on) { _ in
			AppDefaults.timelineShowFullTitles = false
		}
		let fullTitleSubtitle = String(format: NSLocalizedString("Shows the whole title, up to %d lines.", comment: "Timeline Layout: explains the Full Title, No Preview choice"), MainTimelineCellData.fullTitleMaximumNumberOfLines)
		let fullTitleAction = UIAction(title: fullTitleTitle, subtitle: fullTitleSubtitle, state: showFullTitles ? .on : .off) { _ in
			AppDefaults.timelineShowFullTitles = true
		}
		return UIMenu(options: .singleSelection, children: [titleAndPreviewAction, fullTitleAction])
	}

	static func timelineNumberOfLinesMenu() -> UIMenu {
		let currentNumberOfLines = AppDefaults.timelineNumberOfLines
		let actions = numberOfLinesChoices.map { numberOfLines in
			UIAction(title: numberOfLines.formatted(), state: numberOfLines == currentNumberOfLines ? .on : .off) { _ in
				AppDefaults.timelineNumberOfLines = numberOfLines
			}
		}
		return UIMenu(options: .singleSelection, children: actions)
	}

	static func timelineUnreadIndicatorMenu() -> UIMenu {
		let currentUnreadIndicator = AppDefaults.timelineUnreadIndicator
		let actions = TimelineUnreadIndicator.allCases.map { unreadIndicator in
			UIAction(title: String(describing: unreadIndicator), state: unreadIndicator == currentUnreadIndicator ? .on : .off) { _ in
				AppDefaults.timelineUnreadIndicator = unreadIndicator
			}
		}
		return UIMenu(options: .singleSelection, children: actions)
	}

	static func timelineThumbnailsDisplayMenu() -> UIMenu {
		let currentThumbnailsDisplay = AppDefaults.timelineThumbnailsDisplay
		let actions = TimelineThumbnailsDisplay.allCases.map { thumbnailsDisplay in
			UIAction(title: String(describing: thumbnailsDisplay), state: thumbnailsDisplay == currentThumbnailsDisplay ? .on : .off) { _ in
				AppDefaults.timelineThumbnailsDisplay = thumbnailsDisplay
			}
		}
		return UIMenu(options: .singleSelection, children: actions)
	}

	func reloadPreviews() {
		collectionView.reloadSections(IndexSet(Section.previews.map(\.rawValue)))
	}

	/// One batch, since reconfiguring alone fails validation when a preview section’s item count has changed.
	func reloadLayoutRowsAndPreviews() {
		collectionView.performBatchUpdates {
			let indexPaths = LayoutRow.allCases.map { IndexPath(item: $0.rawValue, section: Section.layout.rawValue) }
			collectionView.reconfigureItems(at: indexPaths)
			reloadPreviews()
		}
	}
}

// MARK: - TimelineSettingsOptionsCell

/// Keeps one switch and one pop-up button for the cell’s lifetime, since a new one on every reconfigure animates into place.
final class TimelineSettingsOptionsCell: UICollectionViewListCell {

	var switchDidChange: ((Bool) -> Void)?

	lazy var switchControl: UISwitch = {
		let switchControl = UISwitch()
		switchControl.onTintColor = Assets.Colors.primaryAccent
		switchControl.addAction(UIAction { [weak self] _ in
			guard let self else {
				return
			}
			self.switchDidChange?(self.switchControl.isOn)
		}, for: .valueChanged)
		return switchControl
	}()

	/// Shows the current choice as its title, like a SwiftUI menu picker.
	lazy var popUpButton: UIButton = {
		let popUpButton = UIButton(configuration: .plain())
		popUpButton.showsMenuAsPrimaryAction = true
		popUpButton.changesSelectionAsPrimaryAction = true
		return popUpButton
	}()
}
