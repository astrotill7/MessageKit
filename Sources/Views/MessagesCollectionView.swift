// MIT License
//
// Copyright (c) 2017-2020 MessageKit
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

import Foundation
import UIKit

open class MessagesCollectionView: UICollectionView {
    // MARK: Lifecycle
    
    // MARK: - Initializers
    
    public override init(frame: CGRect, collectionViewLayout layout: UICollectionViewLayout) {
        super.init(frame: frame, collectionViewLayout: layout)
        backgroundColor = .collectionViewBackground
        registerReusableViews()
        setupGestureRecognizers()
        // Created now so that the collection view has its data source from the start
        _ = snapshotController
    }
    
    required public init?(coder _: NSCoder) {
        super.init(frame: .zero, collectionViewLayout: MessagesCollectionViewFlowLayout())
    }
    
    public convenience init() {
        self.init(frame: .zero, collectionViewLayout: MessagesCollectionViewFlowLayout())
    }
    
    // MARK: Open
    
    // MARK: - Properties
    
    open weak var messagesDataSource: MessagesDataSource?
    
    open weak var messagesDisplayDelegate: MessagesDisplayDelegate?
    
    open weak var messagesLayoutDelegate: MessagesLayoutDelegate?
    
    open weak var messageCellDelegate: MessageCellDelegate?
    
    open var isTypingIndicatorHidden: Bool {
        !snapshotController.isTypingIndicatorVisible
    }
    
    open var messagesCollectionViewFlowLayout: MessagesCollectionViewFlowLayout {
        guard let layout = collectionViewLayout as? MessagesCollectionViewFlowLayout else {
            fatalError(MessageKitError.layoutUsedOnForeignType)
        }
        return layout
    }
    
    @objc
    open func handleTapGesture(_ gesture: UIGestureRecognizer) {
        guard gesture.state == .ended else { return }
        
        let touchLocation = gesture.location(in: self)
        guard let indexPath = indexPathForItem(at: touchLocation) else { return }
        
        let cell = cellForItem(at: indexPath) as? MessageCollectionViewCell
        cell?.handleTapGesture(gesture)
    }
    
    // MARK: Public
    
    // NOTE: It's possible for small content size this wouldn't work - https://github.com/MessageKit/MessageKit/issues/725
    public func scrollToLastItem(at pos: UICollectionView.ScrollPosition = .bottom, animated: Bool = true) {
        guard let indexPathForLastItem = snapshotController.indexPathForLastItem else { return }
        // Store the current content offset
        let originalOffset = contentOffset
        // Scroll to the item without animation to get the desired offset
        scrollToItem(at: indexPathForLastItem, at: pos, animated: false)
        let targetOffset = contentOffset

        // Immediately reset the content offset to the original, without animation
        setContentOffset(originalOffset, animated: false)

        // Calculate the adjusted offset, considering the section insets
        let sectionInsetBottom = (collectionViewLayout as? UICollectionViewFlowLayout)?.sectionInset.bottom ?? 0
        let adjustedOffset = CGPoint(x: targetOffset.x, y: targetOffset.y + sectionInsetBottom)

        // Scroll to the adjusted offset, with or without animation based on the method parameter
        setContentOffset(adjustedOffset, animated: animated)
    }
    
    public func reloadDataAndKeepOffset() {
        // stop scrolling
        setContentOffset(contentOffset, animated: false)
        
        // calculate the offset and reloadData
        let beforeContentSize = contentSize
        reloadData()
        layoutIfNeeded()
        let afterContentSize = contentSize
        
        // reset the contentOffset after data is updated
        let newOffset = CGPoint(
            x: contentOffset.x + (afterContentSize.width - beforeContentSize.width),
            y: contentOffset.y + (afterContentSize.height - beforeContentSize.height)
        )
        setContentOffset(newOffset, animated: false)
    }
    
    /// Owns this collection view's data source. All changes to the messages on screen,
    /// and to the typing indicator, go through it.
    public private(set) lazy var snapshotController = MessagesSnapshotController(collectionView: self)
    
    /// - Returns: A Boolean indicating if the TypingIndicator should be presented at the given section
    public func isSectionReservedForTypingIndicator(_ section: Int) -> Bool {
        messagesCollectionViewFlowLayout.isSectionReservedForTypingIndicator(section)
    }
    
    // MARK: - View Register/Dequeue
    
    /// Registers a particular cell using its reuse-identifier
    public func register<T: UICollectionViewCell>(_ cellClass: T.Type) {
        register(cellClass, forCellWithReuseIdentifier: String(describing: T.self))
    }
    
    /// Generically dequeues a cell of the correct type allowing you to avoid scattering your code with guard-let-else-fatal
    public func dequeueReusableCell<T: UICollectionViewCell>(_ cellClass: T.Type, for indexPath: IndexPath) -> T {
        guard let cell = dequeueReusableCell(withReuseIdentifier: String(describing: T.self), for: indexPath) as? T else {
            fatalError("Unable to dequeue \(String(describing: cellClass)) with reuseId of \(String(describing: T.self))")
        }
        return cell
    }
    
    // MARK: Internal
    
    /// Display the date of message by swiping left.
    /// The default value of this property is `false`.
    internal var showMessageTimestampOnSwipeLeft = false
    
    // MARK: Private
    
    // MARK: - Methods
    
    private func registerReusableViews() {
        register(TextMessageCell.self)
        register(TypingIndicatorCell.self)
        register(DetachedPlaceholderCell.self)
    }
    
    private func setupGestureRecognizers() {
        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(handleTapGesture(_:)))
        tapGesture.delaysTouchesBegan = true
        addGestureRecognizer(tapGesture)
    }
}

/// Handed to UIKit when it asks for a cell after the chat's data source is gone. Never shown.
final class DetachedPlaceholderCell: UICollectionViewCell { }
