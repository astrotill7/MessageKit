//
//  MessagesDiffableDataSource.swift
//  MessageKit
//
//  Created by Dominique Tillman on 3/18/25.
//

import Foundation
import UIKit

@MainActor
public protocol MessagesDiffableDataSource: MessagesDataSource, Sendable {

    var dataSource: UICollectionViewDiffableDataSource<MessageSection, MessageItem> { get set }
    
    func provideDiffableDataSource(
        in messageCollectionView: MessagesCollectionView
    ) -> UICollectionViewDiffableDataSource<MessageSection, MessageItem>
    
    func provideCellConfiguration(
        _ collectionView: UICollectionView,
        at section: IndexPath,
        for item: MessageItem
    ) -> UICollectionViewCell?
    
    func provideSupplementaryViewConfiguration(
        _ collectionView: UICollectionView,
        ofKind kind: String,
        at indexPath: IndexPath
    ) -> UICollectionReusableView?
    
}


public extension MessagesDiffableDataSource {
    
    func provideDiffableDataSource(
        in messagesCollectionView: MessagesCollectionView
    ) -> UICollectionViewDiffableDataSource<MessageSection, MessageItem> {
        
        let dataSource = UICollectionViewDiffableDataSource<MessageSection, MessageItem>(
            collectionView: messagesCollectionView as UICollectionView,
            cellProvider: { collectionView, indexPath, identifier in
                let item = self.provideCellConfiguration(
                    collectionView,
                    at: indexPath,
                    for: identifier
                )
                return item
            }
        )
        return dataSource
    }
    
    func provideCellConfiguration(
        _ collectionView: UICollectionView,
        at section: IndexPath,
        for item: MessageItem
    ) -> UICollectionViewCell? {
       
        guard let messagesCollectionView = collectionView as? MessagesCollectionView else {
            return nil
        }
        
        if messagesCollectionView.isSectionReservedForTypingIndicator(section.section) {
            return typingIndicator(at: section, in: messagesCollectionView)
        }
        
        let message = item.message
        
        switch message.kind {
        case .text, .attributedText, .emoji:
            if let cell = textCell(for: message, at: section, in: messagesCollectionView) {
                return cell
            } else {
                let cell = messagesCollectionView.dequeueReusableCell(TextMessageCell.self, for: section)
                cell.configure(with: message, at: section, and: messagesCollectionView)
                return cell
            }
        case .photo, .video:
            if let cell = photoCell(for: message, at: section, in: messagesCollectionView) {
                return cell
            } else {
                let cell = messagesCollectionView.dequeueReusableCell(MediaMessageCell.self, for: section)
                cell.configure(with: message, at: section, and: messagesCollectionView)
                return cell
            }
        case .location:
            if let cell = locationCell(for: message, at: section, in: messagesCollectionView) {
                return cell
            } else {
                let cell = messagesCollectionView.dequeueReusableCell(LocationMessageCell.self, for: section)
                cell.configure(with: message, at: section, and: messagesCollectionView)
                return cell
            }
        case .audio:
            if let cell = audioCell(for: message, at: section, in: messagesCollectionView) {
                return cell
            } else {
                let cell = messagesCollectionView.dequeueReusableCell(AudioMessageCell.self, for: section)
                cell.configure(with: message, at: section, and: messagesCollectionView)
                return cell
            }
        case .contact:
            if let cell = contactCell(for: message, at: section, in: messagesCollectionView) {
                return cell
            } else {
                let cell = messagesCollectionView.dequeueReusableCell(ContactMessageCell.self, for: section)
                cell.configure(with: message, at: section, and: messagesCollectionView)
                return cell
            }
        case .linkPreview:
            let cell = messagesCollectionView.dequeueReusableCell(LinkPreviewMessageCell.self, for: section)
            cell.configure(with: message, at: section, and: messagesCollectionView)
            return cell
        case .custom:
            return customCell(for: message, at: section, in: messagesCollectionView)
        }
    }
    
    func provideSupplementaryViewConfiguration(
        _ collectionView: UICollectionView,
        ofKind kind: String,
        at indexPath: IndexPath
    ) -> UICollectionReusableView? {
        
        guard let messagesCollectionView = collectionView as? MessagesCollectionView else {
            fatalError(MessageKitError.notMessagesCollectionView)
        }
        guard let displayDelegate = messagesCollectionView.messagesDisplayDelegate else {
            fatalError(MessageKitError.nilMessagesDisplayDelegate)
        }
        switch kind {
        case UICollectionView.elementKindSectionHeader:
            return displayDelegate.messageHeaderView(
                for: indexPath,
                in: messagesCollectionView
            )
        case UICollectionView.elementKindSectionFooter:
            return displayDelegate.messageFooterView(
                for: indexPath,
                in: messagesCollectionView
            )
        default:
            return nil
        }
        
    }
    
}
