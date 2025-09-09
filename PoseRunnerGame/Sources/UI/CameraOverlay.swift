import UIKit
import SpriteKit

/// Camera overlay UI component for pose detection feedback
public class CameraOverlay: UIView {
    
    // MARK: - UI Components
    private let frameIndicator = UIView()
    private let poseLabel = UILabel()
    private let confidenceLabel = UILabel()
    private let calibrationView = UIView()
    private let calibrationLabel = UILabel()
    private let progressBar = UIProgressView()
    private let instructionLabel = UILabel()
    
    // MARK: - Visual Feedback
    private let frameOutline = CAShapeLayer()
    private var poseIndicators: [UIView] = []
    private let statusStack = UIStackView()
    
    // MARK: - Animation Properties
    private var pulseAnimation: CABasicAnimation?
    private var currentFrameColor: UIColor = .red
    
    // MARK: - Initialization
    public override init(frame: CGRect) {
        super.init(frame: frame)
        setupUI()
        setupConstraints()
        setupAnimations()
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupUI()
        setupConstraints()
        setupAnimations()
    }
    
    // MARK: - Setup Methods
    private func setupUI() {
        backgroundColor = UIColor.clear
        
        setupFrameIndicator()
        setupLabels()
        setupCalibrationView()
        setupStatusStack()
        setupFrameOutline()
    }
    
    private func setupFrameIndicator() {
        frameIndicator.backgroundColor = .red
        frameIndicator.layer.cornerRadius = 10
        frameIndicator.layer.borderWidth = 2
        frameIndicator.layer.borderColor = UIColor.white.cgColor
        frameIndicator.translatesAutoresizingMaskIntoConstraints = false
        addSubview(frameIndicator)
    }
    
    private func setupLabels() {
        // Pose label
        poseLabel.text = "Pose: Idle"
        poseLabel.textColor = .white
        poseLabel.font = UIFont.boldSystemFont(ofSize: 18)
        poseLabel.textAlignment = .center
        poseLabel.backgroundColor = UIColor.black.withAlphaComponent(0.6)
        poseLabel.layer.cornerRadius = 8
        poseLabel.layer.masksToBounds = true
        poseLabel.translatesAutoresizingMaskIntoConstraints = false
        
        // Confidence label
        confidenceLabel.text = "Confidence: 0%"
        confidenceLabel.textColor = .white
        confidenceLabel.font = UIFont.systemFont(ofSize: 14)
        confidenceLabel.textAlignment = .center
        confidenceLabel.backgroundColor = UIColor.black.withAlphaComponent(0.6)
        confidenceLabel.layer.cornerRadius = 6
        confidenceLabel.layer.masksToBounds = true
        confidenceLabel.translatesAutoresizingMaskIntoConstraints = false
        
        // Instruction label
        instructionLabel.text = "Stand in the frame to begin"
        instructionLabel.textColor = .white
        instructionLabel.font = UIFont.systemFont(ofSize: 16)
        instructionLabel.textAlignment = .center
        instructionLabel.numberOfLines = 0
        instructionLabel.backgroundColor = UIColor.black.withAlphaComponent(0.7)
        instructionLabel.layer.cornerRadius = 10
        instructionLabel.layer.masksToBounds = true
        instructionLabel.translatesAutoresizingMaskIntoConstraints = false
        
        addSubview(poseLabel)
        addSubview(confidenceLabel)
        addSubview(instructionLabel)
    }
    
    private func setupCalibrationView() {
        calibrationView.backgroundColor = UIColor.black.withAlphaComponent(0.8)
        calibrationView.layer.cornerRadius = 15
        calibrationView.isHidden = true
        calibrationView.translatesAutoresizingMaskIntoConstraints = false
        
        // Calibration label
        calibrationLabel.text = "Calibrating..."
        calibrationLabel.textColor = .white
        calibrationLabel.font = UIFont.boldSystemFont(ofSize: 20)
        calibrationLabel.textAlignment = .center
        calibrationLabel.numberOfLines = 0
        calibrationLabel.translatesAutoresizingMaskIntoConstraints = false
        
        // Progress bar
        progressBar.progressTintColor = .green
        progressBar.trackTintColor = .gray
        progressBar.layer.cornerRadius = 5
        progressBar.layer.masksToBounds = true
        progressBar.translatesAutoresizingMaskIntoConstraints = false
        
        calibrationView.addSubview(calibrationLabel)
        calibrationView.addSubview(progressBar)
        addSubview(calibrationView)
    }
    
    private func setupStatusStack() {
        statusStack.axis = .vertical
        statusStack.spacing = 8
        statusStack.alignment = .leading
        statusStack.translatesAutoresizingMaskIntoConstraints = false
        
        statusStack.addArrangedSubview(poseLabel)
        statusStack.addArrangedSubview(confidenceLabel)
        
        addSubview(statusStack)
    }
    
    private func setupFrameOutline() {
        frameOutline.fillColor = UIColor.clear.cgColor
        frameOutline.strokeColor = UIColor.red.cgColor
        frameOutline.lineWidth = 4
        frameOutline.lineDashPattern = [10, 5]
        layer.addSublayer(frameOutline)
    }
    
    private func setupConstraints() {
        NSLayoutConstraint.activate([
            // Frame indicator
            frameIndicator.topAnchor.constraint(equalTo: safeAreaLayoutGuide.topAnchor, constant: 20),
            frameIndicator.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -20),
            frameIndicator.widthAnchor.constraint(equalToConstant: 20),
            frameIndicator.heightAnchor.constraint(equalToConstant: 20),
            
            // Status stack
            statusStack.topAnchor.constraint(equalTo: safeAreaLayoutGuide.topAnchor, constant: 20),
            statusStack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 20),
            statusStack.widthAnchor.constraint(lessThanOrEqualToConstant: 200),
            
            // Instruction label
            instructionLabel.centerXAnchor.constraint(equalTo: centerXAnchor),
            instructionLabel.bottomAnchor.constraint(equalTo: safeAreaLayoutGuide.bottomAnchor, constant: -50),
            instructionLabel.leadingAnchor.constraint(greaterThanOrEqualTo: leadingAnchor, constant: 20),
            instructionLabel.trailingAnchor.constraint(lessThanOrEqualTo: trailingAnchor, constant: -20),
            
            // Calibration view
            calibrationView.centerXAnchor.constraint(equalTo: centerXAnchor),
            calibrationView.centerYAnchor.constraint(equalTo: centerYAnchor),
            calibrationView.widthAnchor.constraint(equalToConstant: 300),
            calibrationView.heightAnchor.constraint(equalToConstant: 150),
            
            // Calibration label
            calibrationLabel.topAnchor.constraint(equalTo: calibrationView.topAnchor, constant: 20),
            calibrationLabel.leadingAnchor.constraint(equalTo: calibrationView.leadingAnchor, constant: 20),
            calibrationLabel.trailingAnchor.constraint(equalTo: calibrationView.trailingAnchor, constant: -20),
            
            // Progress bar
            progressBar.topAnchor.constraint(equalTo: calibrationLabel.bottomAnchor, constant: 20),
            progressBar.leadingAnchor.constraint(equalTo: calibrationView.leadingAnchor, constant: 20),
            progressBar.trailingAnchor.constraint(equalTo: calibrationView.trailingAnchor, constant: -20),
            progressBar.heightAnchor.constraint(equalToConstant: 10)
        ])
    }
    
    private func setupAnimations() {
        // Create pulse animation for frame indicator
        pulseAnimation = CABasicAnimation(keyPath: "transform.scale")
        pulseAnimation?.fromValue = 1.0
        pulseAnimation?.toValue = 1.3
        pulseAnimation?.duration = 0.6
        pulseAnimation?.autoreverses = true
        pulseAnimation?.repeatCount = .infinity
        pulseAnimation?.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
    }
    
    // MARK: - Public Interface
    
    /// Update pose detection status
    public func updatePoseStatus(pose: GameTypes.GamePose, confidence: Float) {
        DispatchQueue.main.async { [weak self] in
            self?.poseLabel.text = "Pose: \(pose.displayName)"
            self?.confidenceLabel.text = "Confidence: \(Int(confidence * 100))%"
            
            // Update label colors based on confidence
            self?.updateLabelColors(confidence: confidence)
        }
    }
    
    /// Update frame detection status
    public func updateFrameStatus(inFrame: Bool) {
        DispatchQueue.main.async { [weak self] in
            self?.updateFrameIndicator(inFrame: inFrame)
            self?.updateFrameOutline(inFrame: inFrame)
            self?.updateInstructions(inFrame: inFrame)
        }
    }
    
    /// Show calibration UI
    public func showCalibration(message: String, progress: Float) {
        DispatchQueue.main.async { [weak self] in
            self?.calibrationView.isHidden = false
            self?.calibrationLabel.text = message
            self?.progressBar.progress = progress
            
            // Add fade in animation if just showing
            if self?.calibrationView.alpha == 0 {
                UIView.animate(withDuration: 0.3) {
                    self?.calibrationView.alpha = 1.0
                }
            }
        }
    }
    
    /// Hide calibration UI
    public func hideCalibration() {
        DispatchQueue.main.async { [weak self] in
            UIView.animate(withDuration: 0.3, animations: {
                self?.calibrationView.alpha = 0
            }) { _ in
                self?.calibrationView.isHidden = true
                self?.calibrationView.alpha = 1.0
            }
        }
    }
    
    /// Show game instructions
    public func showInstructions(_ text: String) {
        DispatchQueue.main.async { [weak self] in
            self?.instructionLabel.text = text
            self?.instructionLabel.isHidden = false
            
            // Animate text appearance
            self?.instructionLabel.alpha = 0
            UIView.animate(withDuration: 0.5) {
                self?.instructionLabel.alpha = 1.0
            }
        }
    }
    
    /// Hide instructions
    public func hideInstructions() {
        DispatchQueue.main.async { [weak self] in
            UIView.animate(withDuration: 0.3) {
                self?.instructionLabel.alpha = 0
            } completion: { _ in
                self?.instructionLabel.isHidden = true
            }
        }
    }
    
    /// Show pose achievement effect
    public func showPoseAchievement(_ pose: GameTypes.GamePose) {
        DispatchQueue.main.async { [weak self] in
            self?.showAchievementBanner(text: "Great \(pose.displayName)!")
        }
    }
    
    // MARK: - Private Update Methods
    
    private func updateFrameIndicator(inFrame: Bool) {
        let newColor: UIColor = inFrame ? .green : .red
        
        if newColor != currentFrameColor {
            currentFrameColor = newColor
            
            UIView.animate(withDuration: 0.3) { [weak self] in
                self?.frameIndicator.backgroundColor = newColor
            }
            
            // Add or remove pulse animation
            if inFrame {
                frameIndicator.layer.removeAnimation(forKey: "pulse")
            } else {
                if let pulse = pulseAnimation {
                    frameIndicator.layer.add(pulse, forKey: "pulse")
                }
            }
        }
    }
    
    private func updateFrameOutline(inFrame: Bool) {
        let newColor = inFrame ? UIColor.green : UIColor.red
        
        CATransaction.begin()
        CATransaction.setAnimationDuration(0.3)
        frameOutline.strokeColor = newColor.cgColor
        CATransaction.commit()
    }
    
    private func updateLabelColors(confidence: Float) {
        let color: UIColor
        if confidence > 0.8 {
            color = .green
        } else if confidence > 0.6 {
            color = .yellow
        } else if confidence > 0.4 {
            color = .orange
        } else {
            color = .red
        }
        
        poseLabel.textColor = color
        confidenceLabel.textColor = color
    }
    
    private func updateInstructions(inFrame: Bool) {
        if inFrame {
            instructionLabel.text = "Perform poses to play!"
        } else {
            instructionLabel.text = "Move back into the frame"
        }
    }
    
    // MARK: - Visual Effects
    
    private func showAchievementBanner(text: String) {
        let banner = UILabel()
        banner.text = text
        banner.textColor = .white
        banner.font = UIFont.boldSystemFont(ofSize: 24)
        banner.textAlignment = .center
        banner.backgroundColor = UIColor.green.withAlphaComponent(0.8)
        banner.layer.cornerRadius = 15
        banner.layer.masksToBounds = true
        banner.translatesAutoresizingMaskIntoConstraints = false
        
        addSubview(banner)
        
        NSLayoutConstraint.activate([
            banner.centerXAnchor.constraint(equalTo: centerXAnchor),
            banner.topAnchor.constraint(equalTo: safeAreaLayoutGuide.topAnchor, constant: 100),
            banner.widthAnchor.constraint(equalToConstant: 250),
            banner.heightAnchor.constraint(equalToConstant: 50)
        ])
        
        // Animation
        banner.alpha = 0
        banner.transform = CGAffineTransform(scaleX: 0.8, y: 0.8)
        
        UIView.animate(withDuration: 0.3, animations: {
            banner.alpha = 1.0
            banner.transform = .identity
        }) { _ in
            UIView.animate(withDuration: 0.3, delay: 2.0, options: [], animations: {
                banner.alpha = 0
                banner.transform = CGAffineTransform(scaleX: 0.8, y: 0.8)
            }) { _ in
                banner.removeFromSuperview()
            }
        }
    }
    
    // MARK: - Layout Updates
    
    public override func layoutSubviews() {
        super.layoutSubviews()
        updateFrameOutlinePath()
    }
    
    private func updateFrameOutlinePath() {
        let margin: CGFloat = 40
        let rect = CGRect(
            x: margin,
            y: margin,
            width: bounds.width - 2 * margin,
            height: bounds.height - 2 * margin
        )
        
        frameOutline.path = UIBezierPath(roundedRect: rect, cornerRadius: 20).cgPath
    }
}

// MARK: - Pose Indicator Management
extension CameraOverlay {
    
    /// Add visual indicators for specific pose requirements
    public func addPoseIndicator(for pose: GameTypes.GamePose, at position: CGPoint) {
        let indicator = createPoseIndicator(for: pose)
        indicator.center = position
        addSubview(indicator)
        poseIndicators.append(indicator)
        
        // Animate appearance
        indicator.alpha = 0
        indicator.transform = CGAffineTransform(scaleX: 0.5, y: 0.5)
        
        UIView.animate(withDuration: 0.4, delay: 0, usingSpringWithDamping: 0.6, initialSpringVelocity: 0.8, options: [], animations: {
            indicator.alpha = 1.0
            indicator.transform = .identity
        })
    }
    
    /// Remove all pose indicators
    public func clearPoseIndicators() {
        for indicator in poseIndicators {
            UIView.animate(withDuration: 0.3, animations: {
                indicator.alpha = 0
                indicator.transform = CGAffineTransform(scaleX: 0.1, y: 0.1)
            }) { _ in
                indicator.removeFromSuperview()
            }
        }
        poseIndicators.removeAll()
    }
    
    private func createPoseIndicator(for pose: GameTypes.GamePose) -> UIView {
        let indicator = UIView(frame: CGRect(x: 0, y: 0, width: 60, height: 60))
        indicator.backgroundColor = UIColor.blue.withAlphaComponent(0.7)
        indicator.layer.cornerRadius = 30
        indicator.layer.borderWidth = 3
        indicator.layer.borderColor = UIColor.white.cgColor
        
        // Add pose-specific icon/text
        let label = UILabel(frame: indicator.bounds)
        label.text = getPoseSymbol(for: pose)
        label.textColor = .white
        label.font = UIFont.boldSystemFont(ofSize: 16)
        label.textAlignment = .center
        indicator.addSubview(label)
        
        // Add pulsing animation
        let pulse = CABasicAnimation(keyPath: "transform.scale")
        pulse.fromValue = 1.0
        pulse.toValue = 1.2
        pulse.duration = 1.0
        pulse.autoreverses = true
        pulse.repeatCount = .infinity
        indicator.layer.add(pulse, forKey: "pulse")
        
        return indicator
    }
    
    private func getPoseSymbol(for pose: GameTypes.GamePose) -> String {
        switch pose {
        case .jump: return "↑"
        case .crouch: return "↓"
        case .leftSideStep: return "←"
        case .rightSideStep: return "→"
        case .clap: return "👏"
        case .leftHandUp: return "🤚"
        case .rightHandUp: return "✋"
        case .leftLean: return "↖"
        case .rightLean: return "↗"
        case .runInPlace: return "🏃"
        case .idle: return "⏸"
        }
    }
}
