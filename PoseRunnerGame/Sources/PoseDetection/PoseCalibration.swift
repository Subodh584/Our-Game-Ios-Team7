import Foundation
import UIKit

/// Auto-calibration system for personalized pose detection
public class PoseCalibration: ObservableObject {
    
    // MARK: - Published Properties
    @Published public private(set) var isCalibrating = false
    @Published public private(set) var calibrationProgress: Float = 0.0
    @Published public private(set) var currentCalibrationStep = ""
    @Published public private(set) var calibrationData: CalibrationData?
    @Published public private(set) var isComplete = false
    
    // MARK: - Private Properties
    private var calibrationStartTime: TimeInterval = 0
    private let calibrationDuration = GameConfig.calibrationDuration
    private var sampledJoints: [BodyJoints] = []
    private let requiredSamples = 30 // Samples needed for stable calibration
    
    // Calibration poses and their data
    private var calibrationPoses: [GameTypes.GamePose] = [.idle]
    private var currentPoseIndex = 0
    private var poseData: [GameTypes.GamePose: [BodyJoints]] = [:]
    
    // Visual feedback
    public var onCalibrationUpdate: ((String, Float) -> Void)?
    public var onCalibrationComplete: ((CalibrationData) -> Void)?
    
    // MARK: - Initialization
    public init() {
        setupCalibrationSequence()
        GameLogger.log("PoseCalibration initialized")
    }
    
    // MARK: - Public Methods
    
    /// Start the auto-calibration process
    public func startCalibration() {
        guard !isCalibrating else { return }
        
        isCalibrating = true
        calibrationProgress = 0.0
        isComplete = false
        currentPoseIndex = 0
        poseData.removeAll()
        sampledJoints.removeAll()
        
        calibrationStartTime = CACurrentMediaTime()
        currentCalibrationStep = "Please stand in a neutral position"
        
        GameLogger.log("Calibration started")
        notifyCalibrationUpdate()
    }
    
    /// Stop calibration process
    public func stopCalibration() {
        isCalibrating = false
        calibrationProgress = 0.0
        currentCalibrationStep = ""
        poseData.removeAll()
        sampledJoints.removeAll()
        
        GameLogger.log("Calibration stopped")
    }
    
    /// Process body joints during calibration
    public func processCalibrationFrame(joints: BodyJoints, confidence: Float) {
        guard isCalibrating && joints.isValid && confidence > 0.7 else { return }
        
        let currentTime = CACurrentMediaTime()
        let elapsed = currentTime - calibrationStartTime
        
        // Check if we're in the active calibration period for current pose
        if elapsed >= 1.0 && elapsed <= calibrationDuration + 1.0 {
            sampledJoints.append(joints)
            
            // Update progress
            let progress = Float(sampledJoints.count) / Float(requiredSamples)
            calibrationProgress = min(progress, 1.0)
            
            // Check if we have enough samples for current pose
            if sampledJoints.count >= requiredSamples {
                finalizePoseCalibration()
            }
        } else if elapsed > calibrationDuration + 1.0 {
            // Move to next pose or complete calibration
            moveToNextPoseOrComplete()
        }
        
        notifyCalibrationUpdate()
    }
    
    /// Get calibration data from saved preferences
    public func loadSavedCalibration() -> CalibrationData? {
        let defaults = UserDefaults.standard
        
        guard let data = defaults.data(forKey: "PoseCalibrationData"),
              let saved = try? JSONDecoder().decode(CalibrationData.self, from: data) else {
            return nil
        }
        
        self.calibrationData = saved
        self.isComplete = true
        
        GameLogger.log("Loaded saved calibration data")
        return saved
    }
    
    /// Save calibration data to preferences
    public func saveCalibration() {
        guard let data = calibrationData else { return }
        
        let defaults = UserDefaults.standard
        if let encoded = try? JSONEncoder().encode(data) {
            defaults.set(encoded, forKey: "PoseCalibrationData")
            GameLogger.log("Calibration data saved")
        }
    }
    
    // MARK: - Private Methods
    
    private func setupCalibrationSequence() {
        calibrationPoses = [.idle] // Start with idle pose only for now
        // Future: Add more poses for advanced calibration
    }
    
    private func finalizePoseCalibration() {
        let currentPose = calibrationPoses[currentPoseIndex]
        poseData[currentPose] = Array(sampledJoints)
        
        GameLogger.log("Collected \(sampledJoints.count) samples for pose: \(currentPose.displayName)")
        
        // Clear samples for next pose
        sampledJoints.removeAll()
    }
    
    private func moveToNextPoseOrComplete() {
        currentPoseIndex += 1
        
        if currentPoseIndex >= calibrationPoses.count {
            // All poses calibrated, calculate final calibration data
            completeCalibration()
        } else {
            // Move to next pose
            startNextPose()
        }
    }
    
    private func startNextPose() {
        let nextPose = calibrationPoses[currentPoseIndex]
        currentCalibrationStep = "Please perform: \(nextPose.displayName)"
        calibrationStartTime = CACurrentMediaTime()
        calibrationProgress = 0.0
        
        GameLogger.log("Starting calibration for pose: \(nextPose.displayName)")
    }
    
    private func completeCalibration() {
        guard let idleJoints = poseData[.idle], !idleJoints.isEmpty else {
            GameLogger.log("Calibration failed: No idle pose data", level: .error)
            stopCalibration()
            return
        }
        
        // Calculate calibration metrics from idle pose
        let calculatedData = calculateCalibrationData(from: idleJoints)
        
        // Update state
        isCalibrating = false
        isComplete = true
        calibrationData = calculatedData
        currentCalibrationStep = "Calibration complete!"
        calibrationProgress = 1.0
        
        // Save for future use
        saveCalibration()
        
        // Notify completion
        onCalibrationComplete?(calculatedData)
        
        GameLogger.log("Calibration completed successfully")
    }
    
    private func calculateCalibrationData(from joints: [BodyJoints]) -> CalibrationData {
        // Calculate average measurements from all samples
        var hipHeights: [CGFloat] = []
        var shoulderWidths: [CGFloat] = []
        var armLengths: [CGFloat] = []
        var legLengths: [CGFloat] = []
        var torsoLengths: [CGFloat] = []
        
        for joint in joints {
            // Hip height (baseline for jump/crouch detection)
            if let hipCenter = joint.hipCenter {
                hipHeights.append(hipCenter.y)
            }
            
            // Shoulder width
            if let leftShoulder = joint.leftShoulder,
               let rightShoulder = joint.rightShoulder {
                let width = abs(rightShoulder.x - leftShoulder.x)
                shoulderWidths.append(width)
            }
            
            // Arm length (shoulder to wrist)
            if let leftShoulder = joint.leftShoulder,
               let leftWrist = joint.leftWrist {
                let length = leftShoulder.distance(to: leftWrist)
                armLengths.append(length)
            }
            
            // Leg length (hip to ankle)
            if let leftHip = joint.leftHip,
               let leftAnkle = joint.leftAnkle {
                let length = leftHip.distance(to: leftAnkle)
                legLengths.append(length)
            }
            
            // Torso length (shoulder to hip)
            if let shoulderCenter = joint.shoulderCenter,
               let hipCenter = joint.hipCenter {
                let length = shoulderCenter.distance(to: hipCenter)
                torsoLengths.append(length)
            }
        }
        
        // Calculate averages with fallback to defaults
        let avgHipHeight = hipHeights.average ?? CalibrationData.default.baselineHipHeight
        let avgShoulderWidth = shoulderWidths.average ?? CalibrationData.default.shoulderWidth
        let avgArmLength = armLengths.average ?? CalibrationData.default.armLength
        let avgLegLength = legLengths.average ?? CalibrationData.default.legLength
        let avgTorsoLength = torsoLengths.average ?? CalibrationData.default.torsoLength
        
        return CalibrationData(
            hipHeight: avgHipHeight,
            shoulderWidth: avgShoulderWidth,
            armLength: avgArmLength,
            legLength: avgLegLength,
            torsoLength: avgTorsoLength
        )
    }
    
    private func notifyCalibrationUpdate() {
        DispatchQueue.main.async {
            self.isComplete = true
            self.isCalibrating = false
        }
    }
}

// MARK: - Calibration Data Extensions
extension CalibrationData: Codable {
    enum CodingKeys: String, CodingKey {
        case baselineHipHeight
        case shoulderWidth
        case armLength
        case legLength
        case torsoLength
    }
    
    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.baselineHipHeight = try container.decode(CGFloat.self, forKey: .baselineHipHeight)
        self.shoulderWidth = try container.decode(CGFloat.self, forKey: .shoulderWidth)
        self.armLength = try container.decode(CGFloat.self, forKey: .armLength)
        self.legLength = try container.decode(CGFloat.self, forKey: .legLength)
        self.torsoLength = try container.decode(CGFloat.self, forKey: .torsoLength)
    }
    
    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(baselineHipHeight, forKey: .baselineHipHeight)
        try container.encode(shoulderWidth, forKey: .shoulderWidth)
        try container.encode(armLength, forKey: .armLength)
        try container.encode(legLength, forKey: .legLength)
        try container.encode(torsoLength, forKey: .torsoLength)
    }
}

// MARK: - Array Extensions for Calibration
extension Array where Element == CGFloat {
    var average: CGFloat? {
        guard !isEmpty else { return nil }
        return reduce(0, +) / CGFloat(count)
    }
}

// MARK: - Debug Support
extension PoseCalibration {
    
    /// Get detailed calibration debug information
    public var debugInfo: String {
        return """
        Calibration Debug:
        - Is Calibrating: \(isCalibrating)
        - Progress: \(String(format: "%.1f%%", calibrationProgress * 100))
        - Current Step: \(currentCalibrationStep)
        - Samples Collected: \(sampledJoints.count)
        - Is Complete: \(isComplete)
        - Has Data: \(calibrationData != nil)
        """
    }
    
    /// Force complete calibration with current data (for testing)
    public func forceComplete() {
        guard isCalibrating && !sampledJoints.isEmpty else { return }
        
        // Use current samples as idle pose data
        poseData[.idle] = sampledJoints
        completeCalibration()
    }
}
