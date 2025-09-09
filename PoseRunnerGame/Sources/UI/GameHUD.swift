import UIKit
import SpriteKit

/// Game HUD (Heads-Up Display) for showing game statistics and controls
public class GameHUD: UIView {
    
    // MARK: - UI Components
    private let scoreLabel = UILabel()
    private let speedLabel = UILabel()
    private let distanceLabel = UILabel()
    private let comboLabel = UILabel()
    private let powerUpStack = UIStackView()
    private let pauseButton = UIButton()
    private let settingsButton = UIButton()
    
    // MARK: - Performance Display
    private let fpsLabel = UILabel()
    private let performanceStack = UIStackView()
    
    // MARK: - Game State
    private var currentScore: Int = 0
    private var currentSpeed: CGFloat = 0
    private var distance: CGFloat = 0
    private var comboCount: Int = 0
    private var activePowerUps: Set<GameTypes.PowerUpType> = []
    
    // MARK: - Callbacks
    public var onPausePressed: (() -> Void)?
    public var onSettingsPressed: (() -> Void)?
    
    // MARK: - Visual Effects
    private var scoreAnimation: CABasicAnimation?
    private var comboEffect: UIView?
    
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
        
        setupLabels()
        setupButtons()
        setupPowerUpStack()
        setupPerformanceDisplay()
    }
    
    private func setupLabels() {
        // Score label
        scoreLabel.text = "Score: 0"
        scoreLabel.textColor = .white
        scoreLabel.font = UIFont.boldSystemFont(ofSize: 24)
        scoreLabel.textAlignment = .left
        scoreLabel.backgroundColor = UIColor.black.withAlphaComponent(0.6)
        scoreLabel.layer.cornerRadius = 8
        scoreLabel.layer.masksToBounds = true
        addLabelPadding(to: scoreLabel)
        
        // Speed label
        speedLabel.text = "Speed: 0"
        speedLabel.textColor = .white
        speedLabel.font = UIFont.systemFont(ofSize: 18)
        speedLabel.textAlignment = .left
        speedLabel.backgroundColor = UIColor.black.withAlphaComponent(0.6)
        speedLabel.layer.cornerRadius = 6
        speedLabel.layer.masksToBounds = true
        addLabelPadding(to: speedLabel)
        
        // Distance label
        distanceLabel.text = "Distance: 0m"
        distanceLabel.textColor = .white
        distanceLabel.font = UIFont.systemFont(ofSize: 16)
        distanceLabel.textAlignment = .left
        distanceLabel.backgroundColor = UIColor.black.withAlphaComponent(0.6)
        distanceLabel.layer.cornerRadius = 6
        distanceLabel.layer.masksToBounds = true
        addLabelPadding(to: distanceLabel)
        
        // Combo label
        comboLabel.text = ""
        comboLabel.textColor = .yellow
        comboLabel.font = UIFont.boldSystemFont(ofSize: 20)
        comboLabel.textAlignment = .center
        comboLabel.backgroundColor = UIColor.orange.withAlphaComponent(0.8)
        comboLabel.layer.cornerRadius = 10
        comboLabel.layer.masksToBounds = true
        comboLabel.isHidden = true
        addLabelPadding(to: comboLabel)
        
        [scoreLabel, speedLabel, distanceLabel, comboLabel].forEach {
            $0.translatesAutoresizingMaskIntoConstraints = false
            addSubview($0)
        }
    }
    
    private func addLabelPadding(to label: UILabel) {
        // Add padding around text
        label.layer.borderWidth = 1
        label.layer.borderColor = UIColor.white.withAlphaComponent(0.3).cgColor
        
        // Add shadow for better visibility
        label.layer.shadowColor = UIColor.black.cgColor
        label.layer.shadowOffset = CGSize(width: 0, height: 2)
        label.layer.shadowOpacity = 0.8
        label.layer.shadowRadius = 3
    }
    
    private func setupButtons() {
        // Pause button
        pauseButton.setTitle("⏸", for: .normal)
        pauseButton.titleLabel?.font = UIFont.systemFont(ofSize: 24)
        pauseButton.backgroundColor = UIColor.black.withAlphaComponent(0.7)
        pauseButton.layer.cornerRadius = 25
        pauseButton.layer.borderWidth = 2
        pauseButton.layer.borderColor = UIColor.white.cgColor
        pauseButton.addTarget(self, action: #selector(pauseButtonPressed), for: .touchUpInside)
        pauseButton.translatesAutoresizingMaskIntoConstraints = false
        
        // Settings button
        settingsButton.setTitle("⚙️", for: .normal)
        settingsButton.titleLabel?.font = UIFont.systemFont(ofSize: 20)
        settingsButton.backgroundColor = UIColor.black.withAlphaComponent(0.7)
        settingsButton.layer.cornerRadius = 20
        settingsButton.layer.borderWidth = 1
        settingsButton.layer.borderColor = UIColor.white.cgColor
        settingsButton.addTarget(self, action: #selector(settingsButtonPressed), for: .touchUpInside)
        settingsButton.translatesAutoresizingMaskIntoConstraints = false
        
        addSubview(pauseButton)
        addSubview(settingsButton)
    }
    
    private func setupPowerUpStack() {
        powerUpStack.axis = .horizontal
        powerUpStack.spacing = 8
        powerUpStack.alignment = .center
        powerUpStack.distribution = .fillEqually
        powerUpStack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(powerUpStack)
    }
    
    private func setupPerformanceDisplay() {
        #if DEBUG
        // FPS label (debug only)
        fpsLabel.text = "FPS: 60"
        fpsLabel.textColor = .white
        fpsLabel.font = UIFont.monospacedSystemFont(ofSize: 12, weight: .regular)
        fpsLabel.textAlignment = .right
        fpsLabel.backgroundColor = UIColor.black.withAlphaComponent(0.8)
        fpsLabel.layer.cornerRadius = 4
        fpsLabel.layer.masksToBounds = true
        addLabelPadding(to: fpsLabel)
        
        performanceStack.axis = .vertical
        performanceStack.spacing = 4
        performanceStack.alignment = .trailing
        performanceStack.addArrangedSubview(fpsLabel)
        
        performanceStack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(performanceStack)
        #endif
    }
    
    private func setupConstraints() {
        NSLayoutConstraint.activate([
            // Score label
            scoreLabel.topAnchor.constraint(equalTo: safeAreaLayoutGuide.topAnchor, constant: 10),
            scoreLabel.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 20),
            scoreLabel.widthAnchor.constraint(greaterThanOrEqualToConstant: 100),
            
            // Speed label
            speedLabel.topAnchor.constraint(equalTo: scoreLabel.bottomAnchor, constant: 8),
            speedLabel.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 20),
            speedLabel.widthAnchor.constraint(greaterThanOrEqualToConstant: 80),
            
            // Distance label
            distanceLabel.topAnchor.constraint(equalTo: speedLabel.bottomAnchor, constant: 8),
            distanceLabel.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 20),
            distanceLabel.widthAnchor.constraint(greaterThanOrEqualToConstant: 100),
            
            // Combo label
            comboLabel.centerXAnchor.constraint(equalTo: centerXAnchor),
            comboLabel.topAnchor.constraint(equalTo: safeAreaLayoutGuide.topAnchor, constant: 80),
            comboLabel.widthAnchor.constraint(greaterThanOrEqualToConstant: 120),
            
            // Pause button
            pauseButton.topAnchor.constraint(equalTo: safeAreaLayoutGuide.topAnchor, constant: 10),
            pauseButton.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -20),
            pauseButton.widthAnchor.constraint(equalToConstant: 50),
            pauseButton.heightAnchor.constraint(equalToConstant: 50),
            
            // Settings button
            settingsButton.topAnchor.constraint(equalTo: pauseButton.bottomAnchor, constant: 10),
            settingsButton.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -20),
            settingsButton.widthAnchor.constraint(equalToConstant: 40),
            settingsButton.heightAnchor.constraint(equalToConstant: 40),
            
            // Power-up stack
            powerUpStack.centerXAnchor.constraint(equalTo: centerXAnchor),
            powerUpStack.bottomAnchor.constraint(equalTo: safeAreaLayoutGuide.bottomAnchor, constant: -20),
            powerUpStack.heightAnchor.constraint(equalToConstant: 40),
            powerUpStack.widthAnchor.constraint(lessThanOrEqualToConstant: 200)
        ])
        
        #if DEBUG
        NSLayoutConstraint.activate([
            performanceStack.topAnchor.constraint(equalTo: settingsButton.bottomAnchor, constant: 20),
            performanceStack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -20),
            performanceStack.widthAnchor.constraint(greaterThanOrEqualToConstant: 80)
        ])
        #endif
    }
    
    private func setupAnimations() {
        // Score animation for when score increases
        scoreAnimation = CABasicAnimation(keyPath: "transform.scale")
        scoreAnimation?.fromValue = 1.0
        scoreAnimation?.toValue = 1.2
        scoreAnimation?.duration = 0.2
        scoreAnimation?.autoreverses = true
        scoreAnimation?.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
    }
    
    // MARK: - Public Interface
    
    /// Update score display with animation
    public func updateScore(_ newScore: Int) {
        let scoreIncrease = newScore - currentScore
        currentScore = newScore
        
        DispatchQueue.main.async { [weak self] in
            self?.scoreLabel.text = "Score: \(newScore)"
            
            // Animate score increase
            if scoreIncrease > 0 {
                self?.animateScoreIncrease(amount: scoreIncrease)
            }
        }
    }
    
    /// Update speed display
    public func updateSpeed(_ speed: CGFloat) {
        currentSpeed = speed
        
        DispatchQueue.main.async { [weak self] in
            self?.speedLabel.text = "Speed: \(Int(speed))"
            
            // Color code based on speed
            let normalizedSpeed = min(speed / 600, 1.0) // Assuming max speed of 600
            let color = UIColor(
                red: normalizedSpeed,
                green: 1.0 - normalizedSpeed,
                blue: 0.3,
                alpha: 1.0
            )
            self?.speedLabel.textColor = color
        }
    }
    
    /// Update distance traveled
    public func updateDistance(_ newDistance: CGFloat) {
        distance = newDistance
        
        DispatchQueue.main.async { [weak self] in
            let meters = Int(newDistance / 10) // Convert to approximate meters
            self?.distanceLabel.text = "Distance: \(meters)m"
        }
    }
    
    /// Update combo counter
    public func updateCombo(_ count: Int) {
        comboCount = count
        
        DispatchQueue.main.async { [weak self] in
            if count > 1 {
                self?.showCombo(count)
            } else {
                self?.hideCombo()
            }
        }
    }
    
    /// Add active power-up indicator
    public func addPowerUp(_ powerUp: GameTypes.PowerUpType, duration: TimeInterval) {
        guard !activePowerUps.contains(powerUp) else { return }
        
        activePowerUps.insert(powerUp)
        
        DispatchQueue.main.async { [weak self] in
            self?.addPowerUpIndicator(powerUp, duration: duration)
        }
    }
    
    /// Remove power-up indicator
    public func removePowerUp(_ powerUp: GameTypes.PowerUpType) {
        activePowerUps.remove(powerUp)
        
        DispatchQueue.main.async { [weak self] in
            self?.removePowerUpIndicator(powerUp)
        }
    }
    
    /// Update performance metrics (debug mode)
    public func updatePerformance(fps: Double, memory: Int) {
        #if DEBUG
        DispatchQueue.main.async { [weak self] in
            self?.fpsLabel.text = "FPS: \(Int(fps))"
            
            // Color code FPS
            let color: UIColor
            if fps >= 55 {
                color = .green
            } else if fps >= 30 {
                color = .yellow
            } else {
                color = .red
            }
            self?.fpsLabel.textColor = color
        }
        #endif
    }
    
    /// Show game paused overlay
    public func showPaused() {
        DispatchQueue.main.async { [weak self] in
            self?.pauseButton.setTitle("▶️", for: .normal)
            self?.addPausedOverlay()
        }
    }
    
    /// Hide game paused overlay
    public func hidePaused() {
        DispatchQueue.main.async { [weak self] in
            self?.pauseButton.setTitle("⏸", for: .normal)
            self?.removePausedOverlay()
        }
    }
    
    // MARK: - Button Actions
    
    @objc private func pauseButtonPressed() {
        // Add haptic feedback
        let impact = UIImpactFeedbackGenerator(style: .medium)
        impact.impactOccurred()
        
        onPausePressed?()
    }
    
    @objc private func settingsButtonPressed() {
        // Add haptic feedback
        let impact = UIImpactFeedbackGenerator(style: .light)
        impact.impactOccurred()
        
        onSettingsPressed?()
    }
    
    // MARK: - Animation Methods
    
    private func animateScoreIncrease(amount: Int) {
        // Animate score label
        if let animation = scoreAnimation {
            scoreLabel.layer.add(animation, forKey: "scoreIncrease")
        }
        
        // Show floating score text
        showFloatingScore(amount: amount)
    }
    
    private func showFloatingScore(amount: Int) {
        let floatingLabel = UILabel()
        floatingLabel.text = "+\(amount)"
        floatingLabel.textColor = .yellow
        floatingLabel.font = UIFont.boldSystemFont(ofSize: 18)
        floatingLabel.textAlignment = .center
        floatingLabel.translatesAutoresizingMaskIntoConstraints = false
        
        addSubview(floatingLabel)
        
        NSLayoutConstraint.activate([
            floatingLabel.centerXAnchor.constraint(equalTo: scoreLabel.centerXAnchor),
            floatingLabel.topAnchor.constraint(equalTo: scoreLabel.bottomAnchor, constant: 5)
        ])
        
        // Animate floating up and fading out
        floatingLabel.alpha = 0
        UIView.animate(withDuration: 0.3, animations: {
            floatingLabel.alpha = 1.0
        }) { _ in
            UIView.animate(withDuration: 1.0, animations: {
                floatingLabel.transform = CGAffineTransform(translationX: 0, y: -50)
                floatingLabel.alpha = 0
            }) { _ in
                floatingLabel.removeFromSuperview()
            }
        }
    }
    
    private func showCombo(_ count: Int) {
        comboLabel.text = "COMBO x\(count)"
        comboLabel.isHidden = false
        
        // Pulse animation
        UIView.animate(withDuration: 0.2, animations: { [weak self] in
            self?.comboLabel.transform = CGAffineTransform(scaleX: 1.2, y: 1.2)
        }) { _ in
            UIView.animate(withDuration: 0.2) { [weak self] in
                self?.comboLabel.transform = .identity
            }
        }
        
        // Change color based on combo level
        let color: UIColor
        if count >= 10 {
            color = .purple
        } else if count >= 5 {
            color = .orange
        } else {
            color = .yellow
        }
        comboLabel.backgroundColor = color.withAlphaComponent(0.8)
    }
    
    private func hideCombo() {
        UIView.animate(withDuration: 0.3) { [weak self] in
            self?.comboLabel.alpha = 0
        } completion: { [weak self] _ in
            self?.comboLabel.isHidden = true
            self?.comboLabel.alpha = 1.0
        }
    }
    
    // MARK: - Power-up Indicators
    
    private func addPowerUpIndicator(_ powerUp: GameTypes.PowerUpType, duration: TimeInterval) {
        let indicator = createPowerUpIndicator(for: powerUp)
        powerUpStack.addArrangedSubview(indicator)
        
        // Animate countdown
        animatePowerUpCountdown(indicator, duration: duration) { [weak self] in
            self?.removePowerUpIndicator(powerUp)
        }
    }
    
    private func removePowerUpIndicator(_ powerUp: GameTypes.PowerUpType) {
        for view in powerUpStack.arrangedSubviews {
            if view.accessibilityIdentifier == powerUp.rawValue {
                UIView.animate(withDuration: 0.3, animations: {
                    view.alpha = 0
                    view.transform = CGAffineTransform(scaleX: 0.1, y: 0.1)
                }) { _ in
                    self.powerUpStack.removeArrangedSubview(view)
                    view.removeFromSuperview()
                }
                break
            }
        }
    }
    
    private func createPowerUpIndicator(for powerUp: GameTypes.PowerUpType) -> UIView {
        let container = UIView()
        container.backgroundColor = getPowerUpColor(powerUp).withAlphaComponent(0.8)
        container.layer.cornerRadius = 20
        container.layer.borderWidth = 2
        container.layer.borderColor = UIColor.white.cgColor
        container.accessibilityIdentifier = powerUp.rawValue
        
        let label = UILabel()
        label.text = getPowerUpSymbol(powerUp)
        label.textColor = .white
        label.font = UIFont.boldSystemFont(ofSize: 16)
        label.textAlignment = .center
        label.translatesAutoresizingMaskIntoConstraints = false
        
        container.addSubview(label)
        
        NSLayoutConstraint.activate([
            container.widthAnchor.constraint(equalToConstant: 40),
            container.heightAnchor.constraint(equalToConstant: 40),
            label.centerXAnchor.constraint(equalTo: container.centerXAnchor),
            label.centerYAnchor.constraint(equalTo: container.centerYAnchor)
        ])
        
        return container
    }
    
    private func animatePowerUpCountdown(_ indicator: UIView, duration: TimeInterval, completion: @escaping () -> Void) {
        // Create countdown progress indicator
        let progressLayer = CAShapeLayer()
        let center = CGPoint(x: 20, y: 20)
        let radius: CGFloat = 18
        
        progressLayer.path = UIBezierPath(arcCenter: center, radius: radius, startAngle: -CGFloat.pi/2, endAngle: 3*CGFloat.pi/2, clockwise: true).cgPath
        progressLayer.fillColor = UIColor.clear.cgColor
        progressLayer.strokeColor = UIColor.white.cgColor
        progressLayer.lineWidth = 3
        progressLayer.strokeEnd = 1.0
        
        indicator.layer.addSublayer(progressLayer)
        
        // Animate progress
        let animation = CABasicAnimation(keyPath: "strokeEnd")
        animation.fromValue = 1.0
        animation.toValue = 0.0
        animation.duration = duration
        animation.timingFunction = CAMediaTimingFunction(name: .linear)
        
        CATransaction.begin()
        CATransaction.setCompletionBlock(completion)
        progressLayer.add(animation, forKey: "countdown")
        CATransaction.commit()
    }
    
    private func getPowerUpColor(_ powerUp: GameTypes.PowerUpType) -> UIColor {
        switch powerUp {
        case .slowMotion: return .blue
        case .shield: return .yellow
        case .doubleScore: return .green
        case .magneticCoins: return .purple
        }
    }
    
    private func getPowerUpSymbol(_ powerUp: GameTypes.PowerUpType) -> String {
        switch powerUp {
        case .slowMotion: return "🐌"
        case .shield: return "🛡"
        case .doubleScore: return "2x"
        case .magneticCoins: return "🧲"
        }
    }
    
    // MARK: - Pause Overlay
    
    private func addPausedOverlay() {
        let overlay = UIView()
        overlay.backgroundColor = UIColor.black.withAlphaComponent(0.7)
        overlay.accessibilityIdentifier = "pauseOverlay"
        overlay.translatesAutoresizingMaskIntoConstraints = false
        
        let pausedLabel = UILabel()
        pausedLabel.text = "GAME PAUSED"
        pausedLabel.textColor = .white
        pausedLabel.font = UIFont.boldSystemFont(ofSize: 32)
        pausedLabel.textAlignment = .center
        pausedLabel.translatesAutoresizingMaskIntoConstraints = false
        
        overlay.addSubview(pausedLabel)
        addSubview(overlay)
        
        NSLayoutConstraint.activate([
            overlay.topAnchor.constraint(equalTo: topAnchor),
            overlay.leadingAnchor.constraint(equalTo: leadingAnchor),
            overlay.trailingAnchor.constraint(equalTo: trailingAnchor),
            overlay.bottomAnchor.constraint(equalTo: bottomAnchor),
            
            pausedLabel.centerXAnchor.constraint(equalTo: overlay.centerXAnchor),
            pausedLabel.centerYAnchor.constraint(equalTo: overlay.centerYAnchor)
        ])
        
        // Fade in animation
        overlay.alpha = 0
        UIView.animate(withDuration: 0.3) {
            overlay.alpha = 1.0
        }
    }
    
    private func removePausedOverlay() {
        if let overlay = subviews.first(where: { $0.accessibilityIdentifier == "pauseOverlay" }) {
            UIView.animate(withDuration: 0.3, animations: {
                overlay.alpha = 0
            }) { _ in
                overlay.removeFromSuperview()
            }
        }
    }
}
