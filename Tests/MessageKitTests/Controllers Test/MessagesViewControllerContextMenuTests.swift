// MIT License
//
// Copyright (c) 2017-2022 MessageKit
//
// Permission is hereby granted, free of charge, to any person obtaining a copy
// of this software and associated documentation files (the "Software"), to deal
// in the Software without restriction, including without limitation the rights
// to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
// copies of the Software, and to permit persons to whom the Software is
// furnished to do so, subject to the following conditions:
//
// The above copyright notice and this permission notice shall be included in all
// copies or substantial portions of the Software.
//
// THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
// IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
// FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
// AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
// LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
// OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
// SOFTWARE.

import XCTest
@testable import MessageKit

/// The long-press Copy menu. The action's handler is not reachable through public
/// UIKit API, so what it copies is covered by `copyableText` and the simulator check.
@MainActor
final class MessagesViewControllerContextMenuTests: XCTestCase {

    // MARK: - copyableText

    func testCopyableText_text() {
        XCTAssertEqual(MessagesViewController.copyableText(for: .text("hello")), "hello")
    }

    func testCopyableText_emoji() {
        XCTAssertEqual(MessagesViewController.copyableText(for: .emoji("🌩️")), "🌩️")
    }

    func testCopyableText_attributedTextIsPlainString() {
        let attributed = NSAttributedString(
            string: "bold",
            attributes: [.font: UIFont.boldSystemFont(ofSize: 12)])
        XCTAssertEqual(MessagesViewController.copyableText(for: .attributedText(attributed)), "bold")
    }

    func testCopyableText_customIsNil() {
        XCTAssertNil(MessagesViewController.copyableText(for: .custom(nil)))
    }

    // MARK: - Configuration

    func testConfiguration_textMessage_isOffered() async {
        let sut = await makeSUT(messageCount: 1)
        XCTAssertNotNil(configuration(sut, [IndexPath(item: 0, section: 0)]))
    }

    func testConfiguration_multipleItems_isNil() async {
        let sut = await makeSUT(messageCount: 2)
        XCTAssertNil(configuration(sut, [IndexPath(item: 0, section: 0), IndexPath(item: 0, section: 1)]))
    }

    func testConfiguration_noItems_isNil() async {
        let sut = await makeSUT(messageCount: 1)
        XCTAssertNil(configuration(sut, []))
    }

    func testConfiguration_typingIndicator_isNil() async {
        let sut = await makeSUT(messageCount: 1)
        sut.messagesCollectionView.snapshotController.setTypingIndicatorVisible(true, animated: false)
        XCTAssertTrue(sut.isSectionReservedForTypingIndicator(1))
        XCTAssertNil(configuration(sut, [IndexPath(item: 0, section: 1)]))
    }

    // MARK: Private

    // swiftlint:disable:next weak_delegate
    private var layoutDelegate = MockContextMenuLayoutDelegate()
    /// Kept alive here: the collection view holds its data source weakly.
    private var dataSource: MockMessagesDataSource?

    private func makeSUT(messageCount: Int) async -> MessagesViewController {
        let sut = MessagesViewController()
        let messagesDataSource = MockMessagesDataSource()
        dataSource = messagesDataSource
        sut.messagesCollectionView.messagesLayoutDelegate = layoutDelegate
        sut.messagesCollectionView.messagesDisplayDelegate = layoutDelegate
        sut.messagesCollectionView.messagesDataSource = messagesDataSource
        _ = sut.view
        sut.view.layoutIfNeeded()
        messagesDataSource.messages = (0..<messageCount).map { index in
            MockMessage(
                text: "Text \(index)",
                user: messagesDataSource.senders[index % messagesDataSource.senders.count],
                messageId: "id_\(index)")
        }
        await messagesDataSource.show(in: sut.messagesCollectionView)
        return sut
    }

    private func configuration(
        _ sut: MessagesViewController,
        _ indexPaths: [IndexPath])
        -> UIContextMenuConfiguration?
    {
        sut.collectionView(
            sut.messagesCollectionView,
            contextMenuConfigurationForItemsAt: indexPaths,
            point: .zero)
    }
}

// MARK: - MockContextMenuLayoutDelegate

private class MockContextMenuLayoutDelegate: MessagesLayoutDelegate, MessagesDisplayDelegate { }
