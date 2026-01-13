//
//  GameSettings.swift
//  BowlingVision
//
//  Created by Claude on 09/01/26.
//

import SwiftUI

@Observable
class GameSettings {
    var ballVelocity: Float = 8.0  // Default speed
    var ballPositionX: Float = 0.0  // Left/Right position (-0.25 to 0.25)
    var ballPositionZ: Float = -1.5  // Forward/Backward position (-1.0 to -2.0)
    var pinsKnockedDown: Int = 0  // Real-time pin count

    static let shared = GameSettings()
}
