//
//  MessagesSnapshotControllerTests.swift
//  MessageKitTests
//

import XCTest
@testable import MessageKit

@MainActor
final class MessagesSnapshotControllerTests: XCTestCase {

    // MARK: - Fixture

    private var window: UIWindow?
    private var dataSource = MockMessagesDataSource()
    // swiftlint:disable:next weak_delegate
    private var delegate = MockDelegate()

    override func tearDown() async throws {
        window?.isHidden = true
        window = nil
    }

    /// The collection view belongs to a `MessagesViewController` shown in a window, so
    /// that it lays out and asks for cells and sizes the way it does on screen.
    private func makeCollectionView() -> MessagesCollectionView {
        let viewController = MessagesViewController()
        let collectionView = viewController.messagesCollectionView
        collectionView.messagesDataSource = dataSource
        collectionView.messagesLayoutDelegate = delegate
        collectionView.messagesDisplayDelegate = delegate
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 320, height: 568))
        window.rootViewController = viewController
        window.isHidden = false
        viewController.view.layoutIfNeeded()
        self.window = window
        return collectionView
    }

    private func message(_ id: String, _ text: String = "Text") -> MockMessage {
        MockMessage(text: text, user: dataSource.senders[0], messageId: id)
    }

    private func section(_ id: String, _ messages: [MockMessage]) -> SnapshotSection {
        .init(identifier: MessageSection(id: id), messages: messages)
    }

    private func text(at indexPath: IndexPath, in controller: MessagesSnapshotController) -> String? {
        guard case .text(let text) = controller.message(at: indexPath)?.kind else { return nil }
        return text
    }

    // MARK: - Sections and messages

    func testSetSectionsShowsSectionsInOrder() async {
        let collectionView = makeCollectionView()
        let controller = collectionView.snapshotController

        await controller.setSections(
            [section("a", [message("1")]), section("b", [message("2"), message("3")])],
            animated: false)

        XCTAssertEqual(controller.numberOfSections, 2)
        XCTAssertEqual(controller.section(at: 0), MessageSection(id: "a"))
        XCTAssertEqual(controller.index(of: MessageSection(id: "b")), 1)
        XCTAssertEqual(controller.message(at: IndexPath(item: 1, section: 1))?.messageId, "3")
        XCTAssertNil(controller.message(at: IndexPath(item: 0, section: 2)))
    }

    func testAppendSectionIgnoresASectionThatIsAlreadyThere() async {
        let controller = makeCollectionView().snapshotController

        await controller.appendSection(section("a", [message("1", "first")]), animated: false)
        await controller.appendSection(section("a", [message("2", "second")]), animated: false)

        XCTAssertEqual(controller.numberOfSections, 1)
        XCTAssertEqual(text(at: IndexPath(item: 0, section: 0), in: controller), "first")
    }

    func testChangedTextIsTheSameItem() async {
        let controller = makeCollectionView().snapshotController
        await controller.setSections([section("a", [message("1", "Hello")])], animated: false)

        await controller.updateMessages(
            in: MessageSection(id: "a"),
            to: [message("1", "Hello, world")],
            refresh: .reconfigure)

        XCTAssertEqual(controller.numberOfSections, 1)
        XCTAssertEqual(controller.indexPathForLastItem, IndexPath(item: 0, section: 0))
        XCTAssertEqual(text(at: IndexPath(item: 0, section: 0), in: controller), "Hello, world")
    }

    func testUpdateMessagesCanChangeWhichMessagesASectionHolds() async {
        let controller = makeCollectionView().snapshotController
        await controller.setSections([section("a", [message("1")]), section("b", [message("2")])], animated: false)

        await controller.updateMessages(
            in: MessageSection(id: "a"),
            to: [message("3"), message("4")],
            refresh: .reload)

        XCTAssertEqual(controller.message(at: IndexPath(item: 1, section: 0))?.messageId, "4")
        XCTAssertEqual(controller.message(at: IndexPath(item: 0, section: 1))?.messageId, "2")
    }

    // MARK: - Cells

    func testReconfigureKeepsTheCellAndShowsTheNewTextAtItsNewSize() async throws {
        let collectionView = makeCollectionView()
        let controller = collectionView.snapshotController
        let indexPath = IndexPath(item: 0, section: 0)
        await controller.setSections([section("a", [message("1", "Hello")])], animated: false)
        collectionView.layoutIfNeeded()
        let cell = try XCTUnwrap(collectionView.cellForItem(at: indexPath) as? TextMessageCell)
        let heightBefore = cell.frame.height

        await controller.updateMessages(
            in: MessageSection(id: "a"),
            to: [message("1", String(repeating: "A much longer message. ", count: 30))],
            refresh: .reconfigure)
        collectionView.layoutIfNeeded()

        XCTAssertTrue(collectionView.cellForItem(at: indexPath) === cell)
        XCTAssertEqual(cell.messageLabel.text?.hasPrefix("A much longer message."), true)
        XCTAssertGreaterThan(cell.frame.height, heightBefore)
    }

    func testReloadShowsTheNewTextAtItsNewSize() async throws {
        let collectionView = makeCollectionView()
        let controller = collectionView.snapshotController
        let indexPath = IndexPath(item: 0, section: 0)
        await controller.setSections([section("a", [message("1", "Hello")])], animated: false)
        collectionView.layoutIfNeeded()
        let heightBefore = try XCTUnwrap(collectionView.cellForItem(at: indexPath)).frame.height

        await controller.updateMessages(
            in: MessageSection(id: "a"),
            to: [message("1", String(repeating: "A much longer message. ", count: 30))],
            refresh: .reload)
        collectionView.layoutIfNeeded()

        let cell = try XCTUnwrap(collectionView.cellForItem(at: indexPath) as? TextMessageCell)
        XCTAssertGreaterThan(cell.frame.height, heightBefore)
    }

    // MARK: - Typing indicator

    func testShowingTheTypingIndicatorTwiceAddsOneSection() async {
        let controller = makeCollectionView().snapshotController
        await controller.setSections([section("a", [message("1")])], animated: false)

        XCTAssertTrue(controller.setTypingIndicatorVisible(true, animated: false))
        XCTAssertFalse(controller.setTypingIndicatorVisible(true, animated: false))

        XCTAssertTrue(controller.isTypingIndicatorVisible)
        XCTAssertEqual(controller.numberOfSections, 2)
        XCTAssertTrue(controller.isTypingIndicatorSection(1))
        XCTAssertFalse(controller.isTypingIndicatorSection(0))
    }

    func testHidingTheTypingIndicatorTwiceRemovesOneSection() async {
        let controller = makeCollectionView().snapshotController
        await controller.setSections([section("a", [message("1")])], animated: false)
        XCTAssertFalse(controller.setTypingIndicatorVisible(false, animated: false))
        controller.setTypingIndicatorVisible(true, animated: false)

        XCTAssertTrue(controller.setTypingIndicatorVisible(false, animated: false))
        XCTAssertFalse(controller.setTypingIndicatorVisible(false, animated: false))

        XCTAssertFalse(controller.isTypingIndicatorVisible)
        XCTAssertEqual(controller.numberOfSections, 1)
        XCTAssertFalse(controller.isTypingIndicatorSection(0))
    }

    func testTypingIndicatorStaysLastWhenSectionsAreSetOrAppended() async {
        let controller = makeCollectionView().snapshotController
        controller.setTypingIndicatorVisible(true, animated: false)

        await controller.setSections([section("a", [message("1")])], animated: false)
        XCTAssertTrue(controller.isTypingIndicatorSection(1))

        await controller.appendSection(section("b", [message("2")]), animated: false)
        XCTAssertEqual(controller.section(at: 1), MessageSection(id: "b"))
        XCTAssertTrue(controller.isTypingIndicatorSection(2))
    }

    func testTypingIndicatorShowsItsOwnCell() async throws {
        let collectionView = makeCollectionView()
        let controller = collectionView.snapshotController
        await controller.setSections([section("a", [message("1")])], animated: false)

        controller.setTypingIndicatorVisible(true, animated: false)
        collectionView.layoutIfNeeded()

        XCTAssertTrue(collectionView.cellForItem(at: IndexPath(item: 0, section: 1)) is TypingIndicatorCell)
        XCTAssertNil(controller.message(at: IndexPath(item: 0, section: 1)))
    }

    // MARK: - Last item

    func testLastItemIsNilWithoutItems() async {
        let controller = makeCollectionView().snapshotController
        XCTAssertNil(controller.indexPathForLastItem)

        await controller.setSections([section("a", [])], animated: false)
        XCTAssertNil(controller.indexPathForLastItem)
    }

    func testLastItemSkipsAnEmptyLastSection() async {
        let controller = makeCollectionView().snapshotController

        await controller.setSections(
            [section("a", [message("1"), message("2")]), section("b", [])],
            animated: false)

        XCTAssertEqual(controller.indexPathForLastItem, IndexPath(item: 1, section: 0))
    }

    func testLastItemIsTheTypingIndicatorWhileItShows() async {
        let controller = makeCollectionView().snapshotController
        await controller.setSections([section("a", [message("1")])], animated: false)

        controller.setTypingIndicatorVisible(true, animated: false)

        XCTAssertEqual(controller.indexPathForLastItem, IndexPath(item: 0, section: 1))
    }

    // MARK: - Lifetime

    func testControllerIsReleasedWithItsCollectionView() {
        weak var collectionView: MessagesCollectionView?
        weak var controller: MessagesSnapshotController?
        autoreleasepool {
            let view = MessagesCollectionView()
            view.messagesDataSource = dataSource
            collectionView = view
            controller = view.snapshotController
        }

        XCTAssertNil(collectionView)
        XCTAssertNil(controller)
    }

    // MARK: - MessagesViewController

    func testViewControllerReportsWhetherTheTypingIndicatorChanged() {
        let viewController = MessagesViewController()
        viewController.messagesCollectionView.messagesDataSource = dataSource
        _ = viewController.view
        var updatesRun = 0
        var results: [Bool] = []

        viewController.setTypingIndicatorViewHidden(
            true,
            animated: false,
            whilePerforming: { updatesRun += 1 },
            completion: { results.append($0) })
        XCTAssertEqual(results, [false])
        XCTAssertEqual(updatesRun, 0)

        viewController.setTypingIndicatorViewHidden(
            false,
            animated: false,
            whilePerforming: { updatesRun += 1 },
            completion: nil)
        XCTAssertEqual(updatesRun, 1)
        XCTAssertFalse(viewController.isTypingIndicatorHidden)
        XCTAssertTrue(viewController.isSectionReservedForTypingIndicator(0))
    }
}

// MARK: - MockDelegate

private class MockDelegate: MessagesLayoutDelegate, MessagesDisplayDelegate { }
