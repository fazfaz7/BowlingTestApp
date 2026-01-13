//
//  BowlingVisionApp.swift
//  BowlingVision
//
//  Created by Adrian Emmanuel Faz Mercado on 09/01/26.
//

import SwiftUI

@main
struct BowlingVisionApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }

        ImmersiveSpace(id: "BowlingGame") {
            ImmersiveBowlingView()
        }
    }
}
