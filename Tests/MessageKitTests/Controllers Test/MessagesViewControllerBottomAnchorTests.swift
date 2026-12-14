import UIKit
import XCTest
@testable import MessageKit

/// `MessagesViewController` wiring of `ChatBottomAnchor` and the keyboard layout guide.
@MainActor
final class MessagesViewControllerBottomAnchorTests: XCTestCase {

    /// Like the app: assigns its own collection view after `super.init`.
    private final class ReplacingCollectionViewController: MessagesViewController {
        let replacement = MessagesCollectionView()

        init() {
            super.init(nibName: nil, bundle: nil)
            messagesCollectionView = replacement
        }

        @available(*, unavailable)
        required init?(coder _: NSCoder) {
            fatalError("init(coder:) has not been implemented")
        }
    }

    private var windows: [UIWindow] = []

    override func tearDown() async throws {
        windows.forEach { $0.isHidden = true }
        windows.removeAll()
        try await super.tearDown()
    }

    private func show(_ controller: MessagesViewController) {
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        window.rootViewController = controller
        window.makeKeyAndVisible()
        windows.append(window)
        controller.view.layoutIfNeeded()
    }

    // MARK: - Creation

    func testTheAnchorIsCreatedWhenTheViewLoads() throws {
        let controller = MessagesViewController()
        XCTAssertNil(controller.chatBottomAnchor)
        controller.loadViewIfNeeded()
        let anchor = try XCTUnwrap(controller.chatBottomAnchor)
        XCTAssertTrue(anchor.scrollView === controller.messagesCollectionView)
        XCTAssertTrue(anchor.container === controller.inputContainerView)
    }

    /// An anchor built at init would hold the discarded default collection view.
    func testTheAnchorUsesACollectionViewAssignedAfterInit() throws {
        let controller = ReplacingCollectionViewController()
        controller.loadViewIfNeeded()
        let anchor = try XCTUnwrap(controller.chatBottomAnchor)
        XCTAssertTrue(anchor.scrollView === controller.replacement)
    }

    // MARK: - Layout

    func testTheBarSitsOnTheKeyboardGuideAcrossTheFullWidth() {
        let controller = MessagesViewController()
        show(controller)
        let bar = controller.inputContainerView.frame
        XCTAssertGreaterThan(bar.height, 0)
        XCTAssertEqual(bar.maxY, controller.view.keyboardLayoutGuide.layoutFrame.minY, accuracy: 0.5)
        XCTAssertEqual(bar.minX, 0)
        XCTAssertEqual(bar.width, controller.view.bounds.width)
    }

    func testTheCollectionViewInsetCoversTheBar() {
        let controller = MessagesViewController()
        show(controller)
        let collectionView = controller.messagesCollectionView
        let overlap = collectionView.frame.maxY - controller.inputContainerView.frame.minY
        // What the scroll view adds on its own (the bottom safe area) is not added twice
        let automatic = collectionView.adjustedContentInset.bottom - collectionView.contentInset.bottom
        XCTAssertEqual(collectionView.contentInset.bottom + automatic, overlap, accuracy: 0.5)
    }

    /// D3: what UIKit adds on its own (the bottom safe area) is not counted twice. A test window can
    /// have no safe area, which would make the check above vacuous, so give it a known one.
    func testTheInsetDoesNotCountTheBottomSafeAreaTwice() {
        let controller = MessagesViewController()
        controller.additionalSafeAreaInsets.bottom = 40
        show(controller)
        let collectionView = controller.messagesCollectionView
        let automatic = collectionView.adjustedContentInset.bottom - collectionView.contentInset.bottom
        XCTAssertGreaterThanOrEqual(automatic, 40, "precondition: UIKit adds the bottom safe area itself")
        let overlap = collectionView.frame.maxY - controller.inputContainerView.frame.minY
        XCTAssertEqual(collectionView.adjustedContentInset.bottom, overlap, accuracy: 0.5)
        // The bar sits on the safe area, so the inset MessageKit sets is just the bar
        XCTAssertEqual(collectionView.contentInset.bottom, controller.inputContainerView.bounds.height, accuracy: 0.5)
        XCTAssertEqual(collectionView.verticalScrollIndicatorInsets.bottom, collectionView.contentInset.bottom)
    }

    /// An interactive dismiss starts when the finger reaches the bar's top, not the keyboard's.
    func testKeyboardDismissPaddingIsTheBarsHeight() {
        let controller = MessagesViewController()
        show(controller)
        let height = controller.inputContainerView.bounds.height
        XCTAssertGreaterThan(height, 0)
        XCTAssertEqual(controller.view.keyboardLayoutGuide.keyboardDismissPadding, height, accuracy: 0.5)
    }

    // MARK: - Scroll forwarding

    /// UIKit's scroll callbacks reach the anchor: a status-bar style scroll to the top unpins.
    func testScrollToTopFromTheCollectionViewUnpins() throws {
        let controller = MessagesViewController()
        show(controller)
        let anchor = try XCTUnwrap(controller.chatBottomAnchor)
        XCTAssertTrue(anchor.isPinnedToBottom)
        let collectionView = controller.messagesCollectionView
        collectionView.delegate?.scrollViewDidScrollToTop?(collectionView)
        XCTAssertFalse(anchor.isPinnedToBottom)
    }

    func testAUserScrollFromTheCollectionViewReachesTheAnchor() async throws {
        let controller = MessagesViewController()
        let delegates = Delegates()
        let dataSource = MockMessagesDataSource()
        controller.messagesCollectionView.messagesLayoutDelegate = delegates
        controller.messagesCollectionView.messagesDisplayDelegate = delegates
        controller.messagesCollectionView.messagesDataSource = dataSource
        show(controller)
        dataSource.messages = (0..<40).map {
            MockMessage(text: "Message \($0)", user: dataSource.senders[$0 % 2], messageId: "m\($0)")
        }
        await dataSource.show(in: controller.messagesCollectionView)
        let collectionView = controller.messagesCollectionView
        collectionView.layoutIfNeeded()
        XCTAssertGreaterThan(collectionView.contentSize.height, collectionView.bounds.height * 2)

        let anchor = try XCTUnwrap(controller.chatBottomAnchor)
        anchor.scrollToBottom(animated: false)
        XCTAssertTrue(anchor.isPinnedToBottom)

        anchor.isUserDriving = { _ in true }
        collectionView.setContentOffset(CGPoint(x: 0, y: -collectionView.adjustedContentInset.top), animated: false)
        anchor.isUserDriving = { _ in false }
        XCTAssertFalse(anchor.isPinnedToBottom)
        // The collection view holds its delegates weakly
        withExtendedLifetime(delegates) {}
    }

    private final class Delegates: MessagesLayoutDelegate, MessagesDisplayDelegate { }
}
