import Foundation
import Vision
import UIKit

/// Comprehensive game types and enumerations for the Pose Runner Game
public struct GameTypes {
    
    /// Available game poses that can be detected
    public enum GamePose: String, CaseIterable {
        case idle = "idle"
        case jump = "jump"
        case leftSideStep = "leftSideStep"
        case rightSideStep = "rightSideStep"
        case crouch = "crouch"
        case runInPlace = "runInPlace"
        case clap = "clap"
        case leftLean = "leftLean"
        case rightLean = "rightLean"
        case leftHandUp = "leftHandUp"
        case rightHandUp = "rightHandUp"
        
        /// User-friendly display name
        public var displayName: String {
            switch self {
            case .idle: return "Idle"
            case .jump: return "Jump"
            case .leftSideStep: return "Step Left"
            case .rightSideStep: return "Step Right"
            case .crouch: return "Crouch"
            case .runInPlace: return "Run in Place"
            case .clap: return "Clap"
            case .leftLean: return "Lean Left"
            case .rightLean: return "Lean Right"
            case .leftHandUp: return "Left Hand Up"
            case .rightHandUp: return "Right Hand Up"
            }
        }
        
        /// Indicates if this pose should trigger an immediate game action
        public var isActionPose: Bool {
            switch self {
            case .idle, .runInPlace:
                return false
            default:
                return true
            }
        }
    }
    
    /// Current state of the game
    public enum GameState: String {
        case playing = "playing"
        case paused = "paused"
        case gameOver = "gameOver"
        case calibrating = "calibrating"
        case waitingToStart = "waitingToStart"
    }
    
    /// Available lanes in the game
    public enum Lane: Int, CaseIterable {
        case left = 0
        case center = 1
        case right = 2
        
        /// X position for the lane in normalized coordinates
        public var position: CGFloat {
            switch self {
            case .left: return 0.25
            case .center: return 0.5
            case .right: return 0.75
            }
        }
        
        /// Move to adjacent lane
        public func moved(direction: LaneDirection) -> Lane? {
            switch direction {
            case .left:
                return Lane(rawValue: self.rawValue - 1)
            case .right:
                return Lane(rawValue: self.rawValue + 1)
            }
        }
    }
    
    /// Direction for lane movement
    public enum LaneDirection {
        case left, right
    }
    
    /// Types of obstacles in the game
    public enum ObstacleType: String, CaseIterable {
        case high = "high"        // Requires jump
        case low = "low"          // Requires crouch
        case left = "left"        // Requires right step
        case right = "right"      // Requires left step
        case bonus = "bonus"      // Collectible item
        
        /// Required pose to overcome this obstacle
        public var requiredPose: GamePose? {
            switch self {
            case .high: return .jump
            case .low: return .crouch
            case .left: return .rightSideStep
            case .right: return .leftSideStep
            case .bonus: return nil
            }
        }
    }
    
    /// Power-up types
    public enum PowerUpType: String, CaseIterable {
        case slowMotion = "slowMotion"
        case shield = "shield"
        case doubleScore = "doubleScore"
        case magneticCoins = "magneticCoins"
        
        /// User-friendly display name
        public var displayName: String {
            switch self {
            case .slowMotion: return "Slow Motion"
            case .shield: return "Shield"
            case .doubleScore: return "Double Score"
            case .magneticCoins: return "Magnetic Coins"
            }
        }
        
        /// Gesture required to activate power-up
        public var activationPose: GamePose {
            switch self {
            case .slowMotion: return .clap
            case .shield: return .leftHandUp
            case .doubleScore: return .rightHandUp
            case .magneticCoins: return .leftLean
            }
        }
    }
}

/// Body joint positions detected by Vision Framework
public struct BodyJoints {
    public let nose: CGPoint?
    public let leftEye: CGPoint?
    public let rightEye: CGPoint?
    public let leftEar: CGPoint?
    public let rightEar: CGPoint?
    public let leftShoulder: CGPoint?
    public let rightShoulder: CGPoint?
    public let leftElbow: CGPoint?
    public let rightElbow: CGPoint?
    public let leftWrist: CGPoint?
    public let rightWrist: CGPoint?
    public let leftHip: CGPoint?
    public let rightHip: CGPoint?
    public let leftKnee: CGPoint?
    public let rightKnee: CGPoint?
    public let leftAnkle: CGPoint?
    public let rightAnkle: CGPoint?
    
    public init() {
        self.nose = nil
        self.leftEye = nil
        self.rightEye = nil
        self.leftEar = nil
        self.rightEar = nil
        self.leftShoulder = nil
        self.rightShoulder = nil
        self.leftElbow = nil
        self.rightElbow = nil
        self.leftWrist = nil
        self.rightWrist = nil
        self.leftHip = nil
        self.rightHip = nil
        self.leftKnee = nil
        self.rightKnee = nil
        self.leftAnkle = nil
        self.rightAnkle = nil
    }
    
    public init(from observation: VNHumanBodyPoseObservation) {
        func point(for jointName: VNHumanBodyPoseObservation.JointName) -> CGPoint? {
            guard let point = try? observation.recognizedPoint(jointName),
                  point.confidence > 0.5 else { return nil }
            return CGPoint(x: point.location.x, y: 1.0 - point.location.y)
        }
        
        self.nose = point(for: .nose)
        self.leftEye = point(for: .leftEye)
        self.rightEye = point(for: .rightEye)
        self.leftEar = point(for: .leftEar)
        self.rightEar = point(for: .rightEar)
        self.leftShoulder = point(for: .leftShoulder)
        self.rightShoulder = point(for: .rightShoulder)
        self.leftElbow = point(for: .leftElbow)
        self.rightElbow = point(for: .rightElbow)
        self.leftWrist = point(for: .leftWrist)
        self.rightWrist = point(for: .rightWrist)
        self.leftHip = point(for: .leftHip)
        self.rightHip = point(for: .rightHip)
        self.leftKnee = point(for: .leftKnee)
        self.rightKnee = point(for: .rightKnee)
        self.leftAnkle = point(for: .leftAnkle)
        self.rightAnkle = point(for: .rightAnkle)
    }
    
    /// Check if the pose has sufficient joint data for reliable detection
    public var isValid: Bool {
        return leftShoulder != nil && rightShoulder != nil &&
               leftHip != nil && rightHip != nil &&
               leftKnee != nil && rightKnee != nil
    }
    
    /// Center point of the hip area
    public var hipCenter: CGPoint? {
        guard let leftHip = leftHip, let rightHip = rightHip else { return nil }
        return CGPoint(x: (leftHip.x + rightHip.x) / 2, y: (leftHip.y + rightHip.y) / 2)
    }
    
    /// Center point of the shoulder area
    public var shoulderCenter: CGPoint? {
        guard let leftShoulder = leftShoulder, let rightShoulder = rightShoulder else { return nil }
        return CGPoint(x: (leftShoulder.x + rightShoulder.x) / 2, y: (leftShoulder.y + rightShoulder.y) / 2)
    }
}

/// Calibration data for personalized pose detection
public struct CalibrationData {
    public let baselineHipHeight: CGFloat
    public let shoulderWidth: CGFloat
    public let armLength: CGFloat
    public let legLength: CGFloat
    public let torsoLength: CGFloat
    
    public init(hipHeight: CGFloat, shoulderWidth: CGFloat, armLength: CGFloat, legLength: CGFloat, torsoLength: CGFloat) {
        self.baselineHipHeight = hipHeight
        self.shoulderWidth = shoulderWidth
        self.armLength = armLength
        self.legLength = legLength
        self.torsoLength = torsoLength
    }
    
    /// Create default calibration data
    public static var `default`: CalibrationData {
        return CalibrationData(
            hipHeight: 0.45,
            shoulderWidth: 0.15,
            armLength: 0.25,
            legLength: 0.4,
            torsoLength: 0.3
        )
    }
}

/// Game configuration settings
public struct GameConfig {
    public static let poseDetectionFPS: Double = 30
    public static let gameRenderingFPS: Double = 60
    public static let confidenceThreshold: Float = 0.75
    public static let calibrationDuration: TimeInterval = 3.0
    public static let poseSmoothingFrames: Int = 3
    public static let maxPoseHoldTime: TimeInterval = 2.0
}

/// Performance metrics for monitoring
public struct PerformanceMetrics {
    public var poseDetectionFPS: Double = 0
    public var gameRenderingFPS: Double = 0
    public var memoryUsage: Int = 0
    public var droppedFrames: Int = 0
    
    public mutating func reset() {
        poseDetectionFPS = 0
        gameRenderingFPS = 0
        memoryUsage = 0
        droppedFrames = 0
    }
}

/// Physics categories for collision detection
public struct PhysicsCategory {
    public static let player: UInt32 = 1 << 0
    public static let obstacle: UInt32 = 1 << 1
    public static let collectible: UInt32 = 1 << 2
    public static let ground: UInt32 = 1 << 3
    public static let powerUp: UInt32 = 1 << 4
    public static let wall: UInt32 = 1 << 5
}
