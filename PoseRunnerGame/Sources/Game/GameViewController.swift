import UIKit
import AVFoundation
import Vision
import SpriteKit

/// Main game view controller integrating camera, pose detection, and game scene
public class GameViewController: UIViewController {
    
    // MARK: - UI Components
    @IBOutlet weak var gameView: SKView?
    @IBOutlet weak var skView: SKView? // Alternative outlet name for storyboard compatibility
    @IBOutlet weak var cameraPreview: UIView?
    @IBOutlet weak var calibrationOverlay: UIView?
    @IBOutlet weak var calibrationLabel: UILabel?
    @IBOutlet weak var calibrationProgressView: UIProgressView?
    @IBOutlet weak var frameIndicator: UIView?
    @IBOutlet weak var poseStatusLabel: UILabel?
    @IBOutlet weak var startButton: UIButton?
    @IBOutlet weak var cameraButton: UIButton?
    
    // MARK: - Pose Overlay Components
    private var poseOverlayView: UIView?
    private var jointViews: [UIView] = []
    
    // MARK: - Core Components
    private var gameScene: GameScene!
    private var visionDetector: VisionPoseDetector!
    private var poseMapper: GamePoseMapper!
    private var poseFilter: PoseFiltering!
    private var calibration: PoseCalibration!
    
    // MARK: - Camera Components
    private var captureSession: AVCaptureSession?
    private var videoOutput: AVCaptureVideoDataOutput!
    private var previewLayer: AVCaptureVideoPreviewLayer!
    private let cameraQueue = DispatchQueue(label: "camera.queue", qos: .userInitiated)
    
    // MARK: - Game State
    private var isGameActive = false
    private var isCalibrationMode = false
    private var isCameraPreviewMode = false
    private var gameTimer: GameTimer!
    
    // MARK: - Computed Properties
    private var activeGameView: SKView {
        // Return the first available view, or create a fallback if both are nil
        if let gameView = gameView {
            return gameView
        } else if let skView = skView {
            return skView
        } else {
            // Create a fallback SKView if outlets are not connected
            let fallbackView = SKView(frame: view.bounds)
            view.addSubview(fallbackView)
            return fallbackView
        }
    }
    
    // MARK: - Performance Monitoring
    private var performanceMonitor = PerformanceMonitor()
    private var lastFrameTime: CFTimeInterval = 0
    
    // MARK: - View Lifecycle
    public override func viewDidLoad() {
        super.viewDidLoad()
        setupComponents()
        setupUI()
        requestCameraPermission()
        
        GameLogger.log("GameViewController loaded")
    }
    
    public override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        
        // Only start camera if in preview mode or calibration mode
        if isCameraPreviewMode || isCalibrationMode {
            startCameraSession()
        }
    }
    
    public override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        stopCameraSession()
    }
    
    public override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        
        // Update preview layer frame
        if let cameraPreview = cameraPreview {
            previewLayer?.frame = cameraPreview.bounds
        }
        
        // Update frame indicator position
        updateFrameIndicatorLayout()
    }
    
    // MARK: - Setup Methods
    private func setupComponents() {
        // Initialize core components
        visionDetector = VisionPoseDetector()
        poseMapper = GamePoseMapper()
        poseFilter = PoseFiltering()
        calibration = PoseCalibration()
        gameTimer = GameTimer()
        
        // Setup component relationships
        setupComponentCallbacks()
        
        // Optimize for current device
        visionDetector.optimizeForDevice()
    }
    
    private func setupComponentCallbacks() {
        // Calibration callbacks
        calibration.onCalibrationUpdate = { [weak self] message, progress in
            DispatchQueue.main.async {
                self?.updateCalibrationUI(message: message, progress: progress)
            }
        }
        
        calibration.onCalibrationComplete = { [weak self] calibrationData in
            DispatchQueue.main.async {
                self?.completeCalibration(with: calibrationData)
            }
        }
        
        // Pose detection error handling
        visionDetector.onError = { [weak self] error in
            DispatchQueue.main.async {
                self?.handlePoseDetectionError(error)
            }
        }
    }
    
    private func setupUI() {
        // Configure game view
        setupGameView()
        
        // Configure UI elements
        setupUIElements()
        
        // Setup frame indicator
        setupFrameIndicator()
        
        // Load any saved calibration
        loadSavedCalibration()
    }
    
    private func setupGameView() {
        // Debug logging to understand outlet state
        GameLogger.log("Setting up game view - gameView: \(gameView != nil ? "connected" : "nil"), skView: \(skView != nil ? "connected" : "nil")")
        
        // Ensure we have a valid game view before proceeding
        let gameViewToUse = activeGameView
        
        gameViewToUse.showsFPS = false
        gameViewToUse.showsNodeCount = false
        gameViewToUse.showsPhysics = false
        
        // Create and present game scene
        gameScene = GameScene()
        gameScene.size = gameViewToUse.bounds.size
        gameScene.scaleMode = .aspectFill
        
        gameViewToUse.presentScene(gameScene)
        gameViewToUse.ignoresSiblingOrder = true
        
        #if DEBUG
        gameViewToUse.showsFPS = true
        gameViewToUse.showsNodeCount = true
        #endif
    }
    
    private func setupUIElements() {
        // Configure calibration overlay
        calibrationOverlay?.isHidden = true
        calibrationOverlay?.backgroundColor = UIColor.black.withAlphaComponent(0.8)
        calibrationOverlay?.layer.cornerRadius = 10
        
        // Configure labels
        calibrationLabel?.textColor = .white
        calibrationLabel?.textAlignment = .center
        calibrationLabel?.numberOfLines = 0
        
        poseStatusLabel?.textColor = .white
        poseStatusLabel?.textAlignment = .center
        poseStatusLabel?.backgroundColor = UIColor.black.withAlphaComponent(0.7)
        poseStatusLabel?.layer.cornerRadius = 5
        
        // Configure start button
        startButton?.backgroundColor = .systemBlue
        startButton?.setTitleColor(.white, for: .normal)
        startButton?.layer.cornerRadius = 8
        startButton?.addTarget(self, action: #selector(startButtonTapped), for: .touchUpInside)
        
        // Configure camera button
        cameraButton?.backgroundColor = .systemGreen
        cameraButton?.setTitleColor(.white, for: .normal)
        cameraButton?.layer.cornerRadius = 8
        cameraButton?.addTarget(self, action: #selector(cameraButtonTapped), for: .touchUpInside)
        
        // Create missing UI elements if outlets are not connected
        createMissingUIElements()
    }
    
    private func createMissingUIElements() {
        // Create camera preview if missing
        if cameraPreview == nil {
            let preview = UIView()
            preview.backgroundColor = .black
            preview.translatesAutoresizingMaskIntoConstraints = false
            view.addSubview(preview)
            cameraPreview = preview
            
            // Position behind the game view
            NSLayoutConstraint.activate([
                preview.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
                preview.leadingAnchor.constraint(equalTo: view.leadingAnchor),
                preview.trailingAnchor.constraint(equalTo: view.trailingAnchor),
                preview.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor)
            ])
            
            if let gameView = activeGameView as UIView? {
                view.bringSubviewToFront(gameView)
            }
        }
        
        // Create calibration overlay if missing
        if calibrationOverlay == nil {
            let overlay = UIView()
            overlay.isHidden = true
            overlay.backgroundColor = UIColor.black.withAlphaComponent(0.8)
            overlay.layer.cornerRadius = 10
            overlay.translatesAutoresizingMaskIntoConstraints = false
            view.addSubview(overlay)
            calibrationOverlay = overlay
            
            NSLayoutConstraint.activate([
                overlay.centerXAnchor.constraint(equalTo: view.centerXAnchor),
                overlay.centerYAnchor.constraint(equalTo: view.centerYAnchor),
                overlay.widthAnchor.constraint(equalTo: view.widthAnchor, multiplier: 0.8),
                overlay.heightAnchor.constraint(equalToConstant: 200)
            ])
        }
        
        // Create calibration label if missing
        if calibrationLabel == nil {
            let label = UILabel()
            label.textColor = .white
            label.textAlignment = .center
            label.numberOfLines = 0
            label.text = "Calibrating..."
            label.translatesAutoresizingMaskIntoConstraints = false
            
            if let overlay = calibrationOverlay {
                overlay.addSubview(label)
                calibrationLabel = label
                
                NSLayoutConstraint.activate([
                    label.centerXAnchor.constraint(equalTo: overlay.centerXAnchor),
                    label.centerYAnchor.constraint(equalTo: overlay.centerYAnchor),
                    label.leadingAnchor.constraint(equalTo: overlay.leadingAnchor, constant: 20),
                    label.trailingAnchor.constraint(equalTo: overlay.trailingAnchor, constant: -20)
                ])
            }
        }
        
        // Create progress view if missing
        if calibrationProgressView == nil {
            let progress = UIProgressView(progressViewStyle: .default)
            progress.translatesAutoresizingMaskIntoConstraints = false
            
            if let overlay = calibrationOverlay {
                overlay.addSubview(progress)
                calibrationProgressView = progress
                
                NSLayoutConstraint.activate([
                    progress.centerXAnchor.constraint(equalTo: overlay.centerXAnchor),
                    progress.topAnchor.constraint(equalTo: overlay.centerYAnchor, constant: 40),
                    progress.leadingAnchor.constraint(equalTo: overlay.leadingAnchor, constant: 20),
                    progress.trailingAnchor.constraint(equalTo: overlay.trailingAnchor, constant: -20)
                ])
            }
        }
        
        // Create frame indicator if missing
        if frameIndicator == nil {
            let indicator = UIView()
            indicator.backgroundColor = .green
            indicator.layer.borderWidth = 2
            indicator.layer.borderColor = UIColor.green.cgColor
            indicator.layer.cornerRadius = 5
            indicator.translatesAutoresizingMaskIntoConstraints = false
            view.addSubview(indicator)
            frameIndicator = indicator
            
            NSLayoutConstraint.activate([
                indicator.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 10),
                indicator.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 10),
                indicator.widthAnchor.constraint(equalToConstant: 20),
                indicator.heightAnchor.constraint(equalToConstant: 20)
            ])
        }
        
        // Create pose status label if missing
        if poseStatusLabel == nil {
            let label = UILabel()
            label.textColor = .white
            label.textAlignment = .center
            label.backgroundColor = UIColor.black.withAlphaComponent(0.7)
            label.layer.cornerRadius = 5
            label.text = "Ready"
            label.translatesAutoresizingMaskIntoConstraints = false
            view.addSubview(label)
            poseStatusLabel = label
            
            NSLayoutConstraint.activate([
                label.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 10),
                label.centerXAnchor.constraint(equalTo: view.centerXAnchor),
                label.widthAnchor.constraint(equalToConstant: 120),
                label.heightAnchor.constraint(equalToConstant: 30)
            ])
        }
        
        // Create start button if missing
        if startButton == nil {
            let button = UIButton(type: .system)
            button.backgroundColor = .systemBlue
            button.setTitleColor(.white, for: .normal)
            button.layer.cornerRadius = 8
            button.setTitle("Start Game", for: .normal)
            button.translatesAutoresizingMaskIntoConstraints = false
            button.addTarget(self, action: #selector(startButtonTapped), for: .touchUpInside)
            view.addSubview(button)
            startButton = button
            
            NSLayoutConstraint.activate([
                button.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -80),
                button.centerXAnchor.constraint(equalTo: view.centerXAnchor),
                button.widthAnchor.constraint(equalToConstant: 200),
                button.heightAnchor.constraint(equalToConstant: 50)
            ])
        }
        
        // Create camera button if missing
        if cameraButton == nil {
            let button = UIButton(type: .system)
            button.backgroundColor = .systemGreen
            button.setTitleColor(.white, for: .normal)
            button.layer.cornerRadius = 8
            button.setTitle("Open Camera", for: .normal)
            button.translatesAutoresizingMaskIntoConstraints = false
            button.addTarget(self, action: #selector(cameraButtonTapped), for: .touchUpInside)
            view.addSubview(button)
            cameraButton = button
            
            NSLayoutConstraint.activate([
                button.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -20),
                button.centerXAnchor.constraint(equalTo: view.centerXAnchor),
                button.widthAnchor.constraint(equalToConstant: 200),
                button.heightAnchor.constraint(equalToConstant: 50)
            ])
        }
        
        // Create pose overlay view
        if poseOverlayView == nil {
            let overlay = UIView()
            overlay.backgroundColor = .clear
            overlay.isUserInteractionEnabled = false
            overlay.translatesAutoresizingMaskIntoConstraints = false
            overlay.isHidden = true
            view.addSubview(overlay)
            poseOverlayView = overlay
            
            // Match camera preview bounds
            if let cameraPreview = cameraPreview {
                NSLayoutConstraint.activate([
                    overlay.topAnchor.constraint(equalTo: cameraPreview.topAnchor),
                    overlay.leadingAnchor.constraint(equalTo: cameraPreview.leadingAnchor),
                    overlay.trailingAnchor.constraint(equalTo: cameraPreview.trailingAnchor),
                    overlay.bottomAnchor.constraint(equalTo: cameraPreview.bottomAnchor)
                ])
            }
        }
    }
    
    private func setupFrameIndicator() {
        guard let frameIndicator = frameIndicator else { return }
        frameIndicator.layer.cornerRadius = frameIndicator.frame.width / 2
        frameIndicator.backgroundColor = .red
        
        // Add border for better visibility
        frameIndicator.layer.borderWidth = 2
        frameIndicator.layer.borderColor = UIColor.white.cgColor
    }
    
    // MARK: - Camera Setup
    private func requestCameraPermission() {
        // Check current permission status first
        let authStatus = AVCaptureDevice.authorizationStatus(for: .video)
        
        switch authStatus {
        case .authorized:
            GameLogger.log("Camera permission already granted", level: .debug)
            setupCamera()
        case .notDetermined:
            GameLogger.log("Requesting camera permission", level: .debug)
            AVCaptureDevice.requestAccess(for: .video) { [weak self] granted in
                DispatchQueue.main.async {
                    if granted {
                        GameLogger.log("Camera permission granted", level: .debug)
                        self?.setupCamera()
                    } else {
                        GameLogger.log("Camera permission denied", level: .warning)
                        self?.showCameraPermissionAlert()
                    }
                }
            }
        case .denied, .restricted:
            GameLogger.log("Camera permission denied or restricted", level: .warning)
            showCameraPermissionAlert()
        @unknown default:
            GameLogger.log("Unknown camera permission status", level: .error)
            showCameraPermissionAlert()
        }
    }
    
    private func setupCamera() {
        // Log device information for debugging
        #if targetEnvironment(simulator)
        GameLogger.log("Running on iOS Simulator - camera functionality is not available", level: .warning)
        showSimulatorCameraAlert()
        return
        #else
        GameLogger.log("Running on physical device", level: .debug)
        #endif
        
        captureSession = AVCaptureSession()
        captureSession?.sessionPreset = .high
        
        // First check if front camera is available
        guard let camera = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .front) else {
            GameLogger.log("Front camera not available", level: .error)
            
            // Try back camera as fallback
            if let backCamera = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back) {
                GameLogger.log("Using back camera as fallback", level: .warning)
                setupCameraWithDevice(backCamera)
                return
            } else {
                GameLogger.log("No cameras available", level: .error)
                showCameraSetupError()
                return
            }
        }
        
        setupCameraWithDevice(camera)
    }
    
    private func setupCameraWithDevice(_ camera: AVCaptureDevice) {
        guard let session = captureSession else {
            GameLogger.log("Capture session is nil", level: .error)
            showCameraSetupError()
            return
        }
        
        // Create input from camera
        do {
            let input = try AVCaptureDeviceInput(device: camera)
            
            if session.canAddInput(input) {
                session.addInput(input)
                GameLogger.log("Camera input added successfully", level: .debug)
            } else {
                GameLogger.log("Cannot add camera input to session", level: .error)
                showCameraSetupError()
                return
            }
        } catch {
            GameLogger.log("Failed to create camera input: \(error)", level: .error)
            showCameraSetupError()
            return
        }
        
        // Configure camera for optimal pose detection
        configureCameraForPoseDetection(camera)
        
        // Setup video output
        videoOutput = AVCaptureVideoDataOutput()
        videoOutput.setSampleBufferDelegate(self, queue: cameraQueue)
        videoOutput.videoSettings = [
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA
        ]
        
        if session.canAddOutput(videoOutput) {
            session.addOutput(videoOutput)
            GameLogger.log("Video output added successfully", level: .debug)
        } else {
            GameLogger.log("Cannot add video output to session", level: .error)
            showCameraSetupError()
            return
        }
        
        // Setup preview layer
        setupPreviewLayer()
        
        GameLogger.log("Camera setup completed successfully")
        
        // Don't auto-start camera session - let user control when to open camera
    }
    
    private func configureCameraForPoseDetection(_ camera: AVCaptureDevice) {
        do {
            try camera.lockForConfiguration()
            
            // Set frame rate for optimal pose detection
            if camera.activeFormat.videoSupportedFrameRateRanges.contains(where: { $0.maxFrameRate >= 30 }) {
                camera.activeVideoMinFrameDuration = CMTime(value: 1, timescale: 30)
                camera.activeVideoMaxFrameDuration = CMTime(value: 1, timescale: 30)
            }
            
            // Enable auto exposure and focus
            if camera.isExposureModeSupported(.continuousAutoExposure) {
                camera.exposureMode = .continuousAutoExposure
            }
            
            if camera.isFocusModeSupported(.continuousAutoFocus) {
                camera.focusMode = .continuousAutoFocus
            }
            
            camera.unlockForConfiguration()
        } catch {
            GameLogger.log("Camera configuration error: \(error)", level: .error)
        }
    }
    
    private func setupPreviewLayer() {
        guard let session = captureSession else {
            GameLogger.log("Cannot setup preview layer: captureSession is nil", level: .error)
            return
        }
        
        previewLayer = AVCaptureVideoPreviewLayer(session: session)
        previewLayer.videoGravity = .resizeAspectFill
        previewLayer.frame = cameraPreview?.bounds ?? view.bounds
        
        cameraPreview?.layer.addSublayer(previewLayer)
    }
    
    private func startCameraSession() {
        guard let captureSession = captureSession else {
            GameLogger.log("Camera session not initialized yet")
            return
        }
        guard !captureSession.isRunning else { return }
        
        cameraQueue.async { [weak self] in
            self?.captureSession?.startRunning()
        }
        
        GameLogger.log("Camera session started")
    }
    
    private func stopCameraSession() {
        guard let captureSession = captureSession else {
            GameLogger.log("Camera session not initialized")
            return
        }
        guard captureSession.isRunning else { return }
        
        cameraQueue.async { [weak self] in
            self?.captureSession?.stopRunning()
        }
        
        GameLogger.log("Camera session stopped")
    }
    
    // MARK: - Calibration
    private func loadSavedCalibration() {
        if let savedCalibration = calibration.loadSavedCalibration() {
            poseMapper.setCalibration(savedCalibration)
            GameLogger.log("Loaded saved calibration")
        } else {
            // No saved calibration, will need to calibrate
            GameLogger.log("No saved calibration found")
        }
    }
    
    private func startCalibration() {
        isCalibrationMode = true
        calibrationOverlay?.isHidden = false
        startButton?.isHidden = true
        
        calibration.startCalibration()
        GameLogger.log("Calibration started")
    }
    
    private func updateCalibrationUI(message: String, progress: Float) {
        calibrationLabel?.text = message
        calibrationProgressView?.progress = progress
    }
    
    private func completeCalibration(with data: CalibrationData) {
        poseMapper.setCalibration(data)
        
        isCalibrationMode = false
        calibrationOverlay?.isHidden = true
        startButton?.isHidden = false
        
        showCalibrationCompleteMessage()
        GameLogger.log("Calibration completed")
    }
    
    private func showCalibrationCompleteMessage() {
        let alert = UIAlertController(
            title: "Calibration Complete",
            message: "Your pose detection has been personalized. You can now start playing!",
            preferredStyle: .alert
        )
        
        alert.addAction(UIAlertAction(title: "Start Game", style: .default) { [weak self] _ in
            self?.startGame()
        })
        
        present(alert, animated: true)
    }
    
    // MARK: - Game Control
    @IBAction func startButtonTapped(_ sender: UIButton) {
        if !poseMapper.isCalibrationComplete {
            startCalibration()
        } else {
            startGame()
        }
    }
    
    @IBAction func cameraButtonTapped(_ sender: UIButton) {
        #if targetEnvironment(simulator)
        showSimulatorCameraAlert()
        return
        #endif
        
        if isCameraPreviewMode {
            stopCameraPreview()
        } else {
            startCameraPreview()
        }
    }
    
    private func startGame() {
        guard !isGameActive else { return }
        
        isGameActive = true
        startButton?.isHidden = true
        
        gameScene.startGame()
        gameTimer.start()
        
        GameLogger.log("Game started")
    }
    
    private func pauseGame() {
        guard isGameActive else { return }
        
        gameScene.pauseGame()
        gameTimer.pause()
        
        GameLogger.log("Game paused")
    }
    
    private func resumeGame() {
        guard isGameActive else { return }
        
        gameScene.resumeGame()
        gameTimer.resume()
        
        GameLogger.log("Game resumed")
    }
    
    private func endGame() {
        isGameActive = false
        startButton?.isHidden = false
        
        gameScene.endGame()
        gameTimer.reset()
        
        GameLogger.log("Game ended")
    }
    
    // MARK: - Camera Preview Control
    private func startCameraPreview() {
        isCameraPreviewMode = true
        
        // Update UI
        cameraButton?.setTitle("Stop Camera", for: .normal)
        cameraButton?.backgroundColor = .systemRed
        startButton?.isHidden = true
        
        // Show camera preview and pose overlay
        cameraPreview?.isHidden = false
        poseOverlayView?.isHidden = false
        
        // Start camera if not already running
        if captureSession?.isRunning != true {
            startCameraSession()
        }
        
        // Hide game view to show camera clearly
        activeGameView.alpha = 0.3
        
        GameLogger.log("Camera preview started")
    }
    
    private func stopCameraPreview() {
        isCameraPreviewMode = false
        
        // Update UI
        cameraButton?.setTitle("Open Camera", for: .normal)
        cameraButton?.backgroundColor = .systemGreen
        startButton?.isHidden = false
        
        // Hide camera preview and pose overlay
        cameraPreview?.isHidden = true
        poseOverlayView?.isHidden = true
        
        // Show game view normally
        activeGameView.alpha = 1.0
        
        // Stop camera session
        stopCameraSession()
        
        // Clear pose visualization
        clearPoseVisualization()
        
        GameLogger.log("Camera preview stopped")
    }
    
    // MARK: - Pose Processing
    private func processPoseDetection(joints: BodyJoints, confidence: Float) {
        guard isGameActive || isCalibrationMode || isCameraPreviewMode else { return }
        
        if isCalibrationMode {
            calibration.processCalibrationFrame(joints: joints, confidence: confidence)
            return
        }
        
        // Map pose to game action
        let detectedPose = poseMapper.mapPose(from: joints, confidence: confidence)
        
        // Apply filtering for smooth transitions
        let filteredPose = poseFilter.filterPose(detectedPose, joints: joints, confidence: confidence)
        
        // Update game scene only if game is active
        DispatchQueue.main.async { [weak self] in
            if self?.isGameActive == true {
                self?.gameScene.currentPose = filteredPose
            }
            self?.updatePoseStatusUI(pose: filteredPose, confidence: confidence)
            
            // Show pose visualization in camera preview mode
            if self?.isCameraPreviewMode == true {
                self?.visualizePose(joints: joints, confidence: confidence)
            }
        }
    }
    
    // MARK: - Pose Visualization
    private func visualizePose(joints: BodyJoints, confidence: Float) {
        guard let overlayView = poseOverlayView else { return }
        
        // Clear previous joint visualizations
        clearPoseVisualization()
        
        // Only show joints if confidence is high enough
        guard confidence > 0.5 else { return }
        
        // Add joints that are available
        let jointData: [(point: CGPoint?, name: String)] = [
            (joints.nose, "nose"),
            (joints.leftShoulder, "leftShoulder"),
            (joints.rightShoulder, "rightShoulder"),
            (joints.leftElbow, "leftElbow"),
            (joints.rightElbow, "rightElbow"),
            (joints.leftWrist, "leftWrist"),
            (joints.rightWrist, "rightWrist"),
            (joints.leftHip, "leftHip"),
            (joints.rightHip, "rightHip"),
            (joints.leftKnee, "leftKnee"),
            (joints.rightKnee, "rightKnee"),
            (joints.leftAnkle, "leftAnkle"),
            (joints.rightAnkle, "rightAnkle")
        ]
        
        for (point, _) in jointData {
            if let point = point {
                let jointView = createJointView(for: point, in: overlayView)
                jointViews.append(jointView)
                overlayView.addSubview(jointView)
            }
        }
    }
    
    private func createJointView(for point: CGPoint, in overlayView: UIView) -> UIView {
        let jointView = UIView()
        jointView.backgroundColor = .systemBlue
        jointView.layer.cornerRadius = 6
        jointView.layer.borderWidth = 2
        jointView.layer.borderColor = UIColor.white.cgColor
        
        // Convert normalized coordinates to view coordinates
        let x = point.x * overlayView.bounds.width
        let y = point.y * overlayView.bounds.height
        
        jointView.frame = CGRect(x: x - 6, y: y - 6, width: 12, height: 12)
        
        // Set color based on position (just for visual distinction)
        if y < overlayView.bounds.height * 0.3 {
            jointView.backgroundColor = .systemGreen // Head/neck area
        } else if y < overlayView.bounds.height * 0.7 {
            jointView.backgroundColor = .systemBlue // Torso area
        } else {
            jointView.backgroundColor = .systemYellow // Legs area
        }
        
        return jointView
    }
    
    private func clearPoseVisualization() {
        for jointView in jointViews {
            jointView.removeFromSuperview()
        }
        jointViews.removeAll()
    }
    
    private func updatePoseStatusUI(pose: GameTypes.GamePose, confidence: Float) {
        poseStatusLabel?.text = "\(pose.displayName) (\(String(format: "%.1f%%", confidence * 100)))"
        
        // Color code based on confidence
        if confidence > 0.8 {
            poseStatusLabel?.textColor = .green
        } else if confidence > 0.6 {
            poseStatusLabel?.textColor = .yellow
        } else {
            poseStatusLabel?.textColor = .orange
        }
    }
    
    private func updateFrameStatus(inFrame: Bool) {
        DispatchQueue.main.async { [weak self] in
            self?.frameIndicator?.backgroundColor = inFrame ? .green : .red
            self?.gameScene.isPlayerInFrame = inFrame
        }
    }
    
    private func updateFrameIndicatorLayout() {
        // Position frame indicator in a visible corner
        guard let frameIndicator = frameIndicator else { return }
        frameIndicator.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            frameIndicator.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 20),
            frameIndicator.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20),
            frameIndicator.widthAnchor.constraint(equalToConstant: 20),
            frameIndicator.heightAnchor.constraint(equalToConstant: 20)
        ])
    }
    
    // MARK: - Error Handling
    private func showCameraPermissionAlert() {
        let alert = UIAlertController(
            title: "Camera Permission Required",
            message: "This game requires camera access for pose detection. Please enable camera access in Settings.",
            preferredStyle: .alert
        )
        
        alert.addAction(UIAlertAction(title: "Settings", style: .default) { _ in
            if let settingsURL = URL(string: UIApplication.openSettingsURLString) {
                UIApplication.shared.open(settingsURL)
            }
        })
        
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        
        present(alert, animated: true)
    }
    
    private func showCameraSetupError() {
        let alert = UIAlertController(
            title: "Camera Setup Error",
            message: "Unable to setup camera for pose detection. Please check:\n\n• Camera permissions are enabled\n• Your device has a front camera\n• No other apps are using the camera",
            preferredStyle: .alert
        )
        
        alert.addAction(UIAlertAction(title: "Settings", style: .default) { _ in
            if let settingsURL = URL(string: UIApplication.openSettingsURLString) {
                UIApplication.shared.open(settingsURL)
            }
        })
        
        alert.addAction(UIAlertAction(title: "OK", style: .cancel))
        
        present(alert, animated: true)
    }
    
    private func showSimulatorCameraAlert() {
        let alert = UIAlertController(
            title: "Camera Not Available",
            message: "Camera functionality is not available in the iOS Simulator. To test the camera features, please run the app on a physical device.",
            preferredStyle: .alert
        )
        
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        
        present(alert, animated: true)
    }
    
    private func handlePoseDetectionError(_ error: Error) {
        GameLogger.log("Pose detection error: \(error)", level: .error)
        
        // Show user-friendly error message
        let alert = UIAlertController(
            title: "Pose Detection Error",
            message: "There was an issue with pose detection. Please try restarting the game.",
            preferredStyle: .alert
        )
        
        alert.addAction(UIAlertAction(title: "Restart", style: .default) { [weak self] _ in
            self?.restartGame()
        })
        
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        
        present(alert, animated: true)
    }
    
    private func restartGame() {
        endGame()
        visionDetector.reset()
        poseMapper.reset()
        poseFilter.reset()
        
        // Restart camera if needed
        if let session = captureSession, !session.isRunning {
            startCameraSession()
        }
    }
    
    // MARK: - Memory Management
    deinit {
        stopCameraSession()
        GameLogger.log("GameViewController deallocated")
    }
}

// MARK: - AVCaptureVideoDataOutputSampleBufferDelegate
extension GameViewController: AVCaptureVideoDataOutputSampleBufferDelegate {
    
    public func captureOutput(_ output: AVCaptureOutput, 
                             didOutput sampleBuffer: CMSampleBuffer, 
                             from connection: AVCaptureConnection) {
        
        // Performance monitoring
        performanceMonitor.frameDidStart()
        
        guard let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else {
            return
        }
        
        // Process frame for pose detection
        visionDetector.processFrame(pixelBuffer)
        
        // Update frame status based on detection
        let inFrame = visionDetector.isPersonInFrame
        updateFrameStatus(inFrame: inFrame)
        
        // Process detected pose if person is in frame
        if inFrame {
            let joints = visionDetector.bodyJoints
            let confidence = visionDetector.detectionConfidence
            processPoseDetection(joints: joints, confidence: confidence)
        }
        
        performanceMonitor.frameDidEnd()
        
        // Update performance metrics periodically
        let currentTime = CACurrentMediaTime()
        if currentTime - lastFrameTime > 1.0 {
            updatePerformanceMetrics()
            lastFrameTime = currentTime
        }
    }
    
    private func updatePerformanceMetrics() {
        #if DEBUG
        let fps = performanceMonitor.fps
        GameLogger.log("Camera FPS: \(String(format: "%.1f", fps))", level: .debug)
        #endif
    }
}

// MARK: - Interface Builder Support
extension GameViewController {
    
    /// Setup storyboard connections programmatically if needed
    private func setupStoryboardConnections() {
        // This would be used if creating the UI programmatically
        // instead of using Interface Builder
    }
}
