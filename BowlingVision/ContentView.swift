//
//  ContentView.swift
//  BowlingVision
//
//  Created by Adrian Emmanuel Faz Mercado on 09/01/26.
//

import SwiftUI
import RealityKit
import RealityKitContent

struct ContentView: View {
    @State private var score = 0
    @State private var pinsKnockedDown = 0
    @Environment(\.openImmersiveSpace) private var openImmersiveSpace
    @Environment(\.dismissImmersiveSpace) private var dismissImmersiveSpace
    @State private var immersiveSpaceIsShown = false
    @State private var settings = GameSettings.shared

    var body: some View {
        VStack(spacing: 30) {
            Text("🎳 Bowling Vision")
                .font(.extraLargeTitle)
                .fontWeight(.bold)

            Text("Score: \(score) | Pins: \(pinsKnockedDown)/10")
                .font(.title)

            // Ball Velocity Control
            VStack(spacing: 10) {
                Text("Ball Speed: \(String(format: "%.1f", settings.ballVelocity)) m/s")
                    .font(.title3)
                    .fontWeight(.semibold)

                Slider(value: $settings.ballVelocity, in: 3.0...15.0, step: 0.5)
                    .frame(width: 300)

                HStack(spacing: 20) {
                    Button("Slow (5)") {
                        settings.ballVelocity = 5.0
                    }
                    .buttonStyle(.bordered)

                    Button("Medium (8)") {
                        settings.ballVelocity = 8.0
                    }
                    .buttonStyle(.bordered)

                    Button("Fast (12)") {
                        settings.ballVelocity = 12.0
                    }
                    .buttonStyle(.bordered)
                }
                .font(.caption)
            }
            .padding()
            .background(Color.secondary.opacity(0.1))
            .cornerRadius(12)

            // Ball Position Control
            VStack(spacing: 10) {
                Text("Ball Position")
                    .font(.title3)
                    .fontWeight(.semibold)

                HStack(spacing: 20) {
                    VStack {
                        Text("Left/Right: \(String(format: "%.2f", settings.ballPositionX))m")
                            .font(.caption)
                        Slider(value: $settings.ballPositionX, in: -0.25...0.25, step: 0.05)
                            .frame(width: 200)
                    }

                    VStack {
                        Text("Distance: \(String(format: "%.2f", settings.ballPositionZ))m")
                            .font(.caption)
                        Slider(value: $settings.ballPositionZ, in: -2.0...(-1.0), step: 0.1)
                            .frame(width: 200)
                    }
                }

                Button("Reset Position (Center)") {
                    settings.ballPositionX = 0.0
                    settings.ballPositionZ = -1.5
                }
                .buttonStyle(.bordered)
                .font(.caption)
            }
            .padding()
            .background(Color.secondary.opacity(0.1))
            .cornerRadius(12)

            VStack(spacing: 20) {
                if !immersiveSpaceIsShown {
                    Button("Start Bowling Game") {
                        Task {
                            await openImmersiveSpace(id: "BowlingGame")
                            immersiveSpaceIsShown = true
                            print("🚀 Opened immersive space")
                        }
                    }
                    .buttonStyle(.borderedProminent)
                    .font(.title2)

                    Text("This will open a 3D bowling game in your space!")
                        .font(.caption)
                        .foregroundColor(.secondary)
                } else {
                    Button("Close Bowling Game") {
                        Task {
                            await dismissImmersiveSpace()
                            immersiveSpaceIsShown = false
                            print("🔴 Closed immersive space")
                        }
                    }
                    .buttonStyle(.bordered)

                    Text("Tap the blue ball to throw it!\nAdjust speed with slider above.")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                }

                Button("Reset Score") {
                    score = 0
                    pinsKnockedDown = 0
                }
                .buttonStyle(.bordered)
            }
        }
        .padding(40)
    }
}

#Preview(windowStyle: .automatic) {
    ContentView()
}
