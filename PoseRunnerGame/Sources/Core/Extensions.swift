import Foundation
import UIKit
import CoreGraphics

/// Useful extensions for the Pose Runner Game
extension CGPoint {
    /// Calculate distance between two points
    func distance(to point: CGPoint) -> CGFloat {
        let dx = x - point.x
        let dy = y - point.y
        return sqrt(dx * dx + dy * dy)
    }
    
    /// Calculate angle between two points in radians
    func angle(to point: CGPoint) -> CGFloat {
        let dx = point.x - x
        let dy = point.y - y
        return atan2(dy, dx)
    }
    
    /// Check if point is within a certain distance of another point
    func isNear(_ point: CGPoint, threshold: CGFloat) -> Bool {
        return distance(to: point) <= threshold
    }
    
    /// Interpolate between two points
    func interpolated(to point: CGPoint, factor: CGFloat) -> CGPoint {
        let clampedFactor = max(0, min(1, factor))
        return CGPoint(
            x: x + (point.x - x) * clampedFactor,
            y: y + (point.y - y) * clampedFactor
        )
    }
}

extension Array where Element == CGPoint {
    /// Calculate the average point of an array of points
    var average: CGPoint? {
        guard !isEmpty else { return nil }
        let sum = reduce(CGPoint.zero) { CGPoint(x: $0.x + $1.x, y: $0.y + $1.y) }
        return CGPoint(x: sum.x / CGFloat(count), y: sum.y / CGFloat(count))
    }
}

extension Array where Element == CGFloat {
    /// Calculate moving average with specified window size
    func movingAverage(windowSize: Int) -> [CGFloat] {
        guard count >= windowSize else { return self }
        
        var result: [CGFloat] = []
        for i in 0...(count - windowSize) {
            let slice = Array(self[i..<(i + windowSize)])
            let average = slice.reduce(0, +) / CGFloat(windowSize)
            result.append(average)
        }
        return result
    }
    
    /// Apply simple smoothing filter
    func smoothed(factor: CGFloat = 0.3) -> [CGFloat] {
        guard count > 1 else { return self }
        
        var smoothed = [self[0]]
        for i in 1..<count {
            let smoothedValue = smoothed[i-1] * (1 - factor) + self[i] * factor
            smoothed.append(smoothedValue)
        }
        return smoothed
    }
}

extension TimeInterval {
    /// Convert to milliseconds
    var milliseconds: Int {
        return Int(self * 1000)
    }
    
    /// Create from milliseconds
    static func fromMilliseconds(_ ms: Int) -> TimeInterval {
        return TimeInterval(ms) / 1000.0
    }
}

extension CGFloat {
    /// Clamp value between min and max
    func clamped(min: CGFloat, max: CGFloat) -> CGFloat {
        return Swift.max(min, Swift.min(max, self))
    }
    
    /// Convert radians to degrees
    var degrees: CGFloat {
        return self * 180 / .pi
    }
    
    /// Convert degrees to radians
    var radians: CGFloat {
        return self * .pi / 180
    }
    
    /// Linear interpolation between two values
    func lerp(to target: CGFloat, factor: CGFloat) -> CGFloat {
        return self + (target - self) * factor.clamped(min: 0, max: 1)
    }
}

extension Int {
    /// Convert bytes to human readable format
    var memoryFormatted: String {
        let formatter = ByteCountFormatter()
        formatter.countStyle = .memory
        return formatter.string(fromByteCount: Int64(self))
    }
}

extension DispatchQueue {
    /// Execute code on main queue safely
    static func onMain(execute work: @escaping () -> Void) {
        if Thread.isMainThread {
            work()
        } else {
            DispatchQueue.main.async {
                work()
            }
        }
    }
    
    /// Execute code on background queue with specified quality of service
    static func onBackground(qos: DispatchQoS.QoSClass = .userInitiated, execute work: @escaping () -> Void) {
        DispatchQueue.global(qos: qos).async {
            work()
        }
    }
}

/// Simple timer class for game timing
public class GameTimer {
    private var startTime: CFTimeInterval = 0
    private var pausedTime: CFTimeInterval = 0
    private var isPaused = false
    
    public init() {
        reset()
    }
    
    public func start() {
        startTime = CACurrentMediaTime()
        isPaused = false
    }
    
    public func pause() {
        if !isPaused {
            pausedTime = CACurrentMediaTime()
            isPaused = true
        }
    }
    
    public func resume() {
        if isPaused {
            let pauseDuration = CACurrentMediaTime() - pausedTime
            startTime += pauseDuration
            isPaused = false
        }
    }
    
    public func reset() {
        startTime = CACurrentMediaTime()
        pausedTime = 0
        isPaused = false
    }
    
    public var elapsedTime: TimeInterval {
        if isPaused {
            return pausedTime - startTime
        } else {
            return CACurrentMediaTime() - startTime
        }
    }
}

/// Simple moving average filter for smoothing values
public class MovingAverageFilter<T> where T: Numeric {
    private let windowSize: Int
    private var values: [T] = []
    
    public init(windowSize: Int) {
        self.windowSize = max(1, windowSize)
    }
    
    public func addValue(_ value: T) -> T {
        values.append(value)
        if values.count > windowSize {
            values.removeFirst()
        }
        return averageValue
    }
    
    public var averageValue: T {
        guard !values.isEmpty else { return T.zero }
        let sum = values.reduce(T.zero) { result, value in
            var mutableResult = result
            mutableResult += value
            return mutableResult
        }
        
        // For division, we need to handle this per type
        if T.self == CGFloat.self {
            let floatSum = sum as! CGFloat
            let count = CGFloat(values.count)
            return (floatSum / count) as! T
        } else if T.self == Float.self {
            let floatSum = sum as! Float
            let count = Float(values.count)
            return (floatSum / count) as! T
        } else {
            return sum // Fallback for other numeric types
        }
    }
    
    public func reset() {
        values.removeAll()
    }
}

extension FloatingPoint {
    static var zero: Self {
        return Self(0)
    }
}

extension BinaryInteger {
    static var zero: Self {
        return Self(0)
    }
}

// Remove these redundant extensions since CGFloat and Float already conform to Numeric

/// Debug logging utilities
public struct GameLogger {
    public enum LogLevel: String {
        case debug = "DEBUG"
        case info = "INFO"
        case warning = "WARNING"
        case error = "ERROR"
    }
    
    public static var isEnabled = true
    public static var minimumLevel: LogLevel = .info
    
    public static func log(_ message: String, level: LogLevel = .info, file: String = #file, function: String = #function, line: Int = #line) {
        guard isEnabled && shouldLog(level: level) else { return }
        
        let fileName = (file as NSString).lastPathComponent
        let timestamp = DateFormatter.logFormatter.string(from: Date())
        
        print("[\(timestamp)] [\(level.rawValue)] [\(fileName):\(line)] \(function) - \(message)")
    }
    
    private static func shouldLog(level: LogLevel) -> Bool {
        let levels: [LogLevel] = [.debug, .info, .warning, .error]
        guard let currentIndex = levels.firstIndex(of: level),
              let minimumIndex = levels.firstIndex(of: minimumLevel) else {
            return true
        }
        return currentIndex >= minimumIndex
    }
}

extension DateFormatter {
    static let logFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm:ss.SSS"
        return formatter
    }()
}

/// Performance monitoring utilities
public class PerformanceMonitor {
    private var frameStartTime: CFTimeInterval = 0
    private var frameCount = 0
    private var fpsUpdateTime: CFTimeInterval = 0
    private var currentFPS: Double = 0
    
    public init() {
        reset()
    }
    
    public func frameDidStart() {
        frameStartTime = CACurrentMediaTime()
    }
    
    public func frameDidEnd() {
        frameCount += 1
        let currentTime = CACurrentMediaTime()
        
        if currentTime - fpsUpdateTime >= 1.0 {
            currentFPS = Double(frameCount) / (currentTime - fpsUpdateTime)
            frameCount = 0
            fpsUpdateTime = currentTime
        }
    }
    
    public var fps: Double {
        return currentFPS
    }
    
    public func reset() {
        frameStartTime = CACurrentMediaTime()
        frameCount = 0
        fpsUpdateTime = CACurrentMediaTime()
        currentFPS = 0
    }
    
    public static func measure<T>(_ operation: () throws -> T) rethrows -> (result: T, duration: TimeInterval) {
        let startTime = CACurrentMediaTime()
        let result = try operation()
        let duration = CACurrentMediaTime() - startTime
        return (result, duration)
    }
}
