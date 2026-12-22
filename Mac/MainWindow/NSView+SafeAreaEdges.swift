//
//  NSView+SafeAreaEdges.swift
//  NetNewsWire
//
//  Created by Brent Simmons on 12/13/26.
//

import AppKit

extension NSView {

	/// Moves this view’s constraints that pin a subview’s top or bottom to this view’s top or bottom onto this view’s safe area,
	/// so the subviews stay clear of bars that overlap this view. Returns each replacement keyed by the constraint it replaces.
	@discardableResult func pinTopAndBottomConstraintsToSafeArea() -> [ObjectIdentifier: NSLayoutConstraint] {
		var replacements = [ObjectIdentifier: NSLayoutConstraint]()
		for constraint in constraints where constraint.isActive {
			if let replacement = safeAreaReplacement(for: constraint) {
				replacements[ObjectIdentifier(constraint)] = replacement
			}
		}
		let replacedConstraints = constraints.filter { replacements[ObjectIdentifier($0)] != nil }
		NSLayoutConstraint.deactivate(replacedConstraints)
		NSLayoutConstraint.activate(Array(replacements.values))
		return replacements
	}
}

private extension NSView {

	func safeAreaReplacement(for constraint: NSLayoutConstraint) -> NSLayoutConstraint? {
		let attribute = constraint.firstAttribute
		guard attribute == .top || attribute == .bottom, constraint.secondAttribute == attribute, let firstItem = constraint.firstItem else {
			return nil
		}
		// Only constraints between this view and a subview: layout guides, including the safe area guide itself, are held in place by their own constraints to this view.
		guard let secondItem = constraint.secondItem, firstItem is NSView, secondItem is NSView else {
			return nil
		}
		var replacementFirstItem: Any = firstItem
		var replacementSecondItem: Any = secondItem
		if firstItem === self {
			replacementFirstItem = safeAreaLayoutGuide
		} else if secondItem === self {
			replacementSecondItem = safeAreaLayoutGuide
		} else {
			return nil
		}
		let replacement = NSLayoutConstraint(item: replacementFirstItem, attribute: attribute, relatedBy: constraint.relation, toItem: replacementSecondItem, attribute: attribute, multiplier: constraint.multiplier, constant: constraint.constant)
		replacement.priority = constraint.priority
		replacement.identifier = constraint.identifier
		return replacement
	}
}
