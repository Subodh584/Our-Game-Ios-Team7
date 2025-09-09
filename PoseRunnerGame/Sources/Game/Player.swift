import SpriteKit
import UIKit

/// Player character for the pose runner game with pose-based animations
public class Player: SKSpriteNode {
    
    // MARK: - Properties
    private var currentLane: GameTypes.Lane
    private var isJumping = false
    private var isCrouching = false
    private var isRunning = false
    public var hasShield = false
    
    // MARK: - Animation Properties
    private var idleTextures: [SKTexture] = []
    private var runningTextures: [SKTexture] = []
    private var jumpTexture: SKTexture?
    private var crouchTexture: SKTexture?
    
    // MARK: - Visual Effects
    private var shieldNode: SKShapeNode?
    private var trailEffect: SKEmitterNode?
    
    // MARK: - Physics
    private let baseSize = CGSize(width: 40, height: 60)
    private let jumpHeight: CGFloat = 150
    private let jumpDuration: TimeInterval = 0.8
    
    // MARK: - Initialization
    public init(lane: GameTypes.Lane) {
        self.currentLane = lane
        
        super.init(texture: nil, color: .clear, size: baseSize)
        
        setupTextures()
        setupPhysics()
        setupVisualEffects()
        
        // Start with idle animation
        startIdleAnimation()
        
        GameLogger.log("Player initialized in lane: \(lane)")
    }
    
    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    // MARK: - Setup Methods
    private func setupTextures() {
        // Create simple colored rectangles as placeholder textures
        // In a real game, these would be sprite sheet animations
        
        // Idle textures (standing pose variations)
        for i in 0..<4 {
            let texture = createPlayerTexture(color: UIColor.blue.withAlphaComponent(0.8 + 0.05 * CGFloat(i)))
            idleTextures.append(texture)
        }
        
        // Running textures (running cycle)
        for i in 0..<6 {
            let color = i % 2 == 0 ? UIColor.green : UIColor(red: 0, green: 0.5, blue: 0, alpha: 1.0)
            let texture = createPlayerTexture(color: color)
            runningTextures.append(texture)
        }
        
        // Jump texture (legs together, arms up)
        jumpTexture = createPlayerTexture(color: .orange, size: CGSize(width: 35, height: 70))
        
        // Crouch texture (smaller, wider)
        crouchTexture = createPlayerTexture(color: .brown, size: CGSize(width: 50, height: 40))
        
        // Set initial texture
        texture = idleTextures.first
    }
    
    private func createPlayerTexture(color: UIColor, size: CGSize? = nil) -> SKTexture {
        let textureSize = size ?? baseSize
        
        UIGraphicsBeginImageContext(textureSize)
        guard let context = UIGraphicsGetCurrentContext() else {
            return SKTexture()
        }
        
        // Draw main body
        context.setFillColor(color.cgColor)
        context.fill(CGRect(origin: .zero, size: textureSize))
        
        // Add simple features (head, body outline)
        context.setStrokeColor(UIColor.black.cgColor)
        context.setLineWidth(2)
        
        // Head
        let headSize = CGSize(width: textureSize.width * 0.6, height: textureSize.height * 0.3)
        let headRect = CGRect(
            x: (textureSize.width - headSize.width) / 2,
            y: textureSize.height - headSize.height,
            width: headSize.width,
            height: headSize.height
        )
        context.strokeEllipse(in: headRect)
        
        // Body
        let bodyRect = CGRect(
            x: textureSize.width * 0.2,
            y: 0,
            width: textureSize.width * 0.6,
            height: textureSize.height * 0.7
        )
        context.stroke(bodyRect)
        
        let image = UIGraphicsGetImageFromCurrentImageContext()
        UIGraphicsEndImageContext()
        
        return SKTexture(image: image!)
    }
    
    private func setupPhysics() {
        // Physics body for collision detection
        physicsBody = SKPhysicsBody(rectangleOf: size)
        physicsBody?.categoryBitMask = PhysicsCategory.player
        physicsBody?.contactTestBitMask = PhysicsCategory.obstacle | PhysicsCategory.collectible
        physicsBody?.collisionBitMask = PhysicsCategory.ground
        physicsBody?.affectedByGravity = true
        physicsBody?.allowsRotation = false
        physicsBody?.friction = 0.3
        physicsBody?.restitution = 0.0
        
        // Set initial properties
        physicsBody?.isDynamic = true
    }
    
    private func setupVisualEffects() {
        // Running trail effect
        if let trailEffect = createTrailEffect() {
            self.trailEffect = trailEffect
            trailEffect.position = CGPoint(x: 0, y: -size.height/2)
            addChild(trailEffect)
        }
    }
    
    private func createTrailEffect() -> SKEmitterNode? {
        let trail = SKEmitterNode()
        
        // Configure particle system for running dust
        trail.particleTexture = SKTexture(imageNamed: "spark") // Would need actual particle texture
        trail.particleBirthRate = 50
        trail.particleLifetime = 0.5
        trail.particleLifetimeRange = 0.2
        trail.particleScale = 0.3
        trail.particleScaleRange = 0.1
        trail.particleAlpha = 0.7
        trail.particleAlphaRange = 0.3
        trail.particleSpeed = 30
        trail.particleSpeedRange = 20
        trail.emissionAngle = CGFloat.pi / 2
        trail.emissionAngleRange = CGFloat.pi / 6
        trail.particleColor = UIColor.brown
        trail.particleColorBlendFactor = 1.0
        
        return trail
    }
    
    // MARK: - Animation Methods
    public func startRunning() {
        guard !isRunning else { return }
        
        isRunning = true
        
        // Start running animation
        let runningAnimation = SKAction.animate(with: runningTextures, timePerFrame: 0.1)
        let repeatRunning = SKAction.repeatForever(runningAnimation)
        
        run(repeatRunning, withKey: "running")
        
        // Start trail effect
        trailEffect?.isHidden = false
        
        GameLogger.log("Player started running")
    }
    
    public func stopRunning() {
        isRunning = false
        
        removeAction(forKey: "running")
        startIdleAnimation()
        
        // Stop trail effect
        trailEffect?.isHidden = true
        
        GameLogger.log("Player stopped running")
    }
    
    private func startIdleAnimation() {
        guard !isRunning else { return }
        
        let idleAnimation = SKAction.animate(with: idleTextures, timePerFrame: 0.5)
        let repeatIdle = SKAction.repeatForever(idleAnimation)
        
        run(repeatIdle, withKey: "idle")
    }
    
    public func returnToIdle() {
        // Return from special poses to normal state
        if isJumping {
            finishJump()
        }
        
        if isCrouching {
            finishCrouch()
        }
        
        // Resume running animation if game is active
        if isRunning {
            startRunning()
        } else {
            startIdleAnimation()
        }
    }
    
    // MARK: - Pose Actions
    public func jump() {
        guard !isJumping else { return }
        
        isJumping = true
        
        // Change texture to jump pose
        if let jumpTex = jumpTexture {
            texture = jumpTex
        }
        
        // Remove current animations
        removeAllActions()
        
        // Jump physics
        physicsBody?.velocity = CGVector(dx: 0, dy: 0)
        physicsBody?.applyImpulse(CGVector(dx: 0, dy: jumpHeight))
        
        // Jump animation sequence
        let jumpUp = SKAction.moveBy(x: 0, y: jumpHeight, duration: jumpDuration / 2)
        jumpUp.timingMode = .easeOut
        
        let jumpDown = SKAction.moveBy(x: 0, y: -jumpHeight, duration: jumpDuration / 2)
        jumpDown.timingMode = .easeIn
        
        let jumpSequence = SKAction.sequence([jumpUp, jumpDown])
        
        // Scale effect for impact
        let scaleUp = SKAction.scale(to: 1.1, duration: 0.1)
        let scaleDown = SKAction.scale(to: 1.0, duration: 0.1)
        let scaleSequence = SKAction.sequence([scaleUp, scaleDown])
        
        run(jumpSequence) { [weak self] in
            self?.finishJump()
        }
        
        run(scaleSequence)
        
        // Visual effects
        addJumpEffect()
        
        GameLogger.log("Player jumped")
    }
    
    public func crouch() {
        guard !isCrouching else { return }
        
        isCrouching = true
        
        // Change texture to crouch pose
        if let crouchTex = crouchTexture {
            texture = crouchTex
            size = CGSize(width: 50, height: 40)
        }
        
        // Remove current animations
        removeAllActions()
        
        // Crouch animation
        let crouchDown = SKAction.scale(to: 0.7, duration: 0.2)
        run(crouchDown)
        
        // Update physics body for smaller hitbox
        updatePhysicsForCrouch()
        
        GameLogger.log("Player crouched")
    }
    
    private func finishJump() {
        isJumping = false
        
        // Reset texture based on current state
        if isRunning {
            texture = runningTextures.first
        } else {
            texture = idleTextures.first
        }
        
        GameLogger.log("Player finished jumping")
    }
    
    private func finishCrouch() {
        isCrouching = false
        
        // Reset size and texture
        size = baseSize
        if isRunning {
            texture = runningTextures.first
        } else {
            texture = idleTextures.first
        }
        
        // Reset scale
        let standUp = SKAction.scale(to: 1.0, duration: 0.2)
        run(standUp)
        
        // Reset physics body
        updatePhysicsForStanding()
        
        GameLogger.log("Player finished crouching")
    }
    
    // MARK: - Physics Updates
    private func updatePhysicsForCrouch() {
        physicsBody = SKPhysicsBody(rectangleOf: CGSize(width: 50, height: 40))
        setupPhysicsProperties()
    }
    
    private func updatePhysicsForStanding() {
        physicsBody = SKPhysicsBody(rectangleOf: baseSize)
        setupPhysicsProperties()
    }
    
    private func setupPhysicsProperties() {
        physicsBody?.categoryBitMask = PhysicsCategory.player
        physicsBody?.contactTestBitMask = PhysicsCategory.obstacle | PhysicsCategory.collectible
        physicsBody?.collisionBitMask = PhysicsCategory.ground
        physicsBody?.affectedByGravity = true
        physicsBody?.allowsRotation = false
        physicsBody?.friction = 0.3
        physicsBody?.restitution = 0.0
        physicsBody?.isDynamic = true
    }
    
    // MARK: - Shield Power-up
    public func activateShield() {
        guard !hasShield else { return }
        
        hasShield = true
        
        // Create shield visual effect
        shieldNode = SKShapeNode(circleOfRadius: size.width * 0.7)
        shieldNode?.strokeColor = .cyan
        shieldNode?.lineWidth = 3
        shieldNode?.fillColor = UIColor.cyan.withAlphaComponent(0.3)
        shieldNode?.glowWidth = 5
        
        if let shield = shieldNode {
            addChild(shield)
            
            // Pulsing animation
            let pulseOut = SKAction.scale(to: 1.2, duration: 0.5)
            let pulseIn = SKAction.scale(to: 1.0, duration: 0.5)
            let pulse = SKAction.sequence([pulseOut, pulseIn])
            shield.run(SKAction.repeatForever(pulse))
        }
        
        GameLogger.log("Player shield activated")
    }
    
    public func deactivateShield() {
        guard hasShield else { return }
        
        hasShield = false
        
        // Remove shield with fade effect
        if let shield = shieldNode {
            let fadeOut = SKAction.fadeOut(withDuration: 0.3)
            let remove = SKAction.removeFromParent()
            shield.run(SKAction.sequence([fadeOut, remove]))
        }
        
        shieldNode = nil
        
        GameLogger.log("Player shield deactivated")
    }
    
    // MARK: - Visual Effects
    private func addJumpEffect() {
        // Dust cloud when landing
        let dustEffect = SKEmitterNode()
        dustEffect.particleTexture = SKTexture(imageNamed: "dust") // Would need actual texture
        dustEffect.particleBirthRate = 100
        dustEffect.particleLifetime = 0.3
        dustEffect.particleScale = 0.2
        dustEffect.particleAlpha = 0.8
        dustEffect.particleSpeed = 50
        dustEffect.emissionAngle = CGFloat.pi / 2
        dustEffect.emissionAngleRange = CGFloat.pi / 4
        dustEffect.particleColor = .brown
        
        dustEffect.position = CGPoint(x: 0, y: -size.height/2)
        addChild(dustEffect)
        
        // Remove effect after animation using SKAction
        let removeAction = SKAction.sequence([
            SKAction.wait(forDuration: 1.0),
            SKAction.removeFromParent()
        ])
        dustEffect.run(removeAction)
    }
    
    // MARK: - Lane Management
    public func updateLane(_ newLane: GameTypes.Lane) {
        currentLane = newLane
    }
    
    // MARK: - State Queries
    public var isInSpecialPose: Bool {
        return isJumping || isCrouching
    }
    
    public var canPerformAction: Bool {
        return !isInSpecialPose
    }
    
    public func stopAllActions() {
        removeAllActions()
    }
}
