//
//  TypingIndicatorSection.swift
//  MessageKit
//
//  Created by Dominique Tillman on 3/19/25.
//

import UIKit

struct TypingSender: SenderType {
    var senderId: String = String()
    var displayName: String = String()
}

struct TypingIndicatorItem: MessageType {
    let sender: any SenderType = TypingSender()
    let messageId: String = String()
    let sentDate: Date = Date()
    nonisolated(unsafe) let kind: MessageKind = .custom(nil)
}

@MainActor
internal struct TypingIndicatorSection {
    
    internal static let identifier = "typingIndicator"
    
    let section: MessageSection
    let items: [MessageItem]
    
    internal static var shared: TypingIndicatorSection = {
        let formatter = DateFormatter()
        formatter.dateFormat = "MM/dd/yyyy"
        let date = formatter.date(from: "08/05/2009") ?? Date()
        return TypingIndicatorSection(
            section: MessageSection(date: date, identifier: identifier),
            items: [MessageItem(message: TypingIndicatorItem())]
        )
    }()
}

