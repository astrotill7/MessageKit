//
//  MessagesSnapshotController.swift
//  MessageKit
//

import UIKit

/// Owns the diffable data source of a `MessagesCollectionView`.
///
/// The snapshot is the only record of which sections and items exist and in what order.
/// Every write goes through this class, which stores each message in the same call that
/// changes the snapshot, so the two cannot drift apart.
///
/// The typing indicator is a section of its own and is always the last one.
@MainActor
public final class MessagesSnapshotController {

    // MARK: Private variables

    private typealias DataSource = UICollectionViewDiffableDataSource<MessageSection, MessageItem>
    private typealias Snapshot = NSDiffableDataSourceSnapshot<MessageSection, MessageItem>

    private let dataSource: DataSource
    private weak var collectionView: MessagesCollectionView?
    private var messages: [MessageItem: any MessageType] = [:]

    
    // MARK: Lifecycle

    init(collectionView: MessagesCollectionView) {
        self.collectionView = collectionView
        dataSource = DataSource(collectionView: collectionView) { collectionView, indexPath, item in
            guard let collectionView = collectionView as? MessagesCollectionView else {
                fatalError(MessageKitError.notMessagesCollectionView)
            }
            return collectionView.snapshotController.cell(for: item, at: indexPath, in: collectionView)
        }
    }

    private static func store(
        _ newMessages: [any MessageType],
        in messages: inout [MessageItem: any MessageType]
    ) -> [MessageItem] {
        newMessages.map { message in
            let item = MessageItem(id: message.messageId)
            messages[item] = message
            return item
        }
    }

    private static func appendTypingIndicator(to snapshot: inout Snapshot) {
        snapshot.appendSections([.typingIndicator])
        snapshot.appendItems([.typingIndicator], toSection: .typingIndicator)
    }

    private static func mark(_ section: MessageSection, in snapshot: inout Snapshot, for refresh: RefreshDecision) {
        switch refresh {
        case .reconfigure:
            snapshot.reconfigureItems(snapshot.itemIdentifiers(inSection: section))
        case .reload:
            snapshot.reloadSections([section])
        }
    }

    private func required(_ message: (any MessageType)?, at indexPath: IndexPath) -> any MessageType {
        guard let message else {
            assertionFailure("No message is stored for \(indexPath)")
            return MissingMessage()
        }
        return message
    }

    private func numberOfItems(inSection section: Int) -> Int {
        guard let collectionView else { return 0 }
        return dataSource.collectionView(collectionView, numberOfItemsInSection: section)
    }

    private func cell(
        for item: MessageItem,
        at indexPath: IndexPath,
        in collectionView: MessagesCollectionView
    ) -> UICollectionViewCell {
        guard let messagesDataSource = collectionView.messagesDataSource else {
            // The chat is gone but UIKit still asks for a cell (prefetch, layout). Nothing will show it.
            return collectionView.dequeueReusableCell(DetachedPlaceholderCell.self, for: indexPath)
        }
        if item == .typingIndicator {
            return messagesDataSource.typingIndicator(at: indexPath, in: collectionView)
        }
        let message = required(messages[item], at: indexPath)
        switch message.kind {
        case .text, .attributedText, .emoji:
            if let cell = messagesDataSource.textCell(for: message, at: indexPath, in: collectionView) {
                return cell
            }
            let cell = collectionView.dequeueReusableCell(TextMessageCell.self, for: indexPath)
            cell.configure(with: message, at: indexPath, and: collectionView)
            return cell
        case .custom:
            return messagesDataSource.customCell(for: message, at: indexPath, in: collectionView)
        }
    }
    
    // MARK: Public

    /// The number of sections, including the typing indicator's when it is showing.
    public var numberOfSections: Int {
        guard let collectionView else { return 0 }
        return dataSource.numberOfSections(in: collectionView)
    }

    public var isTypingIndicatorVisible: Bool {
        dataSource.index(for: .typingIndicator) != nil
    }

    /// The last item of the last section that has one. The typing indicator counts.
    public var indexPathForLastItem: IndexPath? {
        for section in stride(from: numberOfSections - 1, through: 0, by: -1) {
            let items = numberOfItems(inSection: section)
            if items > 0 {
                return IndexPath(item: items - 1, section: section)
            }
        }
        return nil
    }

    public func section(at index: Int) -> MessageSection? {
        dataSource.sectionIdentifier(for: index)
    }

    public func index(of section: MessageSection) -> Int? {
        dataSource.index(for: section)
    }

    public func isTypingIndicatorSection(_ index: Int) -> Bool {
        section(at: index) == .typingIndicator
    }

    /// The message at an index path, or `nil` for the typing indicator and for an index
    /// path outside the snapshot.
    public func message(at indexPath: IndexPath) -> (any MessageType)? {
        dataSource.itemIdentifier(for: indexPath).flatMap { messages[$0] }
    }

    // MARK: - Writing

    /// Replaces all sections. The typing indicator stays if it is showing.
    ///
    /// A message that was already shown keeps its cell as it is, even if its content
    /// differs. Use `updateMessages(in:to:refresh:)` to show changed content.
    public func setSections(_ sections: [SnapshotSection], animated: Bool) async {
        var snapshot = Snapshot()
        var messages: [MessageItem: any MessageType] = [:]
        for section in sections {
            snapshot.appendSections([section.identifier])
            snapshot.appendItems(Self.store(section.messages, in: &messages), toSection: section.identifier)
        }
        if isTypingIndicatorVisible {
            Self.appendTypingIndicator(to: &snapshot)
        }
        self.messages = messages
        await dataSource.apply(snapshot, animatingDifferences: animated)
    }

    /// Adds a section after the existing ones and before the typing indicator.
    /// Does nothing if a section with the same identifier is already there.
    public func appendSection(_ section: SnapshotSection, animated: Bool) async {
        guard index(of: section.identifier) == nil else { return }
        var snapshot = dataSource.snapshot()
        if isTypingIndicatorVisible {
            snapshot.insertSections([section.identifier], beforeSection: .typingIndicator)
        } else {
            snapshot.appendSections([section.identifier])
        }
        snapshot.appendItems(Self.store(section.messages, in: &messages), toSection: section.identifier)
        await dataSource.apply(snapshot, animatingDifferences: animated)
    }

    /// Replaces the messages of a section and brings its cells up to date.
    /// Does nothing if the section is not in the snapshot.
    public func updateMessages(
        in section: MessageSection,
        to newMessages: [any MessageType],
        refresh: RefreshDecision
    ) async {
        guard section != .typingIndicator, index(of: section) != nil else { return }
        var snapshot = dataSource.snapshot()
        let oldItems = snapshot.itemIdentifiers(inSection: section)
        oldItems.forEach { messages[$0] = nil }
        let newItems = Self.store(newMessages, in: &messages)
        if newItems != oldItems {
            snapshot.deleteItems(oldItems)
            snapshot.appendItems(newItems, toSection: section)
        }
        Self.mark(section, in: &snapshot, for: refresh)
        await dataSource.apply(snapshot, animatingDifferences: false)
    }

    /// Brings the cells of a section up to date when what they show has changed outside
    /// the stored messages. Does nothing if the section is not in the snapshot.
    public func refreshSection(_ section: MessageSection, _ refresh: RefreshDecision) async {
        guard section != .typingIndicator, index(of: section) != nil else { return }
        var snapshot = dataSource.snapshot()
        Self.mark(section, in: &snapshot, for: refresh)
        await dataSource.apply(snapshot, animatingDifferences: false)
    }

    /// Shows or hides the typing indicator.
    ///
    /// - Returns: `false` if the indicator was already in the requested state, in which
    ///   case nothing happens and `completion` is not called.
    @discardableResult
    public func setTypingIndicatorVisible(
        _ visible: Bool,
        animated: Bool,
        completion: (() -> Void)? = nil
    ) -> Bool {
        guard visible != isTypingIndicatorVisible else { return false }
        var snapshot = dataSource.snapshot()
        if visible {
            Self.appendTypingIndicator(to: &snapshot)
        } else {
            snapshot.deleteSections([.typingIndicator])
        }
        dataSource.apply(snapshot, animatingDifferences: animated, completion: completion)
        return true
    }

    // MARK: Internal

    /// The message at an index path that the layout or a cell is asking about.
    func requiredMessage(at indexPath: IndexPath) -> any MessageType {
        required(message(at: indexPath), at: indexPath)
    }

    
}

// MARK: - MissingMessage

/// Stands in for a message that should have been stored, in release builds only.
private struct MissingMessage: MessageType {
    struct Sender: SenderType {
        let senderId = ""
        let displayName = ""
    }

    let sender: any SenderType = Sender()
    let messageId = ""
    let sentDate = Date.distantPast
    let kind = MessageKind.text("")
}
