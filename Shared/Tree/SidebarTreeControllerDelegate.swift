//
//  SidebarTreeControllerDelegate.swift
//  NetNewsWire
//
//  Created by Brent Simmons on 7/24/16.
//  Copyright © 2016 Ranchero Software, LLC. All rights reserved.
//

import Foundation
import RSTree
import Articles
import Account

@MainActor final class SidebarTreeControllerDelegate: TreeControllerDelegate {
	private var filterExceptions = Set<SidebarItemIdentifier>()
	var isReadFiltered = false
	/// Keep nodes already in the tree in their current order, so a rebuild that only hides or shows
	/// feeds doesn’t re-sort the sidebar while the user is reading.
	var preservesOrder = false

	func addFilterException(_ feedID: SidebarItemIdentifier) {
		filterExceptions.insert(feedID)
	}

	func resetFilterExceptions() {
		filterExceptions = Set<SidebarItemIdentifier>()
	}

	func treeController(treeController: TreeController, childNodesFor node: Node) -> [Node]? {
		if node.isRoot {
			return childNodesForRootNode(node)
		}
		if node.representedObject is Container {
			return childNodesForContainerNode(node)
		}
		if node.representedObject is SmartFeedsController {
			return childNodesForSmartFeeds(node)
		}

		return nil
	}
}

private extension SidebarTreeControllerDelegate {

	func childNodesForRootNode(_ rootNode: Node) -> [Node]? {
		var topLevelNodes = [Node]()

		if !SmartFeedsController.shared.shownSmartFeeds.isEmpty {
			let smartFeedsNode = rootNode.existingOrNewChildNode(with: SmartFeedsController.shared)
			smartFeedsNode.canHaveChildNodes = true
			smartFeedsNode.isGroupItem = true
			topLevelNodes.append(smartFeedsNode)
		}

		topLevelNodes.append(contentsOf: sortedAccountNodes(rootNode))

		return topLevelNodes
	}

	func childNodesForSmartFeeds(_ parentNode: Node) -> [Node] {
		return SmartFeedsController.shared.shownSmartFeeds.compactMap { (feed) -> Node? in
			// All Smart Feeds should remain visible despite the Hide Read Feeds setting
			return parentNode.existingOrNewChildNode(with: feed as AnyObject)
		}
	}

	func childNodesForContainerNode(_ containerNode: Node) -> [Node]? {
		let container = containerNode.representedObject as! Container

		var children = [AnyObject]()

		for feed in container.topLevelFeeds {
			if let sidebarItemID = feed.sidebarItemID, !(!filterExceptions.contains(sidebarItemID) && isReadFiltered && feed.unreadCount == 0) {
				children.append(feed)
			}
		}

		if let folders = container.folders {
			for folder in folders {
				if let sidebarItemID = folder.sidebarItemID, !(!filterExceptions.contains(sidebarItemID) && isReadFiltered && folder.unreadCount == 0) {
					children.append(folder)
				}
			}
		}

		var updatedChildNodes = [Node]()

		for representedObject in children {

			if let existingNode = containerNode.childNodeRepresentingObject(representedObject) {
				if !updatedChildNodes.contains(existingNode) {
					updatedChildNodes += [existingNode]
					continue
				}
			}

			if let newNode = self.createNode(representedObject: representedObject, parent: containerNode) {
				updatedChildNodes += [newNode]
			}
		}

		let sortedNodes = updatedChildNodes.sorted(by: AppDefaults.sidebarSortType, ascending: AppDefaults.sidebarSortAscending)
		guard preservesOrder else {
			return sortedNodes
		}

		// New nodes take their sorted position; existing nodes fill the remaining slots in their old order.
		let oldChildNodes = containerNode.childNodes
		var existingNodesInOldOrder = oldChildNodes.filter { sortedNodes.contains($0) }.makeIterator()
		return sortedNodes.compactMap { oldChildNodes.contains($0) ? existingNodesInOldOrder.next() : $0 }
	}

	func createNode(representedObject: Any, parent: Node) -> Node? {
		if let feed = representedObject as? Feed {
			return createNode(feed: feed, parent: parent)
		}

		if let folder = representedObject as? Folder {
			return createNode(folder: folder, parent: parent)
		}

		if let account = representedObject as? Account {
			return createNode(account: account, parent: parent)
		}

		return nil
	}

	func createNode(feed: Feed, parent: Node) -> Node {
		return parent.createChildNode(feed)
	}

	func createNode(folder: Folder, parent: Node) -> Node {
		let node = parent.createChildNode(folder)
		node.canHaveChildNodes = true
		return node
	}

	func createNode(account: Account, parent: Node) -> Node {
		let node = parent.createChildNode(account)
		node.canHaveChildNodes = true
		node.isGroupItem = true
		return node
	}

	func sortedAccountNodes(_ parent: Node) -> [Node] {
		let nodes = AccountManager.shared.sortedActiveAccounts.compactMap { (account) -> Node? in
			let accountNode = parent.existingOrNewChildNode(with: account)
			accountNode.canHaveChildNodes = true
			accountNode.isGroupItem = true
			return accountNode
		}
		return nodes
	}

	func nodeInArrayRepresentingObject(_ nodes: [Node], _ representedObject: AnyObject) -> Node? {
		for oneNode in nodes {
			if oneNode.representedObject === representedObject {
				return oneNode
			}
		}
		return nil
	}
}
