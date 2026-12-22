//
//  MainThreadOperationTests.swift
//  RSCoreTests
//
//  Created by Brent Simmons on 1/17/20.
//  Copyright © 2020 Ranchero Software, LLC. All rights reserved.
//

import Synchronization
import Testing
@testable import RSCore

@Suite(.timeLimit(.minutes(1)))
@MainActor struct MainThreadOperationTests {

	@Test func singleOperation() async {
		let queue = MainThreadOperationQueue()
		let recorder = Recorder<Int>()
		let operation = MainThreadBlockOperation {
			recorder.record(0)
		}

		await waitForCompletion(of: [operation]) {
			queue.add(operation)
		}

		#expect(recorder.values == [0])
		#expect(queue.pendingOperationsCount == 0)
	}

	@Test func operationAndDependency() async {
		let queue = MainThreadOperationQueue()
		let recorder = Recorder<String>()
		let parentOperation = MainThreadBlockOperation {
			recorder.record("parent")
		}
		let childOperation = MainThreadBlockOperation {
			recorder.record("child")
		}
		childOperation.addDependency(parentOperation)

		await waitForCompletion(of: [parentOperation, childOperation]) {
			queue.add(parentOperation)
			queue.add(childOperation)
		}

		#expect(recorder.values == ["parent", "child"])
		#expect(queue.pendingOperationsCount == 0)
	}

	@Test func operationAndDependencyAddedOutOfOrder() async {
		let queue = MainThreadOperationQueue()
		let recorder = Recorder<String>()
		let parentOperation = MainThreadBlockOperation {
			recorder.record("parent")
		}
		let childOperation = MainThreadBlockOperation {
			recorder.record("child")
		}
		childOperation.addDependency(parentOperation)

		await waitForCompletion(of: [parentOperation, childOperation]) {
			queue.add(childOperation)
			queue.add(parentOperation)
		}

		#expect(recorder.values == ["parent", "child"])
		#expect(queue.pendingOperationsCount == 0)
	}

	@Test func operationAndTwoDependenciesAddedOutOfOrder() async {
		let queue = MainThreadOperationQueue()
		let recorder = Recorder<String>()
		let parentOperation = MainThreadBlockOperation {
			recorder.record("parent")
		}
		let childOperation = MainThreadBlockOperation {
			recorder.record("child")
		}
		let childOperation2 = MainThreadBlockOperation {
			recorder.record("child2")
		}
		childOperation.addDependency(parentOperation)
		childOperation2.addDependency(parentOperation)

		await waitForCompletion(of: [parentOperation, childOperation, childOperation2]) {
			queue.add(childOperation)
			queue.add(childOperation2)
			queue.add(parentOperation)
		}

		#expect(recorder.values == ["parent", "child", "child2"])
		#expect(queue.pendingOperationsCount == 0)
	}

	@Test func childOperationWithTwoDependencies() async {
		let queue = MainThreadOperationQueue()
		let recorder = Recorder<String>()
		let parentOperation = MainThreadBlockOperation {
			recorder.record("parent")
		}
		let parentOperation2 = MainThreadBlockOperation {
			recorder.record("parent2")
		}
		let childOperation = MainThreadBlockOperation {
			recorder.record("child")
		}
		childOperation.addDependency(parentOperation)
		childOperation.addDependency(parentOperation2)

		await waitForCompletion(of: [parentOperation, parentOperation2, childOperation]) {
			queue.add(childOperation)
			queue.add(parentOperation)
			queue.add(parentOperation2)
		}

		#expect(recorder.values == ["parent", "parent2", "child"])
		#expect(queue.pendingOperationsCount == 0)
	}

	@Test func addingManyOperations() async {
		let queue = MainThreadOperationQueue()
		let operationsCount = 1000
		let recorder = Recorder<Int>()
		let operations = (0..<operationsCount).map { i in
			MainThreadBlockOperation {
				recorder.record(i)
			}
		}

		await waitForCompletion(of: operations) {
			queue.add(operations)
		}

		#expect(recorder.values == Array(0..<operationsCount))
		#expect(queue.pendingOperationsCount == 0)
	}

	@Test func addingManyOperationsAndCancelingManyOperations() async {
		let queue = MainThreadOperationQueue()
		let operationsCount = 1000
		let recorder = Recorder<Int>()
		let operations = (0..<operationsCount).map { i in
			MainThreadBlockOperation {
				recorder.record(i)
			}
		}

		await waitForCompletion(of: operations) {
			queue.add(operations)
			queue.cancel(operations)
			#expect(queue.pendingOperationsCount == 0)
		}

		#expect(recorder.values.isEmpty)
		#expect(queue.pendingOperationsCount == 0)
	}

	@Test func addingManyOperationsWithCompletionBlocks() async {
		let queue = MainThreadOperationQueue()
		let operationsCount = 100
		let recorder = Recorder<OperationEvent>()
		var operations = [MainThreadBlockOperation]()

		for i in 0..<operationsCount {
			let operation = MainThreadBlockOperation {
				recorder.record(.ran(i))
			}
			operation.completionBlock = { completedOperation in
				#expect(completedOperation == operation)
				recorder.record(.completed(i))
			}
			operations.append(operation)
		}

		await waitForCompletion(of: operations) {
			queue.add(operations)
		}

		let expectedEvents = (0..<operationsCount).flatMap { [OperationEvent.ran($0), .completed($0)] }
		#expect(recorder.values == expectedEvents)
		#expect(queue.pendingOperationsCount == 0)
	}

	@Test func cancellingOperationsWithName() {
		let queue = MainThreadOperationQueue()
		queue.suspend()

		let operationsCount = 100
		for i in 0..<operationsCount {
			let operation = MainThreadBlockOperation(name: "\(i)") {}
			queue.add(operation)
			let operation2 = MainThreadBlockOperation(name: "foo") {}
			queue.add(operation2)
		}

		queue.resume()
		queue.cancel(named: "33")
		queue.cancel(named: "99")
		queue.cancel(named: "654")
		queue.cancel(named: "foo")
		#expect(queue.pendingOperationsCount == 98)

		queue.cancelAll()
		#expect(queue.pendingOperationsCount == 0)
	}
}

// MARK: - Helpers

private extension MainThreadOperationTests {

	/// Calls `start`, then waits until every operation in `operations` has called its completion block.
	/// Chains onto any completion block an operation already has.
	func waitForCompletion(of operations: [MainThreadOperation], after start: () -> Void) async {
		await withCheckedContinuation { continuation in
			var remainingCount = operations.count
			for operation in operations {
				let existingCompletionBlock = operation.completionBlock
				operation.completionBlock = { completedOperation in
					existingCompletionBlock?(completedOperation)
					remainingCount -= 1
					if remainingCount == 0 {
						continuation.resume()
					}
				}
			}
			start()
		}
	}
}

private enum OperationEvent: Equatable, Sendable {
	case ran(Int)
	case completed(Int)
}

/// Records values from operation blocks, which are `@Sendable` and nonisolated.
private final class Recorder<Value: Sendable>: Sendable {

	private let storage = Mutex([Value]())

	var values: [Value] {
		storage.withLock { $0 }
	}

	func record(_ value: Value) {
		storage.withLock { $0.append(value) }
	}
}
