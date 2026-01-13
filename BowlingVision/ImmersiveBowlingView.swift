//
//  ImmersiveBowlingView.swift
//  BowlingVision
//
//  Created by Claude on 09/01/26.
//

import SwiftUI
import RealityKit
import RealityKitContent

struct ImmersiveBowlingView: View {
    @State private var ballEntity: Entity?
    @State private var settings = GameSettings.shared
    @State private var isBallInMotion = false

    var body: some View {
        RealityView { content in
            print("🚀 Immersive bowling scene starting...")
            let ball = setupBowlingScene(content: content)
            ballEntity = ball
            print("🚀 Immersive bowling scene complete!")
        } update: { content in
            // Update ball position in real-time when settings change (only when not in motion)
            if let ball = ballEntity, !isBallInMotion {
                let ballRadius: Float = 0.11
                ball.position = [settings.ballPositionX, ballRadius + 0.05, settings.ballPositionZ]

                // Keep ball stationary while positioning (remove any motion)
                ball.components[PhysicsMotionComponent.self] = PhysicsMotionComponent(
                    linearVelocity: [0, 0, 0],
                    angularVelocity: [0, 0, 0]
                )
            }
        }
        .gesture(
            SpatialTapGesture()
                .targetedToAnyEntity()
                .onEnded { value in
                    print("🎯 Tapped entity: \(value.entity.name)")
                    if value.entity.name == "ball" {
                        throwBall(entity: value.entity)
                    }
                }
        )
    }

    private func setupBowlingScene(content: RealityViewContent) -> Entity {
        print("🟢 Setting up immersive bowling scene...")

        // Create LARGE test cubes to verify rendering
        let redCube = ModelEntity(
            mesh: .generateBox(size: 0.3),
            materials: [SimpleMaterial(color: .red, isMetallic: false)]
        )
        redCube.position = [0, 1.5, -2.0]  // At eye level (1.5m high), 2m in front
        content.add(redCube)
        print("🟢 Added RED TEST CUBE at \(redCube.position)")

        let greenCube = ModelEntity(
            mesh: .generateBox(size: 0.2),
            materials: [SimpleMaterial(color: .green, isMetallic: false)]
        )
        greenCube.position = [-0.5, 1.5, -2.0]  // Left side
        content.add(greenCube)
        print("🟢 Added GREEN CUBE at \(greenCube.position)")

        let yellowCube = ModelEntity(
            mesh: .generateBox(size: 0.2),
            materials: [SimpleMaterial(color: .yellow, isMetallic: false)]
        )
        yellowCube.position = [0.5, 1.5, -2.0]  // Right side
        content.add(yellowCube)
        print("🟢 Added YELLOW CUBE at \(yellowCube.position)")

        // Create ground plane to catch everything - smaller and visible
        let groundSize: Float = 5.0  // 5m x 5m floor
        let ground = ModelEntity(
            mesh: .generateBox(width: groundSize, height: 0.1, depth: groundSize),
            materials: [SimpleMaterial(color: .init(white: 0.6, alpha: 0.5), isMetallic: false)]
        )
        ground.position = [0, -0.05, -2.5]  // Below everything
        ground.components[PhysicsBodyComponent.self] = PhysicsBodyComponent(
            massProperties: .default,
            mode: .static
        )
        ground.components[CollisionComponent.self] = CollisionComponent(
            shapes: [.generateBox(width: groundSize, height: 0.1, depth: groundSize)]
        )
        content.add(ground)
        print("🟢 Added GROUND PLANE (5m x 5m) at \(ground.position)")

        // Create visible bowling lane on top of the ground
        let lane = ModelEntity(
            mesh: .generateBox(width: 0.6, height: 0.02, depth: 2.5),
            materials: [SimpleMaterial(color: .init(white: 0.9, alpha: 1.0), isMetallic: false)]
        )
        lane.position = [0, 0.02, -2.5]  // Just above ground
        content.add(lane)
        print("🟢 Added bowling LANE at \(lane.position)")

        // Create bowling ball - positioned ABOVE the ground
        let ballRadius: Float = 0.11
        let ball = ModelEntity(
            mesh: .generateSphere(radius: ballRadius),
            materials: [SimpleMaterial(color: .blue, isMetallic: false)]
        )
        // Use user-selected position from settings
        ball.position = [settings.ballPositionX, ballRadius + 0.05, settings.ballPositionZ]
        ball.name = "ball"

        ball.components[PhysicsBodyComponent.self] = PhysicsBodyComponent(
            massProperties: .init(mass: 1.0),
            mode: .dynamic
        )
        ball.components[CollisionComponent.self] = CollisionComponent(
            shapes: [.generateSphere(radius: ballRadius)],
            mode: .default,
            filter: .default
        )
        ball.components[InputTargetComponent.self] = InputTargetComponent()

        content.add(ball)
        print("🟢 Added BALL at \(ball.position)")

        // Create pins
        createPins(content: content)

        print("🟢 Total entities in scene: \(content.entities.count)")

        return ball
    }

    private func createPins(content: RealityViewContent) {
        // 10 pins in standard bowling triangle - MUCH CLOSER and BIGGER
        let pinPositions: [(x: Float, z: Float)] = [
            // Row 1 (1 pin - front)
            (0, -2.5),
            // Row 2 (2 pins)
            (-0.15, -2.7), (0.15, -2.7),
            // Row 3 (3 pins)
            (-0.3, -2.9), (0, -2.9), (0.3, -2.9),
            // Row 4 (4 pins - back)
            (-0.45, -3.1), (-0.15, -3.1), (0.15, -3.1), (0.45, -3.1)
        ]

        print("🎳 Creating 10 bowling pins...")

        for (index, position) in pinPositions.enumerated() {
            let pinHeight: Float = 0.4
            let pinRadius: Float = 0.08

            let pin = ModelEntity(
                mesh: .generateCylinder(height: pinHeight, radius: pinRadius),
                materials: [SimpleMaterial(color: .white, isMetallic: false)]
            )
            // Position pins standing on the ground (Y = height/2 so bottom touches ground at Y=0)
            pin.position = [position.x, pinHeight / 2 + 0.05, position.z]
            pin.name = "pin_\(index)"

            pin.components[PhysicsBodyComponent.self] = PhysicsBodyComponent(
                massProperties: .init(mass: 0.5),
                mode: .dynamic
            )
            pin.components[CollisionComponent.self] = CollisionComponent(
                shapes: [.generateCapsule(height: pinHeight, radius: pinRadius)],
                mode: .default,
                filter: .default
            )

            content.add(pin)
            print("🟢 Pin \(index + 1)/10 added at [\(position.x), \(pinHeight / 2), \(position.z)]")
        }

        print("🎳 All 10 pins created successfully!")
    }

    private func throwBall(entity: Entity) {
        guard entity.name == "ball", var physicsBody = entity.components[PhysicsBodyComponent.self] else {
            print("🔴 Cannot throw ball")
            return
        }

        // Mark ball as in motion to prevent position updates during throw
        isBallInMotion = true

        let ballRadius: Float = 0.11
        // Reset to user-selected position from settings
        entity.position = [settings.ballPositionX, ballRadius + 0.05, settings.ballPositionZ]
        physicsBody.mode = .dynamic
        entity.orientation = simd_quatf(angle: 0, axis: [0, 1, 0])
        entity.components[PhysicsBodyComponent.self] = physicsBody

        // Use velocity from user settings
        let userSpeed = settings.ballVelocity

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { [weak entity] in
            guard let entity = entity else { return }

            let velocity = SIMD3<Float>(0, 0, -userSpeed)  // User-controlled speed!
            entity.components[PhysicsMotionComponent.self] = PhysicsMotionComponent(
                linearVelocity: velocity,
                angularVelocity: [0, 0, 0]
            )

            print("🟡 Ball thrown! Velocity: \(velocity) (User set: \(userSpeed) m/s) from position: [\(entity.position.x), \(entity.position.y), \(entity.position.z)]")
        }

        // Reset motion flag after 4 seconds so user can reposition the ball
        DispatchQueue.main.asyncAfter(deadline: .now() + 4.0) {
            isBallInMotion = false
            print("✅ Ball ready to reposition")
        }
    }
}

#Preview {
    ImmersiveBowlingView()
}
