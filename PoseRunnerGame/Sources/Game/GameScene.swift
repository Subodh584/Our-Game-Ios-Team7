import SpriteKit
import UIKit

/// Main game scene for the 3-lane endless runner with pose controls
public class GameScene: SKScene {
    
    // MARK: - Scene Nodes
    private var player: Player!
    private var obstacleManager: ObstacleManager!
    private var backgroundNode: SKNode!
    private var hudNode: SKNode!
    
    // MARK: - Game State
    private var gameState: GameTypes.GameState = .waitingToStart
    private var currentLane: GameTypes.Lane = .center
    private var score: Int = 0
    private var gameSpeed: CGFloat = 300 // Initial speed
    private var distanceTraveled: CGFloat = 0
    
    // MARK: - Pose Integration
    public var currentPose: GameTypes.GamePose = .idle {
        didSet {
            handlePoseChange(from: oldValue, to: currentPose)
        }
    }
    
    public var isPlayerInFrame = true {
        didSet {
            handlePlayerFrameChange()
        }
    }
    
    // MARK: - Game Configuration
    private let laneWidth: CGFloat = 120
    private var lanePositions: [CGFloat] = []
    private let baseSpeed: CGFloat = 300
    private let speedIncrement: CGFloat = 20
    private let maxSpeed: CGFloat = 600
    
    // MARK: - Visual Effects
    private var particleEffects: [String: SKEmitterNode] = [:]
    private var cameraNode: SKCameraNode!
    
    // MARK: - Audio
    private var audioNodes: [String: SKAudioNode] = [:]
    
    // MARK: - Power-ups
    private var activePowerUps: [GameTypes.PowerUpType: TimeInterval] = [:]
    
    // MARK: - Initialization
    public override func didMove(to view: SKView) {
        super.didMove(to: view)
        setupScene()
        setupNodes()
        setupPhysics()
        setupAudio()
        setupParticleEffects()
        
        GameLogger.log("GameScene initialized")
    }
    
    // MARK: - Scene Setup
    private func setupScene() {
        backgroundColor = SKColor(red: 0.2, green: 0.7, blue: 1.0, alpha: 1.0)
        physicsWorld.gravity = CGVector(dx: 0, dy: -500)
        physicsWorld.contactDelegate = self
        
        cameraNode = SKCameraNode()
        addChild(cameraNode)
        camera = cameraNode
        
        let screenWidth = size.width
        let leftLane = screenWidth * 0.25
        let centerLane = screenWidth * 0.5
        let rightLane = screenWidth * 0.75
        
        lanePositions = [leftLane, centerLane, rightLane]
    }
    
    private func setupNodes() {
        backgroundNode = createBackground()
        addChild(backgroundNode)
        
        player = Player(lane: currentLane)
        player.position = CGPoint(x: lanePositions[currentLane.rawValue], y: size.height * 0.3)
        addChild(player)
        
        obstacleManager = ObstacleManager(sceneSize: size, lanePositions: lanePositions)
        obstacleManager.delegate = self
        addChild(obstacleManager)
        
        hudNode = createHUD()
        addChild(hudNode)
    }
    
    private func setupPhysics() {
        // Physics is already configured through the PhysicsCategory struct
        physicsWorld.gravity = CGVector(dx: 0, dy: -9.8)
        physicsWorld.contactDelegate = self
    }
    
    private func setupAudio() {
        // Audio setup code here
    }
    
    private func setupParticleEffects() {
        // Particle effects setup here
    }
    
    private func createBackground() -> SKNode {
        let background = SKNode()
        
        let skySprite = SKSpriteNode(color: SKColor(red: 0.5, green: 0.8, blue: 1.0, alpha: 1.0), size: size)
        skySprite.position = CGPoint(x: size.width/2, y: size.height/2)
        background.addChild(skySprite)
        
        let groundHeight: CGFloat = 100
        let groundSprite = SKSpriteNode(color: SKColor(red: 0.2, green: 0.6, blue: 0.2, alpha: 1.0), size: CGSize(width: size.width, height: groundHeight))
        groundSprite.position = CGPoint(x: size.width/2, y: groundHeight/2)
        background.addChild(groundSprite)
        
        return background
    }
    
    private func createHUD() -> SKNode {
        let hud = SKNode()
        
        let scoreLabel = SKLabelNode(text: "Score: 0")
        scoreLabel.fontName = "Arial-Bold"
        scoreLabel.fontSize = 24
        scoreLabel.fontColor = .white
        scoreLabel.position = CGPoint(x: 100, y: size.height - 50)
        scoreLabel.name = "scoreLabel"
        hud.addChild(scoreLabel)
        
        let poseLabel = SKLabelNode(text: "Pose: Idle")
        poseLabel.fontName = "Arial"
        poseLabel.fontSize = 18
        poseLabel.fontColor = .yellow
        poseLabel.position = CGPoint(x: size.width - 150, y: size.height - 50)
        poseLabel.name = "poseLabel"
        hud.addChild(poseLabel)
        
        return hud
    }
    
    // MARK: - Game Loop
    public override func update(_ currentTime: TimeInterval) {
        super.update(currentTime)
        
        guard gameState == .playing else { return }
        
        updateGameSpeed()
        updateHUD()
        updatePowerUps(currentTime)
        
        let deltaTime = 1.0 / 60.0
        distanceTraveled += gameSpeed * CGFloat(deltaTime)
        
        obstacleManager.update(currentTime, speed: gameSpeed)
    }
    
    private func updateGameSpeed() {
        let speedIncrease = min(distanceTraveled / 1000 * speedIncrement, maxSpeed - baseSpeed)
        gameSpeed = baseSpeed + speedIncrease
    }
    
    private func updateHUD() {
        if let scoreLabel = hudNode.childNode(withName: "scoreLabel") as? SKLabelNode {
            scoreLabel.text = "Score: \(score)"
        }
        
        if let poseLabel = hudNode.childNode(withName: "poseLabel") as? SKLabelNode {
            poseLabel.text = "Pose: \(currentPose.displayName)"
        }
    }
    
    private func updatePowerUps(_ currentTime: TimeInterval) {
        var expiredPowerUps: [GameTypes.PowerUpType] = []
        
        for (powerUp, startTime) in activePowerUps {
            if currentTime - startTime > 10.0 {
                expiredPowerUps.append(powerUp)
            }
        }
        
        for powerUp in expiredPowerUps {
            deactivatePowerUp(powerUp)
        }
    }
    
    // MARK: - Pose Handling
    private func handlePoseChange(from oldPose: GameTypes.GamePose, to newPose: GameTypes.GamePose) {
        guard gameState == .playing else { return }
        
        switch newPose {
        case .jump:
            player.jump()
            
        case .crouch:
            player.crouch()
            
        case .leftSideStep:
            if currentLane != .left {
                moveToLane(currentLane.moved(direction: .left) ?? currentLane)
            }
            
        case .rightSideStep:
            if currentLane != .right {
                moveToLane(currentLane.moved(direction: .right) ?? currentLane)
            }
            
        case .idle, .runInPlace:
            player.returnToIdle()
            
        default:
            break
        }
    }
    
    private func handlePlayerFrameChange() {
        if !isPlayerInFrame && gameState == .playing {
            showFrameWarning()
        }
    }
    
    private func moveToLane(_ newLane: GameTypes.Lane) {
        currentLane = newLane
        let targetX = lanePositions[newLane.rawValue]
        
        let moveAction = SKAction.moveTo(x: targetX, duration: 0.2)
        moveAction.timingMode = .easeOut
        
        player.run(moveAction)
    }
    
    private func showFrameWarning() {
        let warning = SKLabelNode(text: "Stay in frame!")
        warning.fontName = "Arial-Bold"
        warning.fontSize = 24
        warning.fontColor = .red
        warning.position = CGPoint(x: size.width/2, y: size.height/2)
        addChild(warning)
        
        let fadeOut = SKAction.fadeOut(withDuration: 1.0)
        let remove = SKAction.removeFromParent()
        warning.run(SKAction.sequence([fadeOut, remove]))
    }
    
    private func activatePowerUp(_ powerUp: GameTypes.PowerUpType) {
        activePowerUps[powerUp] = CACurrentMediaTime()
        
        switch powerUp {
        case .slowMotion:
            physicsWorld.speed = 0.5
            
        case .shield:
            player.activateShield()
            
        case .doubleScore:
            score *= 2
            
        case .magneticCoins:
            break
        }
        
        showPowerUpEffect(powerUp.displayName, color: .green)
    }
    
    private func deactivatePowerUp(_ powerUp: GameTypes.PowerUpType) {
        activePowerUps.removeValue(forKey: powerUp)
        
        switch powerUp {
        case .slowMotion:
            physicsWorld.speed = 1.0
            
        case .shield:
            player.deactivateShield()
            
        case .doubleScore, .magneticCoins:
            break
        }
    }
    
    private func showPowerUpEffect(_ text: String, color: UIColor) {
        let label = SKLabelNode(text: text)
        label.fontName = "Arial-Bold"
        label.fontSize = 20
        label.fontColor = color
        label.position = CGPoint(x: size.width/2, y: size.height/2)
        addChild(label)
        
        let fadeOut = SKAction.fadeOut(withDuration: 1.0)
        let remove = SKAction.removeFromParent()
        label.run(SKAction.sequence([fadeOut, remove]))
    }
    
    // MARK: - Game State Management
    public func startGame() {
        gameState = .playing
        score = 0
        distanceTraveled = 0
        gameSpeed = baseSpeed
        
        obstacleManager.startGenerating()
        player.startRunning()
        
        GameLogger.log("Game started")
    }
    
    public func pauseGame() {
        guard gameState == .playing else { return }
        
        gameState = .paused
        isPaused = true
        obstacleManager.pauseGeneration()
    }
    
    public func resumeGame() {
        guard gameState == .paused else { return }
        
        gameState = .playing
        isPaused = false
        obstacleManager.resumeGeneration()
    }
    
    public func gameOver() {
        gameState = .gameOver
        player.stopAllActions()
        obstacleManager.stopGeneration()
        
        let gameOverLabel = SKLabelNode(text: "Game Over!")
        gameOverLabel.fontName = "Arial-Bold"
        gameOverLabel.fontSize = 36
        gameOverLabel.fontColor = .red
        gameOverLabel.position = CGPoint(x: size.width/2, y: size.height/2)
        addChild(gameOverLabel)
        
        GameLogger.log("Game over - Score: \(score)")
    }
}

// MARK: - SKPhysicsContactDelegate
extension GameScene: SKPhysicsContactDelegate {
    public func didBegin(_ contact: SKPhysicsContact) {
        let bodyA = contact.bodyA
        let bodyB = contact.bodyB
        
        if (bodyA.categoryBitMask == PhysicsCategory.player && bodyB.categoryBitMask == PhysicsCategory.obstacle) ||
           (bodyA.categoryBitMask == PhysicsCategory.obstacle && bodyB.categoryBitMask == PhysicsCategory.player) {
            
            if !player.hasShield {
                gameOver()
            } else {
                player.deactivateShield()
                score += 100 // Bonus for shield save
            }
        }
        
        if (bodyA.categoryBitMask == PhysicsCategory.player && bodyB.categoryBitMask == PhysicsCategory.collectible) ||
           (bodyA.categoryBitMask == PhysicsCategory.collectible && bodyB.categoryBitMask == PhysicsCategory.player) {
            
            let collectible = bodyA.categoryBitMask == PhysicsCategory.collectible ? bodyA.node : bodyB.node
            collectible?.removeFromParent()
            
            score += 10
            if activePowerUps[.doubleScore] != nil {
                score += 10 // Double score bonus
            }
        }
    }
}

// MARK: - ObstacleManagerDelegate
extension GameScene: ObstacleManagerDelegate {
    public func obstacleManagerDidCreateObstacle() {
        // Obstacle created
    }
    
    public func obstacleManagerDidCreateCollectible() {
        // Collectible created
    }
}

// MARK: - Game Control Methods
extension GameScene {
    public func endGame() {
        gameState = .gameOver
        player.stopAllActions()
        obstacleManager.stopGeneration()
        // Additional game end logic here
    }
}
