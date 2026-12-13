//
//  SnapshotSection.swift
//  MessageKit
//
//  Created by Dom Tillman on 12/12/26.
//


import UIKit

/// A section and the messages shown in it, in order.
public struct SnapshotSection {
    public let identifier: MessageSection
    public let messages: [any MessageType]
    
    public init(identifier: MessageSection, messages: [any MessageType]) {
        self.identifier = identifier
        self.messages = messages
    }
}
