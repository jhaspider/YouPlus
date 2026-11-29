//
//  Item.swift
//  YouPlus
//
//  Created by Amarjit Jha on 29/11/26.
//

import Foundation
import SwiftData

@Model
final class Item {
    var timestamp: Date
    
    init(timestamp: Date) {
        self.timestamp = timestamp
    }
}
