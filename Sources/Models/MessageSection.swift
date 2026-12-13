//
//  MessageSection.swift
//  MessageKit
//
//  Created by Dominique Tillman on 3/18/25.
//

import Foundation

/// Identifies a section of a `MessagesCollectionView`. Two sections are the same section
/// when their ids are equal.
public struct MessageSection: Hashable, Sendable {
    
    private static let TYPING_INDICATOR_ID = "messagekit.typing-indicator"
    static let typingIndicator = MessageSection(id: TYPING_INDICATOR_ID)
    
    public let id: String

    public init(id: String) {
        self.id = id
    }
}
