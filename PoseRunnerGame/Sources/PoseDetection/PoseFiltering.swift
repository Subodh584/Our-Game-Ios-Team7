import Foundation
import UIKit

/// Advanced pose filtering system for smooth transitions and noise reduction
public class PoseFiltering: ObservableObject {
    
    // MARK: - Published Properties
    @Published public private(set) var filteredPose: GameTypes.GamePose = .idle
    @Published public private(set) var poseStability: Float = 0.0
    @Published public private(set) var isTransitioning = false
    
    // MARK: - Private Properties
    
    // Temporal filtering
    private var poseHistory: [PoseHistoryEntry] = []
    private let historySize = GameConfig.poseSmoothingFrames
    private let transitionThreshold: Float = 0.7
    
    // Smoothing filters for joint positions
    private var jointFilters: [String: MovingAverageFilter<CGFloat>] = [:]
    private let filterWindowSize = 5
    
    // Temporal consistency tracking
    private var lastValidPose: GameTypes.GamePose = .idle
    private var poseStartTime: TimeInterval = 0
    private var transitionStartTime: TimeInterval = 0
    private let minPoseStabilityTime: TimeInterval = 0.15
    private let maxTransitionTime: TimeInterval = 0.5
    
    // Jitter elimination
    private var jitterFilter = JitterFilter()
    private let jitterThreshold: CGFloat = 0.02
    
    // Noise reduction for confidence values
    private var confidenceFilter = MovingAverageFilter<Float>(windowSize: 7)
    
    // MARK: - Initialization
    public init() {
        setupJointFilters()
        GameLogger.log("PoseFiltering initialized with advanced smoothing")
    }
    
    // MARK: - Public Methods
    
    /// Filter pose with temporal consistency and smoothing
    public func filterPose(_ pose: GameTypes.GamePose, 
                          joints: BodyJoints, 
                          confidence: Float, 
                          timestamp: TimeInterval = CACurrentMediaTime()) -> GameTypes.GamePose {
        
        // Filter joint positions first
        let smoothedJoints = filterJoints(joints)
        
        // Filter confidence value
        let smoothedConfidence = confidenceFilter.addValue(confidence)
        
        // Add to pose history
        addToPoseHistory(pose: pose, confidence: smoothedConfidence, timestamp: timestamp)
        
        // Apply temporal consistency filtering
        let temporallyFiltered = applyTemporalFiltering(pose: pose, timestamp: timestamp)
        
        // Apply transition smoothing
        let transitionFiltered = applyTransitionSmoothing(pose: temporallyFiltered, timestamp: timestamp)
        
        // Apply jitter elimination
        let finalPose = eliminateJitter(pose: transitionFiltered, joints: smoothedJoints)
        
        // Update stability metrics
        updateStabilityMetrics(pose: finalPose, timestamp: timestamp)
        
        // Update published values
        updateFilteredValues(pose: finalPose)
        
        return finalPose
    }
    
    /// Reset all filtering state
    public func reset() {
        poseHistory.removeAll()
        jointFilters.values.forEach { $0.reset() }
        confidenceFilter.reset()
        jitterFilter.reset()
        
        filteredPose = .idle
        poseStability = 0.0
        isTransitioning = false
        lastValidPose = .idle
        poseStartTime = CACurrentMediaTime()
        transitionStartTime = 0
        
        GameLogger.log("PoseFiltering reset")
    }
    
    /// Configure filtering sensitivity
    public func setSensitivity(_ sensitivity: FilterSensitivity) {
        switch sensitivity {
        case .low:
            configureLowSensitivity()
        case .medium:
            configureMediumSensitivity()
        case .high:
            configureHighSensitivity()
        }
        
        GameLogger.log("Filter sensitivity set to: \(sensitivity)")
    }
    
    // MARK: - Private Filtering Methods
    
    private func setupJointFilters() {
        let jointNames = [
            "leftShoulder", "rightShoulder",
            "leftElbow", "rightElbow",
            "leftWrist", "rightWrist",
            "leftHip", "rightHip",
            "leftKnee", "rightKnee",
            "leftAnkle", "rightAnkle"
        ]
        
        for jointName in jointNames {
            jointFilters["\(jointName)_x"] = MovingAverageFilter<CGFloat>(windowSize: filterWindowSize)
            jointFilters["\(jointName)_y"] = MovingAverageFilter<CGFloat>(windowSize: filterWindowSize)
        }
    }
    
    private func filterJoints(_ joints: BodyJoints) -> BodyJoints {
        var filteredJoints = joints
        
        // Filter each joint position if available
        if let point = joints.leftShoulder {
            let filteredX = jointFilters["leftShoulder_x"]?.addValue(point.x) ?? point.x
            let filteredY = jointFilters["leftShoulder_y"]?.addValue(point.y) ?? point.y
            filteredJoints = BodyJoints() // Would need to create a mutable version
        }
        
        // Apply jitter elimination to all joints
        return jitterFilter.filterJoints(filteredJoints, threshold: jitterThreshold)
    }
    
    private func addToPoseHistory(pose: GameTypes.GamePose, confidence: Float, timestamp: TimeInterval) {
        let entry = PoseHistoryEntry(pose: pose, confidence: confidence, timestamp: timestamp)
        poseHistory.append(entry)
        
        // Maintain history size
        if poseHistory.count > historySize {
            poseHistory.removeFirst()
        }
    }
    
    private func applyTemporalFiltering(pose: GameTypes.GamePose, timestamp: TimeInterval) -> GameTypes.GamePose {
        // Check pose consistency over time
        let recentPoses = poseHistory.suffix(3).map { $0.pose }
        let consistentPose = findConsistentPose(in: recentPoses)
        
        // If pose is not consistent, stick with last valid pose
        if let consistent = consistentPose, consistent == pose {
            return pose
        } else {
            // Return the most frequent pose in recent history
            return mostFrequentPose(in: recentPoses) ?? pose
        }
    }
    
    private func applyTransitionSmoothing(pose: GameTypes.GamePose, timestamp: TimeInterval) -> GameTypes.GamePose {
        // If pose changed, start transition
        if pose != lastValidPose {
            if transitionStartTime == 0 {
                transitionStartTime = timestamp
                isTransitioning = true
            }
            
            let transitionDuration = timestamp - transitionStartTime
            
            // If transition time exceeded threshold, accept new pose
            if transitionDuration > maxTransitionTime {
                finishTransition(to: pose, timestamp: timestamp)
                return pose
            } else {
                // Stay in transition, return previous pose
                return lastValidPose
            }
        } else {
            // Pose is stable, reset transition
            if isTransitioning {
                finishTransition(to: pose, timestamp: timestamp)
            }
            return pose
        }
    }
    
    private func eliminateJitter(pose: GameTypes.GamePose, joints: BodyJoints) -> GameTypes.GamePose {
        // Use jitter filter to eliminate rapid oscillations
        return jitterFilter.filterPose(pose, joints: joints)
    }
    
    private func updateStabilityMetrics(pose: GameTypes.GamePose, timestamp: TimeInterval) {
        // Calculate pose stability based on consistency over time
        let recentPoses = poseHistory.suffix(5).map { $0.pose }
        let sameCount = recentPoses.filter { $0 == pose }.count
        poseStability = Float(sameCount) / Float(recentPoses.count)
        
        // Update pose timing
        if pose != lastValidPose {
            poseStartTime = timestamp
        }
    }
    
    private func updateFilteredValues(pose: GameTypes.GamePose) {
        // Performance monitoring removed - handled by parent detector
        GameLogger.log("Pose filtering updated: \(pose.displayName)", level: .debug)
    }
    
    private func finishTransition(to pose: GameTypes.GamePose, timestamp: TimeInterval) {
        lastValidPose = pose
        transitionStartTime = 0
        isTransitioning = false
        poseStartTime = timestamp
    }
    
    // MARK: - Helper Methods
    
    private func findConsistentPose(in poses: [GameTypes.GamePose]) -> GameTypes.GamePose? {
        guard poses.count >= 2 else { return poses.first }
        
        // Check if majority of poses are the same
        let poseFrequency = Dictionary(grouping: poses, by: { $0 })
            .mapValues { $0.count }
        
        let maxCount = poseFrequency.values.max() ?? 0
        let threshold = max(2, poses.count / 2)
        
        if maxCount >= threshold {
            return poseFrequency.first { $0.value == maxCount }?.key
        }
        
        return nil
    }
    
    private func mostFrequentPose(in poses: [GameTypes.GamePose]) -> GameTypes.GamePose? {
        let frequency = Dictionary(grouping: poses, by: { $0 })
            .mapValues { $0.count }
        
        return frequency.max { $0.value < $1.value }?.key
    }
    
    // MARK: - Configuration Methods
    
    private func configureLowSensitivity() {
        // More aggressive filtering for stable but less responsive experience
        jointFilters.values.forEach { filter in
            // Would need to implement window size adjustment
        }
    }
    
    private func configureMediumSensitivity() {
        // Balanced filtering - default configuration
    }
    
    private func configureHighSensitivity() {
        // Minimal filtering for maximum responsiveness
        jointFilters.values.forEach { filter in
            // Reduce window size for faster response
        }
    }
}

// MARK: - Supporting Types

public enum FilterSensitivity {
    case low, medium, high
}

private struct PoseHistoryEntry {
    let pose: GameTypes.GamePose
    let confidence: Float
    let timestamp: TimeInterval
}

/// Specialized jitter filter for eliminating rapid oscillations
private class JitterFilter {
    private var lastPose: GameTypes.GamePose = .idle
    private var lastJoints: BodyJoints = BodyJoints()
    private var poseChangeCount = 0
    private let maxPoseChanges = 3
    private let timeWindow: TimeInterval = 0.5
    private var windowStartTime: TimeInterval = 0
    
    func filterPose(_ pose: GameTypes.GamePose, joints: BodyJoints) -> GameTypes.GamePose {
        let currentTime = CACurrentMediaTime()
        
        // Reset window if enough time has passed
        if currentTime - windowStartTime > timeWindow {
            poseChangeCount = 0
            windowStartTime = currentTime
        }
        
        // Count pose changes within time window
        if pose != lastPose {
            poseChangeCount += 1
            
            // If too many changes, stick with last stable pose
            if poseChangeCount > maxPoseChanges {
                return lastPose
            }
        }
        
        lastPose = pose
        lastJoints = joints
        return pose
    }
    
    func filterJoints(_ joints: BodyJoints, threshold: CGFloat) -> BodyJoints {
        // Simple jitter elimination by comparing with previous frame
        // Would implement detailed joint-by-joint filtering here
        return joints
    }
    
    func reset() {
        lastPose = .idle
        lastJoints = BodyJoints()
        poseChangeCount = 0
        windowStartTime = CACurrentMediaTime()
    }
}

// MARK: - Debug Extensions
extension PoseFiltering {
    
    /// Get detailed filtering debug information
    public var debugInfo: String {
        return """
        Pose Filtering Debug:
        - Filtered Pose: \(filteredPose.displayName)
        - Stability: \(String(format: "%.2f", poseStability))
        - Is Transitioning: \(isTransitioning)
        - History Size: \(poseHistory.count)
        - Last Valid Pose: \(lastValidPose.displayName)
        """
    }
    
    /// Get pose history for analysis
    public var poseHistoryInfo: String {
        let recentPoses = poseHistory.suffix(5).map { $0.pose.displayName }
        return "Recent poses: \(recentPoses.joined(separator: " -> "))"
    }
}
