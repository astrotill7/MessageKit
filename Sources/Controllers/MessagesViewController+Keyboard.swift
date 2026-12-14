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

import UIKit

/// The input bar sits on `view.keyboardLayoutGuide`; `ChatBottomAnchor` keeps the messages above it.
extension MessagesViewController {
    // MARK: Internal

    /// Built in `viewDidLoad`, after the subviews are in place. Not at init: the app assigns its
    /// own `messagesCollectionView` after `super.init`, and an anchor built earlier would hold the
    /// discarded default one.
    internal func setupChatBottomAnchor() {
        state.chatBottomAnchor = ChatBottomAnchor(scrollView: messagesCollectionView, container: inputContainerView)
    }

    /// Called after every layout pass. An interactive dismiss starts when the finger reaches the
    /// bar's top, not the keyboard's; then the anchor measures the bar again.
    internal func updateKeyboardGeometry() {
        let padding = inputContainerView.bounds.height
        if view.keyboardLayoutGuide.keyboardDismissPadding != padding {
            view.keyboardLayoutGuide.keyboardDismissPadding = padding
        }
        chatBottomAnchor?.layoutDidChange()
    }
}
