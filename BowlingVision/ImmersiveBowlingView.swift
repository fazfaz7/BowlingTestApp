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
    @State private var pinEntities: [Entity] = []
    @State private var pinCheckTimer: Timer?
    @State private var pinKnockedStates: [Bool] = Array(repeating: false, count: 10)
    @State private var hudTextEntity: ModelEntity?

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

        /* Create LARGE test cubes to verify rendering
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

         */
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

        // Create visible bowling lane on top of the ground (wider to accommodate all pins)
        let lane = ModelEntity(
            mesh: .generateBox(width: 1.2, height: 0.02, depth: 2.5),
            materials: [SimpleMaterial(color: .init(white: 0.9, alpha: 1.0), isMetallic: false)]
        )
        lane.position = [0, 0.02, -2.5]  // Just above ground
        content.add(lane)
        print("🟢 Added bowling LANE (1.2m wide) at \(lane.position)")

        // Create bowling ball - positioned ABOVE the ground
        let ballRadius: Float = 0.15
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

        // Create HUD display for pin count
        createHUD(content: content)

        print("🟢 Total entities in scene: \(content.entities.count)")

        return ball
    }

    private func createHUD(content: RealityViewContent) {
        // Create 3D text showing pin count
        let textMesh = MeshResource.generateText(
            "Pins: 0/10",
            extrusionDepth: 0.02,
            font: .systemFont(ofSize: 0.15, weight: .bold),
            containerFrame: .zero,
            alignment: .center,
            lineBreakMode: .byWordWrapping
        )

        let textMaterial = SimpleMaterial(color: .white, isMetallic: false)
        let textEntity = ModelEntity(mesh: textMesh, materials: [textMaterial])

        // Position HUD at top center of view, close to user
        textEntity.position = [0, 1.8, -1.0]  // Above eye level, 1m in front

        hudTextEntity = textEntity
        content.add(textEntity)
        print("🟢 HUD display added at \(textEntity.position)")
    }

    private func updateHUD() {
        guard let hudEntity = hudTextEntity else { return }

        // Create updated text mesh
        let updatedTextMesh = MeshResource.generateText(
            "Pins: \(settings.pinsKnockedDown)/10",
            extrusionDepth: 0.02,
            font: .systemFont(ofSize: 0.15, weight: .bold),
            containerFrame: .zero,
            alignment: .center,
            lineBreakMode: .byWordWrapping
        )

        let textMaterial = SimpleMaterial(color: .white, isMetallic: false)
        hudEntity.model?.mesh = updatedTextMesh
        hudEntity.model?.materials = [textMaterial]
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

        // Define unique colors for each pin
        let pinColors: [UIColor] = [
            .red,       // Pin 1
            .blue,      // Pin 2
            .green,     // Pin 3
            .yellow,    // Pin 4
            .purple,    // Pin 5
            .orange,    // Pin 6
            .systemPink,    // Pin 7
            .cyan,      // Pin 8
            .brown,     // Pin 9
            .white      // Pin 10
        ]

        print("🎳 Creating 10 colored bowling pins...")

        for (index, position) in pinPositions.enumerated() {
            let pinHeight: Float = 0.4
            let pinRadius: Float = 0.08

            // Create pin with unique color
            let pin = ModelEntity(
                mesh: .generateCylinder(height: pinHeight, radius: pinRadius),
                materials: [SimpleMaterial(color: pinColors[index], isMetallic: false)]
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

            // Add number label to pin
            let numberText = "\(index + 1)"
            let textMesh = MeshResource.generateText(
                numberText,
                extrusionDepth: 0.01,
                font: .systemFont(ofSize: 0.1),
                containerFrame: .zero,
                alignment: .center,
                lineBreakMode: .byWordWrapping
            )

            let textMaterial = SimpleMaterial(color: .black, isMetallic: false)
            let textEntity = ModelEntity(mesh: textMesh, materials: [textMaterial])

            // Position text on the front of the pin
            textEntity.position = [0, 0, pinRadius + 0.005]  // Slightly in front
            textEntity.scale = [1, 1, 1]

            pin.addChild(textEntity)

            content.add(pin)
            pinEntities.append(pin)  // Store reference for detection
            print("🟢 Pin \(index + 1)/10 (\(pinColors[index])) added at [\(position.x), \(pinHeight / 2), \(position.z)]")
        }

        print("🎳 All 10 colored pins with numbers created successfully!")
    }

    private func throwBall(entity: Entity) {
        guard entity.name == "ball", var physicsBody = entity.components[PhysicsBodyComponent.self] else {
            print("🔴 Cannot throw ball")
            return
        }

        // Mark ball as in motion to prevent position updates during throw
        isBallInMotion = true

        // Start pin detection when ball is thrown
        startPinDetection()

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

        // Stop pin detection and return ball after 5 seconds
        DispatchQueue.main.asyncAfter(deadline: .now() + 5.0) { [weak entity] in
            stopPinDetection()

            // Automatically return ball to starting position
            if let ballEntity = entity {
                returnBallToStart(ballEntity)
            }

            isBallInMotion = false
            print("✅ Ball returned to start position | Final pins down: \(settings.pinsKnockedDown)/10")
        }
    }

    private func returnBallToStart(_ ball: Entity) {
        let ballRadius: Float = 0.11

        // Reset position to user-selected starting point
        ball.position = [settings.ballPositionX, ballRadius + 0.05, settings.ballPositionZ]

        // Reset orientation to upright
        ball.orientation = simd_quatf(angle: 0, axis: [0, 1, 0])

        // Clear all velocity (stop any motion)
        ball.components[PhysicsMotionComponent.self] = PhysicsMotionComponent(
            linearVelocity: [0, 0, 0],
            angularVelocity: [0, 0, 0]
        )

        print("🔵 Ball returned to position: [\(settings.ballPositionX), \(ballRadius + 0.05), \(settings.ballPositionZ)]")
    }

    // MARK: - Pin Detection

    private func startPinDetection() {
        print("🎯 Starting pin detection...")
        // Reset pin states when starting new throw
        pinKnockedStates = Array(repeating: false, count: 10)
        settings.pinsKnockedDown = 0

        // Reset HUD display
        updateHUD()

        pinCheckTimer?.invalidate()
        pinCheckTimer = Timer.scheduledTimer(withTimeInterval: 0.2, repeats: true) { _ in
            self.checkPinStates()
        }
    }

    private func stopPinDetection() {
        print("🎯 Stopping pin detection")
        pinCheckTimer?.invalidate()
        pinCheckTimer = nil
    }

    private func checkPinStates() {
        var newlyKnockedPins: [String] = []
        var totalKnockedCount = 0

        for (index, pin) in pinEntities.enumerated() {
            let isKnocked = isPinKnockedDown(pin)

            if isKnocked {
                totalKnockedCount += 1
                // Only log if this pin wasn't knocked before
                if !pinKnockedStates[index] {
                    newlyKnockedPins.append("Pin \(index + 1)")
                    pinKnockedStates[index] = true
                }
            }
        }

        // Update total count
        settings.pinsKnockedDown = totalKnockedCount

        // Update HUD display
        updateHUD()

        // Only print when NEW pins are knocked down
        if !newlyKnockedPins.isEmpty {
            print("🎳 Knocked down: \(newlyKnockedPins.joined(separator: ", ")) | Total: \(totalKnockedCount)/10")
        }
    }

    private func isPinKnockedDown(_ pin: Entity) -> Bool {
        // Get the pin's up vector (local Y-axis in world space)
        let upVector = pin.transform.matrix.columns.1
        let worldUp = SIMD3<Float>(0, 1, 0)

        // Calculate dot product to determine angle from vertical
        let dotProduct = dot(normalize(SIMD3(upVector.x, upVector.y, upVector.z)), worldUp)

        // If dot product < cos(45°) ≈ 0.707, pin is tilted more than 45°
        return dotProduct < 0.707
    }
}

#Preview {
    ImmersiveBowlingView()
}
