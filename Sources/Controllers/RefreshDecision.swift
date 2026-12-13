//
//  RefreshDecision.swift
//  MessageKit
//
//  Created by Dom Tillman on 12/12/26.
//


import UIKit

/// How the cells of a section are brought up to date.
public enum RefreshDecision {
    /// Keeps the existing cells and configures them again.
    case reconfigure
    /// Replaces the cells, which also measures them again.
    case reload
}
