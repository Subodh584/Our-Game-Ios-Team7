import SpriteKit
import UIKit

/// Manages obstacle generation, movement, and collision for the endless runner
public class ObstacleManager: SKNode {
    
    // MARK: - Delegate
    weak var delegate: ObstacleManagerDelegate?
    
    // MARK: - Properties
    private let sceneSize: CGSize
    private let lanePositions: [CGFloat]
    private var isGenerating = false
    private var lastObstacleTime: TimeInterval = 0
    private var currentDifficulty = 1
    
    // MARK: - Obstacle Generation
    private let baseObstacleInterval: TimeInterval = 2.0
    private let minObstacleInterval: TimeInterval = 0.8
    private let difficultyIncreaseRate: TimeInterval = 30.0 // Increase difficulty every 30 seconds
    
    // MARK: - Obstacle Pools
    private var obstaclePool: [GameTypes.ObstacleType: [SKNode]] = [:]
    private var collectiblePool: [SKNode] = []
    private var activeObstacles: [SKNode] = []
    
    // MARK: - Visual Styles
    private let obstacleColors: [GameTypes.ObstacleType: UIColor] = [
        .high: .red,
        .low: .orange,
        .left: .purple,
        .right: .purple,
        .bonus: .yellow
    ]
    
    // MARK: - Initialization
    public init(sceneSize: CGSize, lanePositions: [CGFloat]) {
        self.sceneSize = sceneSize
        self.lanePositions = lanePositions
        
        super.init()
        
        setupObstaclePools()
        
        GameLogger.log("ObstacleManager initialized")
    }
    
    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    // MARK: - Setup Methods
    private func setupObstaclePools() {
        // Initialize obstacle pools for object reuse
        for obstacleType in GameTypes.ObstacleType.allCases {
            obstaclePool[obstacleType] = []
            
            // Pre-create some obstacles
            for _ in 0..<5 {
                let obstacle = createObstacle(type: obstacleType)
                obstacle.isHidden = true
                obstaclePool[obstacleType]?.append(obstacle)
                addChild(obstacle)
            }
        }
        
        // Pre-create collectibles
        for _ in 0..<10 {
            let collectible = createCollectible()
            collectible.isHidden = true
            collectiblePool.append(collectible)
            addChild(collectible)
        }
        
        GameLogger.log("Obstacle pools created")
    }
    
    // MARK: - Obstacle Creation
    private func createObstacle(type: GameTypes.ObstacleType) -> SKNode {
        let container = SKNode()
        container.name = "obstacle_\(type.rawValue)"
        
        let sprite: SKSpriteNode
        let color = obstacleColors[type] ?? .red
        
        switch type {
        case .high:
            // High obstacle - requires jump
            sprite = SKSpriteNode(color: color, size: CGSize(width: 60, height: 80))
            sprite.position = CGPoint(x: 0, y: 40)
            
        case .low:
            // Low obstacle - requires crouch
            sprite = SKSpriteNode(color: color, size: CGSize(width: 80, height: 30))
            sprite.position = CGPoint(x: 0, y: 15)
            
        case .left:
            // Left obstacle - requires right step
            sprite = SKSpriteNode(color: color, size: CGSize(width: 40, height: 60))
            sprite.position = CGPoint(x: -20, y: 30)
            
        case .right:
            // Right obstacle - requires left step
            sprite = SKSpriteNode(color: color, size: CGSize(width: 40, height: 60))
            sprite.position = CGPoint(x: 20, y: 30)
            
        case .bonus:
            // Bonus collectible
            sprite = SKSpriteNode(color: color, size: CGSize(width: 30, height: 30))
            sprite.position = CGPoint(x: 0, y: 15)
            
            // Add glow effect for bonus items
            addGlowEffect(to: sprite)
        }
        
        container.addChild(sprite)
        
        // Setup physics
        setupObstaclePhysics(container, type: type)
        
        // Add visual effects
        addObstacleEffects(container, type: type)
        
        return container
    }
    
    private func createCollectible() -> SKNode {
        let collectible = SKNode()
        collectible.name = "collectible"
        
        // Create coin-like collectible
        let sprite = SKShapeNode(circleOfRadius: 15)
        sprite.fillColor = .yellow
        sprite.strokeColor = .orange
        sprite.lineWidth = 2
        collectible.addChild(sprite)
        
        // Add sparkle effect
        if let sparkleEffect = createSparkleEffect() {
            sparkleEffect.position = CGPoint(x: 0, y: 0)
            collectible.addChild(sparkleEffect)
        }
        
        // Setup physics
        let physicsBody = SKPhysicsBody(circleOfRadius: 15)
        physicsBody.categoryBitMask = PhysicsCategory.collectible
        physicsBody.contactTestBitMask = PhysicsCategory.player
        physicsBody.collisionBitMask = 0
        physicsBody.affectedByGravity = false
        physicsBody.isDynamic = false
        collectible.physicsBody = physicsBody
        
        // Add floating animation
        let floatUp = SKAction.moveBy(x: 0, y: 10, duration: 1.0)
        let floatDown = SKAction.moveBy(x: 0, y: -10, duration: 1.0)
        let float = SKAction.sequence([floatUp, floatDown])
        collectible.run(SKAction.repeatForever(float))
        
        return collectible
    }
    
    private func setupObstaclePhysics(_ obstacle: SKNode, type: GameTypes.ObstacleType) {
        guard let sprite = obstacle.children.first as? SKSpriteNode else { return }
        
        let physicsBody = SKPhysicsBody(rectangleOf: sprite.size)
        physicsBody.categoryBitMask = type == .bonus ? PhysicsCategory.collectible : PhysicsCategory.obstacle
        physicsBody.contactTestBitMask = PhysicsCategory.player
        physicsBody.collisionBitMask = 0
        physicsBody.affectedByGravity = false
        physicsBody.isDynamic = false
        
        obstacle.physicsBody = physicsBody
    }
    
    private func addObstacleEffects(_ obstacle: SKNode, type: GameTypes.ObstacleType) {
        // Add warning indicators for dangerous obstacles
        if type != .bonus {
            addWarningEffect(to: obstacle)
        }
        
        // Add type-specific effects
        switch type {
        case .high:
            addSpikesEffect(to: obstacle)
        case .low:
            addSawEffect(to: obstacle)
        case .left, .right:
            addBarrierEffect(to: obstacle)
        case .bonus:
            addBonusEffect(to: obstacle)
        }
    }
    
    // MARK: - Visual Effects
    private func addGlowEffect(to node: SKSpriteNode) {
        let glow = SKEffectNode()
        glow.shouldEnableEffects = true
        glow.filter = CIFilter(name: "CIGaussianBlur", parameters: ["inputRadius": 10])
        
        let glowSprite = SKSpriteNode(color: node.color, size: node.size)
        glow.addChild(glowSprite)
        
        node.addChild(glow)
        
        // Pulsing glow animation
        let pulseOut = SKAction.scale(to: 1.2, duration: 0.5)
        let pulseIn = SKAction.scale(to: 1.0, duration: 0.5)
        let pulse = SKAction.sequence([pulseOut, pulseIn])
        glow.run(SKAction.repeatForever(pulse))
    }
    
    private func createSparkleEffect() -> SKEmitterNode? {
        let sparkles = SKEmitterNode()
        
        sparkles.particleTexture = createSparkleTexture()
        sparkles.particleBirthRate = 20
        sparkles.particleLifetime = 1.0
        sparkles.particleLifetimeRange = 0.5
        sparkles.particleScale = 0.3
        sparkles.particleScaleRange = 0.2
        sparkles.particleAlpha = 0.8
        sparkles.particleAlphaRange = 0.4
        sparkles.particleSpeed = 30
        sparkles.particleSpeedRange = 20
        sparkles.emissionAngleRange = CGFloat.pi * 2
        sparkles.particleColor = .yellow
        
        return sparkles
    }
    
    private func createSparkleTexture() -> SKTexture {
        UIGraphicsBeginImageContext(CGSize(width: 8, height: 8))
        guard let context = UIGraphicsGetCurrentContext() else {
            return SKTexture()
        }
        
        context.setFillColor(UIColor.white.cgColor)
        context.fillEllipse(in: CGRect(x: 0, y: 0, width: 8, height: 8))
        
        let image = UIGraphicsGetImageFromCurrentImageContext()
        UIGraphicsEndImageContext()
        
        return SKTexture(image: image!)
    }
    
    private func addWarningEffect(to obstacle: SKNode) {
        let warning = SKShapeNode(rectOf: CGSize(width: 100, height: 10))
        warning.fillColor = .red
        warning.alpha = 0.7
        warning.position = CGPoint(x: 0, y: -50)
        obstacle.addChild(warning)
        
        // Blinking warning
        let blink = SKAction.sequence([
            SKAction.fadeOut(withDuration: 0.3),
            SKAction.fadeIn(withDuration: 0.3)
        ])
        warning.run(SKAction.repeatForever(blink))
    }
    
    private func addSpikesEffect(to obstacle: SKNode) {
        // Add spikes on top of high obstacles
        guard let sprite = obstacle.children.first as? SKSpriteNode else { return }
        
        let spikesTexture = createSpikesTexture(width: sprite.size.width)
        let spikes = SKSpriteNode(texture: spikesTexture)
        spikes.position = CGPoint(x: 0, y: sprite.size.height/2)
        obstacle.addChild(spikes)
    }
    
    private func addSawEffect(to obstacle: SKNode) {
        // Add rotating saw effect for low obstacles
        let saw = SKShapeNode(circleOfRadius: 20)
        saw.fillColor = .gray
        saw.strokeColor = .black
        saw.lineWidth = 2
        
        // Add saw teeth
        for i in 0..<8 {
            let angle = CGFloat(i) * CGFloat.pi / 4
            let tooth = SKShapeNode(rectOf: CGSize(width: 4, height: 15))
            tooth.fillColor = .darkGray
            tooth.position = CGPoint(
                x: cos(angle) * 18,
                y: sin(angle) * 18
            )
            tooth.zRotation = angle + CGFloat.pi/2
            saw.addChild(tooth)
        }
        
        saw.position = CGPoint(x: 0, y: 15)
        obstacle.addChild(saw)
        
        // Rotating animation
        let rotate = SKAction.rotate(byAngle: CGFloat.pi * 2, duration: 1.0)
        saw.run(SKAction.repeatForever(rotate))
    }
    
    private func addBarrierEffect(to obstacle: SKNode) {
        // Add barrier stripes
        guard let sprite = obstacle.children.first as? SKSpriteNode else { return }
        
        for i in 0..<3 {
            let stripe = SKSpriteNode(color: .white, size: CGSize(width: sprite.size.width, height: 5))
            stripe.position = CGPoint(x: 0, y: CGFloat(i * 15) - sprite.size.height/2 + 10)
            stripe.alpha = 0.8
            obstacle.addChild(stripe)
        }
    }
    
    private func addBonusEffect(to obstacle: SKNode) {
        // Add rotating and scaling animation for bonus items
        let rotate = SKAction.rotate(byAngle: CGFloat.pi * 2, duration: 2.0)
        let scale = SKAction.sequence([
            SKAction.scale(to: 1.2, duration: 0.5),
            SKAction.scale(to: 1.0, duration: 0.5)
        ])
        
        obstacle.run(SKAction.repeatForever(rotate))
        obstacle.run(SKAction.repeatForever(scale))
    }
    
    private func createSpikesTexture(width: CGFloat) -> SKTexture {
        let height: CGFloat = 20
        
        UIGraphicsBeginImageContext(CGSize(width: width, height: height))
        guard let context = UIGraphicsGetCurrentContext() else {
            return SKTexture()
        }
        
        context.setFillColor(UIColor.darkGray.cgColor)
        
        let spikeCount = Int(width / 10)
        for i in 0..<spikeCount {
            let x = CGFloat(i) * 10
            let path = CGMutablePath()
            path.move(to: CGPoint(x: x, y: 0))
            path.addLine(to: CGPoint(x: x + 5, y: height))
            path.addLine(to: CGPoint(x: x + 10, y: 0))
            path.closeSubpath()
            
            context.addPath(path)
            context.fillPath()
        }
        
        let image = UIGraphicsGetImageFromCurrentImageContext()
        UIGraphicsEndImageContext()
        
        return SKTexture(image: image!)
    }
    
    // MARK: - Obstacle Management
    public func startGenerating() {
        isGenerating = true
        lastObstacleTime = CACurrentMediaTime()
        
        GameLogger.log("Obstacle generation started")
    }
    
    public func stopGeneration() {
        isGenerating = false
        
        // Remove all active obstacles
        for obstacle in activeObstacles {
            returnObstacleToPool(obstacle)
        }
        activeObstacles.removeAll()
        
        GameLogger.log("Obstacle generation stopped")
    }
    
    public func pauseGeneration() {
        isGenerating = false
        GameLogger.log("Obstacle generation paused")
    }
    
    public func resumeGeneration() {
        isGenerating = true
        lastObstacleTime = CACurrentMediaTime()
        GameLogger.log("Obstacle generation resumed")
    }
    
    public func update(_ currentTime: TimeInterval, speed: CGFloat) {
        updateDifficulty(currentTime)
        
        if isGenerating {
            generateObstaclesIfNeeded(currentTime)
        }
        
        updateObstaclePositions(speed)
        cleanupOffscreenObstacles()
    }
    
    private func updateDifficulty(_ currentTime: TimeInterval) {
        let newDifficulty = Int(currentTime / difficultyIncreaseRate) + 1
        if newDifficulty != currentDifficulty {
            currentDifficulty = newDifficulty
            GameLogger.log("Difficulty increased to level \(currentDifficulty)")
        }
    }
    
    private func generateObstaclesIfNeeded(_ currentTime: TimeInterval) {
        let interval = max(minObstacleInterval, baseObstacleInterval - TimeInterval(currentDifficulty) * 0.1)
        
        if currentTime - lastObstacleTime >= interval {
            generateObstacle()
            lastObstacleTime = currentTime
        }
    }
    
    private func generateObstacle() {
        // Determine what to generate (obstacle or collectible)
        let shouldGenerateCollectible = Int.random(in: 1...5) == 1 // 20% chance
        
        if shouldGenerateCollectible {
            generateCollectible()
        } else {
            generateRandomObstacle()
        }
    }
    
    private func generateRandomObstacle() {
        // Choose obstacle type based on difficulty
        let availableTypes = getAvailableObstacleTypes()
        guard let obstacleType = availableTypes.randomElement() else { return }
        
        // Choose random lane
        let laneIndex = Int.random(in: 0..<lanePositions.count)
        let xPosition = lanePositions[laneIndex]
        
        spawnObstacle(type: obstacleType, at: CGPoint(x: xPosition, y: sceneSize.height + 50))
    }
    
    private func generateCollectible() {
        // Choose random lane
        let laneIndex = Int.random(in: 0..<lanePositions.count)
        let xPosition = lanePositions[laneIndex]
        
        spawnCollectible(at: CGPoint(x: xPosition, y: sceneSize.height + 50))
    }
    
    private func getAvailableObstacleTypes() -> [GameTypes.ObstacleType] {
        var types: [GameTypes.ObstacleType] = [.high, .low]
        
        // Add side obstacles at higher difficulty
        if currentDifficulty >= 2 {
            types.append(contentsOf: [.left, .right])
        }
        
        // Add bonus items at higher difficulty
        if currentDifficulty >= 3 {
            types.append(.bonus)
        }
        
        return types
    }
    
    private func spawnObstacle(type: GameTypes.ObstacleType, at position: CGPoint) {
        guard let obstacle = getObstacleFromPool(type: type) else { return }
        
        obstacle.position = position
        obstacle.isHidden = false
        activeObstacles.append(obstacle)
        
        // Add spawn effect
        addSpawnEffect(at: position)
        
        delegate?.obstacleManagerDidCreateObstacle()
        
        GameLogger.log("Spawned \(type.rawValue) obstacle at \(position)", level: .debug)
    }
    
    private func spawnCollectible(at position: CGPoint) {
        guard let collectible = getCollectibleFromPool() else { return }
        
        collectible.position = position
        collectible.isHidden = false
        activeObstacles.append(collectible)
        
        // Add spawn effect
        addSpawnEffect(at: position)
        
        GameLogger.log("Spawned collectible at \(position)", level: .debug)
    }
    
    private func addSpawnEffect(at position: CGPoint) {
        let effect = SKEmitterNode()
        effect.particleTexture = createSparkleTexture()
        effect.particleBirthRate = 50
        effect.particleLifetime = 0.5
        effect.particleScale = 0.2
        effect.particleSpeed = 100
        effect.emissionAngleRange = CGFloat.pi * 2
        effect.position = position
        
        addChild(effect)
        
        // Remove after effect using SKAction instead of DispatchQueue
        let removeAction = SKAction.sequence([
            SKAction.wait(forDuration: 1.0),
            SKAction.removeFromParent()
        ])
        effect.run(removeAction)
    }
    
    // MARK: - Object Pooling
    private func getObstacleFromPool(type: GameTypes.ObstacleType) -> SKNode? {
        guard var pool = obstaclePool[type], !pool.isEmpty else {
            // Create new obstacle if pool is empty
            let newObstacle = createObstacle(type: type)
            addChild(newObstacle)
            return newObstacle
        }
        
        let obstacle = pool.removeFirst()
        obstaclePool[type] = pool
        return obstacle
    }
    
    private func getCollectibleFromPool() -> SKNode? {
        guard !collectiblePool.isEmpty else {
            // Create new collectible if pool is empty
            let newCollectible = createCollectible()
            addChild(newCollectible)
            return newCollectible
        }
        
        return collectiblePool.removeFirst()
    }
    
    private func returnObstacleToPool(_ obstacle: SKNode) {
        obstacle.isHidden = true
        obstacle.removeAllActions()
        
        // Determine type and return to appropriate pool
        if obstacle.name?.contains("collectible") == true {
            collectiblePool.append(obstacle)
        } else if let name = obstacle.name,
                  name.hasPrefix("obstacle_"),
                  let typeString = name.split(separator: "_").last,
                  let type = GameTypes.ObstacleType(rawValue: String(typeString)) {
            obstaclePool[type]?.append(obstacle)
        }
    }
    
    // MARK: - Update Methods
    private func updateObstaclePositions(_ speed: CGFloat) {
        let deltaTime: CGFloat = 1.0 / 60.0 // Assuming 60 FPS
        let moveDistance = speed * deltaTime
        
        for obstacle in activeObstacles {
            obstacle.position.y -= moveDistance
        }
    }
    
    private func cleanupOffscreenObstacles() {
        var indicesToRemove: [Int] = []
        
        for (index, obstacle) in activeObstacles.enumerated() {
            if obstacle.position.y < -100 {
                indicesToRemove.append(index)
            }
        }
        
        // Remove from back to front to maintain indices
        for index in indicesToRemove.reversed() {
            let obstacle = activeObstacles.remove(at: index)
            returnObstacleToPool(obstacle)
        }
    }
}

// MARK: - ObstacleManagerDelegate Protocol
public protocol ObstacleManagerDelegate: AnyObject {
    func obstacleManagerDidCreateObstacle()
    func obstacleManagerDidCreateCollectible()
}
