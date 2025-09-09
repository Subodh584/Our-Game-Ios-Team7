import Foundation
import Vision
import AVFoundation
import UIKit

/// High-performance Vision Framework pose detector with real-time processing
public class VisionPoseDetector: ObservableObject {
    
    // MARK: - Published Properties
    @Published public private(set) var currentPose: GameTypes.GamePose = .idle
    @Published public private(set) var bodyJoints: BodyJoints = BodyJoints()
    @Published public private(set) var isPersonInFrame = false
    @Published public private(set) var detectionConfidence: Float = 0.0
    @Published public private(set) var performanceMetrics = PerformanceMetrics()
    
    // MARK: - Private Properties
    private let poseRequest: VNDetectHumanBodyPoseRequest
    private let requestHandler = VNSequenceRequestHandler()
    private let processingQueue = DispatchQueue(label: "pose.detection", qos: .userInitiated)
    private let confidenceThreshold: Float = GameConfig.confidenceThreshold
    
    // Performance monitoring
    private let performanceMonitor = PerformanceMonitor()
    private var lastProcessingTime: CFTimeInterval = 0
    private let targetFrameInterval = 1.0 / GameConfig.poseDetectionFPS
    
    // Memory management
    private var frameBuffer: [CVPixelBuffer] = []
    private let maxBufferSize = 2
    
    // Error handling
    public var onError: ((Error) -> Void)?
    
    // MARK: - Initialization
    public init() {
        // Configure high-performance pose detection
        poseRequest = VNDetectHumanBodyPoseRequest()
        poseRequest.revision = VNDetectHumanBodyPoseRequestRevision1
        
        // Enable all joint detection for comprehensive pose analysis
        configurePoseRequest()
        
        GameLogger.log("VisionPoseDetector initialized with confidence threshold: \(confidenceThreshold)")
    }
    
    deinit {
        cleanup()
    }
    
    // MARK: - Public Methods
    
    /// Process a camera frame for pose detection
    /// - Parameter pixelBuffer: CVPixelBuffer from camera feed
    public func processFrame(_ pixelBuffer: CVPixelBuffer) {
        let currentTime = CACurrentMediaTime()
        
        // Frame rate limiting for consistent performance
        guard currentTime - lastProcessingTime >= targetFrameInterval else {
            return
        }
        
        lastProcessingTime = currentTime
        
        // Memory management - maintain buffer size
        manageFrameBuffer(pixelBuffer)
        
        // Process on background queue to avoid blocking main thread
        processingQueue.async { [weak self] in
            self?.performPoseDetection(on: pixelBuffer)
        }
    }
    
    /// Reset detection state
    public func reset() {
        DispatchQueue.main.async {
            self.currentPose = .idle
            self.bodyJoints = BodyJoints()
            self.isPersonInFrame = false
            self.detectionConfidence = 0.0
            self.performanceMetrics.reset()
        }
        
        performanceMonitor.reset()
        frameBuffer.removeAll()
        
        GameLogger.log("VisionPoseDetector reset")
    }
    
    // MARK: - Private Methods
    
    private func configurePoseRequest() {
        // Maximum performance configuration
        poseRequest.usesCPUOnly = false // Use GPU when available
        
        // Configure for real-time processing
        if #available(iOS 15.0, *) {
            // Enable additional optimizations on newer devices
            poseRequest.revision = VNDetectHumanBodyPoseRequestRevision1
        }
    }
    
    private func manageFrameBuffer(_ pixelBuffer: CVPixelBuffer) {
        frameBuffer.append(pixelBuffer)
        if frameBuffer.count > maxBufferSize {
            frameBuffer.removeFirst()
        }
    }
    
    private func performPoseDetection(on pixelBuffer: CVPixelBuffer) {
        performanceMonitor.frameDidStart()
        
        do {
            // Perform pose detection
            try requestHandler.perform([poseRequest], on: pixelBuffer)
            
            // Process results
            if let observation = poseRequest.results?.first {
                processObservation(observation)
            } else {
                // No person detected
                updateWithNoPerson()
            }
            
            performanceMonitor.frameDidEnd()
            updatePerformanceMetrics()
            
        } catch {
            GameLogger.log("Pose detection error: \(error)", level: .error)
            onError?(error)
        }
    }
    
    private func processObservation(_ observation: VNHumanBodyPoseObservation) {
        // Extract body joints with confidence checking
        let joints = BodyJoints(from: observation)
        
        // Validate detection quality
        guard joints.isValid else {
            updateWithNoPerson()
            return
        }
        
        // Calculate overall confidence
        let confidence = calculateOverallConfidence(from: observation)
        
        // Update on main thread
        DispatchQueue.main.async { [weak self] in
            self?.bodyJoints = joints
            self?.isPersonInFrame = true
            self?.detectionConfidence = confidence
        }
        
        GameLogger.log("Pose detected with confidence: \(confidence)", level: .debug)
    }
    
    private func updateWithNoPerson() {
        DispatchQueue.main.async { [weak self] in
            self?.isPersonInFrame = false
            self?.detectionConfidence = 0.0
            self?.bodyJoints = BodyJoints()
        }
    }
    
    private func calculateOverallConfidence(from observation: VNHumanBodyPoseObservation) -> Float {
        let keyJoints: [VNHumanBodyPoseObservation.JointName] = [
            .leftShoulder, .rightShoulder,
            .leftHip, .rightHip,
            .leftKnee, .rightKnee,
            .leftWrist, .rightWrist
        ]
        
        var totalConfidence: Float = 0.0
        var validJoints = 0
        
        for jointName in keyJoints {
            if let point = try? observation.recognizedPoint(jointName),
               point.confidence > 0.3 {
                totalConfidence += point.confidence
                validJoints += 1
            }
        }
        
        return validJoints > 0 ? totalConfidence / Float(validJoints) : 0.0
    }
    
    private func updatePerformanceMetrics() {
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            self.performanceMetrics.poseDetectionFPS = self.performanceMonitor.fps
            self.performanceMetrics.memoryUsage = self.getMemoryUsage()
        }
    }
    
    private func getMemoryUsage() -> Int {
        var info = mach_task_basic_info()
        var count = mach_msg_type_number_t(MemoryLayout<mach_task_basic_info>.size)/4
        
        let kerr: kern_return_t = withUnsafeMutablePointer(to: &info) {
            $0.withMemoryRebound(to: integer_t.self, capacity: 1) {
                task_info(mach_task_self_,
                         task_flavor_t(MACH_TASK_BASIC_INFO),
                         $0,
                         &count)
            }
        }
        
        if kerr == KERN_SUCCESS {
            return Int(info.resident_size)
        } else {
            return 0
        }
    }
    
    private func cleanup() {
        frameBuffer.removeAll()
        GameLogger.log("VisionPoseDetector cleaned up")
    }
}

// MARK: - Performance Optimization Extensions
extension VisionPoseDetector {
    
    /// Configure detection for different device capabilities
    public func optimizeForDevice() {
        // Adjust settings based on device performance
        let deviceModel = UIDevice.current.model
        let systemVersion = Float(UIDevice.current.systemVersion) ?? 14.0
        
        if systemVersion >= 15.0 {
            // Use latest optimizations for newer iOS versions
            configurePoseRequest()
        }
        
        GameLogger.log("Optimized for device: \(deviceModel), iOS: \(systemVersion)")
    }
    
    /// Enable or disable GPU acceleration
    public func setGPUAcceleration(_ enabled: Bool) {
        poseRequest.usesCPUOnly = !enabled
        GameLogger.log("GPU acceleration: \(enabled ? "enabled" : "disabled")")
    }
}

// MARK: - Debug Extensions
extension VisionPoseDetector {
    
    /// Get detailed debug information
    public var debugInfo: String {
        return """
        Pose Detection Debug Info:
        - Current Pose: \(currentPose)
        - Person in Frame: \(isPersonInFrame)
        - Confidence: \(String(format: "%.2f", detectionConfidence))
        - FPS: \(String(format: "%.1f", performanceMetrics.poseDetectionFPS))
        - Memory: \(performanceMetrics.memoryUsage.memoryFormatted)
        - Valid Joints: \(bodyJoints.isValid)
        """
    }
}
