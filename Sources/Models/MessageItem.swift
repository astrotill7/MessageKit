//
//  MessageItem.swift
//  MessageKit
//
//  Created by Dominique Tillman on 3/18/25.
//

import UIKit

public struct MessageItem: Hashable, Sendable {
    
    public let message: any MessageType
    
    public init(message: any MessageType) {
        self.message = message
    }
    
    public func hash(into hasher: inout Hasher) {
        hasher.combine(message.messageId)
        hasher.combine(message.sentDate)
        hashValueForKind(into: &hasher)
    }
    
    public func hashValueForKind(into hasher: inout Hasher) {
          switch message.kind {
          case .text(let string):
              hasher.combine(string)
          case .attributedText(let nsAttributedString):
              hasher.combine(nsAttributedString)
          case .photo(let mediaItem):
              hasher.combine(mediaItem.url ?? URL(string: String()))
          case .video(let mediaItem):
              hasher.combine(mediaItem.placeholderImage)
          case .location(let locationItem):
              hasher.combine(locationItem.location)
          case .emoji(let string):
              hasher.combine(string)
          case .audio(let audioItem):
              hasher.combine(audioItem.url)
          case .contact(let contactItem):
              hasher.combine(contactItem.displayName)
          case .linkPreview(let linkItem):
              hasher.combine(linkItem.url)
          case .custom(let value):
              return
          }
      }
      
      public static func == (lhs: MessageItem, rhs: MessageItem) -> Bool {
          return lhs.hashValue == rhs.hashValue
      }
}
