import Foundation
import UIKit

/// Maps Vision Framework poses to game actions with instant trigger system
public class GamePoseMapper: ObservableObject {
    
    // MARK: - Published Properties
    @Published public private(set) var detectedPose: GameTypes.GamePose = .idle
    @Published public private(set) var poseConfidence: Float = 0.0
    @Published public private(set) var comboMoves: [GameTypes.GamePose] = []
    
    // MARK: - Private Properties
    private var calibrationData: CalibrationData = .default
    private var isCalibrated = false
    
    // Hair-trigger sensitivity settings
    private let jumpThreshold: CGFloat = 0.08        // Very sensitive jump detection
    private let crouchThreshold: CGFloat = 0.06      // Sensitive crouch detection
    private let sideStepThreshold: CGFloat = 0.05    // Sensitive side step detection
    private let leanThreshold: CGFloat = 0.03        // Sensitive lean detection
    private let handUpThreshold: CGFloat = 0.04      // Sensitive hand raise detection
    private let clapThreshold: CGFloat = 0.08        // Clap detection distance
    
    // Pose stability and filtering
    private let poseFilter = MovingAverageFilter<CGFloat>(windowSize: GameConfig.poseSmoothingFrames)
    private var lastPoseTime: TimeInterval = 0
    private let minPoseHoldTime: TimeInterval = 0.1  // Minimum time to hold pose
    private let maxPoseHoldTime: TimeInterval = GameConfig.maxPoseHoldTime
    
    // Combo detection
    private var comboBuffer: [GameTypes.GamePose] = []
    private let maxComboSize = 4
    private let comboTimeWindow: TimeInterval = 2.0
    private var comboStartTime: TimeInterval = 0
    
    // Priority system for overlapping poses
    private let posePriority: [GameTypes.GamePose: Int] = [
        .jump: 10,
        .crouch: 9,
        .leftSideStep: 8,
        .rightSideStep: 8,
        .clap: 7,
        .leftHandUp: 6,
        .rightHandUp: 6,
        .leftLean: 5,
        .rightLean: 5,
        .runInPlace: 2,
        .idle: 1
    ]
    
    // MARK: - Initialization
    public init() {
        GameLogger.log("GamePoseMapper initialized with hair-trigger sensitivity")
    }
    
    // MARK: - Public Methods
    
    /// Set calibration data for personalized pose detection
    public func setCalibration(_ calibration: CalibrationData) {
        self.calibrationData = calibration
        self.isCalibrated = true
        GameLogger.log("Pose mapper calibrated for user")
    }
    
    /// Map body joints to game pose with instant trigger system
    public func mapPose(from joints: BodyJoints, confidence: Float) -> GameTypes.GamePose {
        guard joints.isValid && confidence > GameConfig.confidenceThreshold else {
            updatePose(.idle, confidence: 0.0)
            return .idle
        }
        
        let currentTime = CACurrentMediaTime()
        
        // Detect all possible poses simultaneously
        let detectedPoses = detectAllPoses(from: joints)
        
        // Apply priority system to select the most important pose
        let prioritizedPose = selectHighestPriorityPose(from: detectedPoses)
        
        // Apply temporal filtering for stability
        let filteredPose = applyTemporalFiltering(pose: prioritizedPose, time: currentTime)
        
        // Update combo detection
        updateComboDetection(pose: filteredPose, time: currentTime)
        
        // Update the current pose
        updatePose(filteredPose, confidence: confidence)
        
        return filteredPose
    }
    
    /// Reset pose detection state
    public func reset() {
        detectedPose = .idle
        poseConfidence = 0.0
        comboMoves.removeAll()
        comboBuffer.removeAll()
        lastPoseTime = 0
        comboStartTime = 0
        poseFilter.reset()
        
        GameLogger.log("GamePoseMapper reset")
    }
    
    // MARK: - Private Pose Detection Methods
    
    private func detectAllPoses(from joints: BodyJoints) -> [GameTypes.GamePose] {
        var poses: [GameTypes.GamePose] = []
        
        // Jump detection - Both knees above hip level
        if isJumping(joints: joints) {
            poses.append(.jump)
        }
        
        // Crouch detection - Hip below knee level
        if isCrouching(joints: joints) {
            poses.append(.crouch)
        }
        
        // Side step detection - Lateral hip movement
        if let sideStep = detectSideStep(joints: joints) {
            poses.append(sideStep)
        }
        
        // Hand up detection
        if let handUp = detectHandUp(joints: joints) {
            poses.append(handUp)
        }
        
        // Clap detection
        if isClapping(joints: joints) {
            poses.append(.clap)
        }
        
        // Lean detection
        if let lean = detectLean(joints: joints) {
            poses.append(lean)
        }
        
        // Run in place detection
        if isRunningInPlace(joints: joints) {
            poses.append(.runInPlace)
        }
        
        // Default to idle if no specific pose detected
        if poses.isEmpty {
            poses.append(.idle)
        }
        
        return poses
    }
    
    private func isJumping(joints: BodyJoints) -> Bool {
        guard let leftKnee = joints.leftKnee,
              let rightKnee = joints.rightKnee,
              let hipCenter = joints.hipCenter else { return false }
        
        let baselineHip = isCalibrated ? calibrationData.baselineHipHeight : 0.45
        let threshold = baselineHip + jumpThreshold
        
        // Both knees must be above hip level with hair-trigger sensitivity
        let leftKneeAboveHip = leftKnee.y < threshold
        let rightKneeAboveHip = rightKnee.y < threshold
        
        return leftKneeAboveHip && rightKneeAboveHip
    }
    
    private func isCrouching(joints: BodyJoints) -> Bool {
        guard let leftKnee = joints.leftKnee,
              let rightKnee = joints.rightKnee,
              let hipCenter = joints.hipCenter else { return false }
        
        let baselineHip = isCalibrated ? calibrationData.baselineHipHeight : 0.45
        let threshold = baselineHip - crouchThreshold
        
        // Hip below knee level indicates crouching
        let avgKneeHeight = (leftKnee.y + rightKnee.y) / 2
        return hipCenter.y > avgKneeHeight + crouchThreshold
    }
    
    private func detectSideStep(joints: BodyJoints) -> GameTypes.GamePose? {
        guard let hipCenter = joints.hipCenter else { return nil }
        
        let baselineCenter: CGFloat = 0.5 // Center of frame
        let threshold = sideStepThreshold
        
        if hipCenter.x < baselineCenter - threshold {
            return .leftSideStep
        } else if hipCenter.x > baselineCenter + threshold {
            return .rightSideStep
        }
        
        return nil
    }
    
    private func detectHandUp(joints: BodyJoints) -> GameTypes.GamePose? {
        guard let leftWrist = joints.leftWrist,
              let rightWrist = joints.rightWrist,
              let leftShoulder = joints.leftShoulder,
              let rightShoulder = joints.rightShoulder else { return nil }
        
        let threshold = handUpThreshold
        
        let leftHandUp = leftWrist.y < leftShoulder.y - threshold
        let rightHandUp = rightWrist.y < rightShoulder.y - threshold
        
        // Prioritize single hand up over both hands up
        if leftHandUp && !rightHandUp {
            return .leftHandUp
        } else if rightHandUp && !leftHandUp {
            return .rightHandUp
        }
        
        return nil
    }
    
    private func isClapping(joints: BodyJoints) -> Bool {
        guard let leftWrist = joints.leftWrist,
              let rightWrist = joints.rightWrist else { return false }
        
        let distance = leftWrist.distance(to: rightWrist)
        return distance < clapThreshold
    }
    
    private func detectLean(joints: BodyJoints) -> GameTypes.GamePose? {
        guard let leftShoulder = joints.leftShoulder,
              let rightShoulder = joints.rightShoulder else { return nil }
        
        let shoulderAngle = leftShoulder.angle(to: rightShoulder)
        let angleFromHorizontal = abs(shoulderAngle)
        
        if angleFromHorizontal > leanThreshold {
            return leftShoulder.y < rightShoulder.y ? .leftLean : .rightLean
        }
        
        return nil
    }
    
    private func isRunningInPlace(joints: BodyJoints) -> Bool {
        // Simplified running in place detection
        // This would need more sophisticated temporal analysis
        guard let leftKnee = joints.leftKnee,
              let rightKnee = joints.rightKnee,
              let hipCenter = joints.hipCenter else { return false }
        
        let baselineHip = isCalibrated ? calibrationData.baselineHipHeight : 0.45
        let threshold = baselineHip + 0.03
        
        // Look for alternating knee lifts (simplified version)
        let leftKneeLifted = leftKnee.y < threshold
        let rightKneeLifted = rightKnee.y < threshold
        
        return leftKneeLifted || rightKneeLifted
    }
    
    // MARK: - Filtering and Priority Methods
    
    private func selectHighestPriorityPose(from poses: [GameTypes.GamePose]) -> GameTypes.GamePose {
        return poses.max { pose1, pose2 in
            let priority1 = posePriority[pose1] ?? 0
            let priority2 = posePriority[pose2] ?? 0
            return priority1 < priority2
        } ?? .idle
    }
    
    private func applyTemporalFiltering(pose: GameTypes.GamePose, time: TimeInterval) -> GameTypes.GamePose {
        // If this is an action pose and we haven't held the previous pose long enough, continue with previous
        if pose.isActionPose && time - lastPoseTime < minPoseHoldTime {
            return detectedPose
        }
        
        // If we've been in the same pose too long, reset to idle
        if pose == detectedPose && time - lastPoseTime > maxPoseHoldTime {
            return .idle
        }
        
        return pose
    }
    
    private func updateComboDetection(pose: GameTypes.GamePose, time: TimeInterval) {
        // Start new combo if this is the first action pose
        if comboBuffer.isEmpty && pose.isActionPose {
            comboStartTime = time
        }
        
        // Add to combo if it's an action pose and within time window
        if pose.isActionPose && time - comboStartTime <= comboTimeWindow {
            comboBuffer.append(pose)
            
            // Limit combo size
            if comboBuffer.count > maxComboSize {
                comboBuffer.removeFirst()
            }
            
            // Update published combo moves
            DispatchQueue.main.async {
                self.comboMoves = self.comboBuffer
            }
        } else if !pose.isActionPose || time - comboStartTime > comboTimeWindow {
            // Reset combo if idle pose or timeout
            comboBuffer.removeAll()
            comboStartTime = time
            
            DispatchQueue.main.async {
                self.comboMoves.removeAll()
            }
        }
    }
    
    private func updatePose(_ pose: GameTypes.GamePose, confidence: Float) {
        let currentTime = CACurrentMediaTime()
        
        if pose != detectedPose {
            lastPoseTime = currentTime
            GameLogger.log("Pose changed: \(detectedPose.displayName) -> \(pose.displayName)", level: .debug)
        }
        
        DispatchQueue.main.async {
            self.detectedPose = pose
            self.poseConfidence = confidence
        }
    }
}

// MARK: - Calibration Support
extension GamePoseMapper {
    
    /// Check if mapper is properly calibrated
    public var isCalibrationComplete: Bool {
        return isCalibrated
    }
    
    /// Get recommended calibration poses
    public static var calibrationPoses: [GameTypes.GamePose] {
        return [.idle, .jump, .crouch, .leftSideStep, .rightSideStep]
    }
}

// MARK: - Debug Support
extension GamePoseMapper {
    
    /// Get detailed debug information about current pose detection
    public var debugInfo: String {
        return """
        Pose Mapper Debug:
        - Current Pose: \(detectedPose.displayName)
        - Confidence: \(String(format: "%.2f", poseConfidence))
        - Calibrated: \(isCalibrated)
        - Combo Moves: \(comboMoves.map { $0.displayName }.joined(separator: ", "))
        - Combo Buffer Size: \(comboBuffer.count)
        """
    }
}
