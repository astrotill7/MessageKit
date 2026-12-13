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

import Foundation
import UIKit

// MARK: - Typing Indicator API

extension MessagesViewController {
    // MARK: Open

    /// Sets the typing indicator state by inserting/deleting the `TypingBubbleCell`
    ///
    /// - Parameters:
    ///   - isHidden: A Boolean value that is to be the new state of the typing indicator
    ///   - animated: A Boolean value determining if the insertion is to be animated
    ///   - updates: A block of code that is executed with the insertion/deletion
    ///   - completion: A completion block to execute after the insertion/deletion. It
    ///                 receives `false`, at once, if the typing indicator was already
    ///                 in the requested state; `updates` is not executed in that case.
    @objc
    open func setTypingIndicatorViewHidden(
        _ isHidden: Bool,
        animated: Bool,
        whilePerforming updates: (() -> Void)? = nil,
        completion: ((Bool) -> Void)? = nil)
    {
        let changed = messagesCollectionView.snapshotController.setTypingIndicatorVisible(
            !isHidden,
            animated: animated,
            completion: { completion?(true) }
        )
        guard changed else {
            completion?(false)
            return
        }
        updates?()
    }

    // MARK: Public

    public var isTypingIndicatorHidden: Bool {
        messagesCollectionView.isTypingIndicatorHidden
    }

    /// - Parameter section
    /// - Returns: A Boolean indicating if the TypingIndicator should be presented at the given section
    public func isSectionReservedForTypingIndicator(_ section: Int) -> Bool {
        messagesCollectionView.isSectionReservedForTypingIndicator(section)
    }
}
