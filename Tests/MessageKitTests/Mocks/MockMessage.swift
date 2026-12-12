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

import AVFoundation
import CoreLocation
import Foundation
import UIKit
@testable import MessageKit

// MARK: - MockMessage

struct MockMessage: MessageType {
  // MARK: Lifecycle

  private init(kind: MessageKind, user: MockUser, messageId: String) {
    self.kind = kind
    self.user = user
    self.messageId = messageId
    sentDate = Date()
  }

  init(text: String, user: MockUser, messageId: String) {
    self.init(kind: .text(text), user: user, messageId: messageId)
  }

  init(attributedText: NSAttributedString, user: MockUser, messageId: String) {
    self.init(kind: .attributedText(attributedText), user: user, messageId: messageId)
  }

  init(emoji: String, user: MockUser, messageId: String) {
    self.init(kind: .emoji(emoji), user: user, messageId: messageId)
  }

  // MARK: Internal

  var messageId: String
  var sentDate: Date
  var kind: MessageKind
  var user: MockUser

  var sender: SenderType {
    user
  }
}
