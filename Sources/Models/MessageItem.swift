//
//  MessageItem.swift
//  MessageKit
//
//  Created by Dominique Tillman on 3/18/25.
//

import Foundation

/// Identifies a message in a `MessagesCollectionView` by its `messageId`. The message
/// itself is kept by `MessagesSnapshotController`, so a change of content is not a
/// change of identity.
public struct MessageItem: Hashable, Sendable {
    public let id: String

    public init(id: String) {
        self.id = id
    }

    static let typingIndicator = MessageItem(id: "messagekit.typing-indicator")
}
