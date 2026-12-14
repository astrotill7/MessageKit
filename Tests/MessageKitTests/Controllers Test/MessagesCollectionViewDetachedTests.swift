//
//  MessagesCollectionViewDetachedTests.swift
//  MessageKitTests
//

import XCTest
@testable import MessageKit

/// R9: UIKit can still lay out or prefetch a chat's collection view after the chat's data source
/// and layout delegate (both `weak`) are gone. MessageKit must not trap on those UIKit entry points.
@MainActor
final class MessagesCollectionViewDetachedTests: XCTestCase {

    // MARK: - Fixture

    private var window: UIWindow?
    private var dataSource = MockMessagesDataSource()
    // swiftlint:disable:next weak_delegate
    private var delegate = DetachedTestDelegate()

    override func tearDown() async throws {
        window?.isHidden = true
        window = nil
        try await super.tearDown()
    }

    /// A chat on screen with three messages, laid out.
    private func makeLaidOutCollectionView() async -> MessagesCollectionView {
        let viewController = MessagesViewController()
        let collectionView = viewController.messagesCollectionView
        collectionView.messagesDataSource = dataSource
        collectionView.messagesLayoutDelegate = delegate
        collectionView.messagesDisplayDelegate = delegate
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 320, height: 568))
        window.rootViewController = viewController
        window.isHidden = false
        self.window = window
        dataSource.messages = (1...3).map {
            MockMessage(text: "Message \($0)", user: dataSource.senders[0], messageId: "\($0)")
        }
        await dataSource.show(in: collectionView)
        viewController.view.layoutIfNeeded()
        collectionView.layoutIfNeeded()
        return collectionView
    }

    private var everything: CGRect {
        CGRect(x: 0, y: 0, width: 320, height: 10_000)
    }

    private func cellCount(_ attributes: [UICollectionViewLayoutAttributes]?) -> Int {
        attributes?.filter { $0.representedElementCategory == .cell }.count ?? 0
    }

    // MARK: - Data source gone

    func testLayoutAttributesInRectWithoutDataSourceDoNotTrap() async {
        let collectionView = await makeLaidOutCollectionView()
        let layout = collectionView.messagesCollectionViewFlowLayout
        let cellsBefore = cellCount(layout.layoutAttributesForElements(in: everything))
        XCTAssertGreaterThan(cellsBefore, 0, "precondition: the chat has laid-out cells")

        collectionView.messagesDataSource = nil

        XCTAssertEqual(cellCount(layout.layoutAttributesForElements(in: everything)), cellsBefore)
    }

    func testLayoutAttributesForItemWithoutDataSourceDoNotTrap() async {
        let collectionView = await makeLaidOutCollectionView()
        let layout = collectionView.messagesCollectionViewFlowLayout
        let first = IndexPath(item: 0, section: 0)
        XCTAssertNotNil(layout.layoutAttributesForItem(at: first), "precondition: the first item is laid out")

        collectionView.messagesDataSource = nil

        XCTAssertNotNil(layout.layoutAttributesForItem(at: first))
    }

    func testSizeForItemWithoutDataSourceIsZero() async {
        let collectionView = await makeLaidOutCollectionView()
        let layout = collectionView.messagesCollectionViewFlowLayout
        let first = IndexPath(item: 0, section: 0)
        XCTAssertNotEqual(layout.sizeForItem(at: first), .zero, "precondition: a live chat sizes its cells")

        collectionView.messagesDataSource = nil

        XCTAssertEqual(layout.sizeForItem(at: first), .zero)
    }

    func testReloadWithoutDataSourceDoesNotTrapOrShowMessageCells() async {
        let collectionView = await makeLaidOutCollectionView()
        XCTAssertGreaterThan(collectionView.visibleCells.count, 0, "precondition: the chat shows cells")

        collectionView.messagesDataSource = nil
        collectionView.reloadData()
        collectionView.layoutIfNeeded()

        print("R9-DETACHED visible cells after reload: \(collectionView.visibleCells.count)")
        XCTAssertFalse(collectionView.visibleCells.contains { $0 is TextMessageCell })
    }

    // MARK: - Layout delegate gone

    func testLayoutAttributesInRectWithoutLayoutDelegateDoNotTrap() async {
        let collectionView = await makeLaidOutCollectionView()
        let layout = collectionView.messagesCollectionViewFlowLayout
        let cellsBefore = cellCount(layout.layoutAttributesForElements(in: everything))
        XCTAssertGreaterThan(cellsBefore, 0, "precondition: the chat has laid-out cells")

        collectionView.messagesLayoutDelegate = nil

        XCTAssertEqual(cellCount(layout.layoutAttributesForElements(in: everything)), cellsBefore)
    }
}

// MARK: - Mocks

private final class DetachedTestDelegate: MessagesLayoutDelegate, MessagesDisplayDelegate { }
