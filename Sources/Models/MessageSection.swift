//
//  MessageSection.swift
//  MessageKit
//
//  Created by Dominique Tillman on 3/18/25.
//

import UIKit

public struct MessageSection: Hashable, Sendable {
    public let date: Date
    public let identifier: String
    
    public init(date: Date, identifier: String) {
        self.date = date
        self.identifier = identifier
    }
    public func hash(into hasher: inout Hasher) {
        hasher.combine(identifier)
        hasher.combine(date)
    }
}
