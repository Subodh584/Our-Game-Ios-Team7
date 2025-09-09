# Pose Runner Game - iOS

![iOS](https://img.shields.io/badge/iOS-14.0+-blue.svg)
![Swift](https://img.shields.io/badge/Swift-5.0-orange.svg)
![Vision Framework](https://img.shields.io/badge/Vision-Framework-green.svg)
![SpriteKit](https://img.shields.io/badge/SpriteKit-Game-red.svg)

A revolutionary iOS endless runner game that uses Apple's Vision Framework for real-time pose detection. Control your character using only your body movements - no touch controls needed!

## 🎮 Game Features

### Core Gameplay
- **3-Lane Endless Runner**: Navigate through three lanes avoiding obstacles
- **Pose-Controlled Movement**: Use your body to control the character
- **Real-Time Detection**: 30fps pose detection with 60fps smooth gameplay
- **Auto-Calibration**: Intelligent system adapts to your stance and environment
- **Hair-Trigger Responsiveness**: Instant response to pose changes

### Supported Poses
1. **Jump** - Raise both hands above head
2. **Crouch** - Lower your body position
3. **Step Left** - Step to the left side
4. **Step Right** - Step to the right side
5. **Lean Left** - Lean your body left
6. **Lean Right** - Lean your body right
7. **Wave Left Hand** - Raise and wave left hand
8. **Wave Right Hand** - Raise and wave right hand
9. **Spread Arms** - Extend both arms wide
10. **Combo Poses** - Combine multiple poses for special moves

### Visual Features
- **Dynamic Camera Feed**: Live camera overlay for pose feedback
- **Visual Pose Indicators**: Real-time feedback showing detected poses
- **Particle Effects**: Beautiful visual effects for actions and collisions
- **Modern UI Design**: Clean, responsive interface
- **Performance Monitoring**: Built-in FPS and performance tracking

## 🛠 Technical Architecture

### Framework Stack
- **Vision Framework**: Advanced computer vision for pose detection
- **SpriteKit**: High-performance 2D game engine
- **AVFoundation**: Camera capture and video processing
- **Core Animation**: Smooth UI animations and transitions

### Performance Optimizations
- **Background Processing**: Pose detection runs on dedicated background queue
- **Object Pooling**: Efficient memory management for game objects
- **Frame Rate Management**: Separate 30fps detection and 60fps rendering
- **Memory Management**: Automatic cleanup and optimization

### Code Architecture
```
Sources/
├── Core/
│   ├── GameTypes.swift      # Core game definitions
│   └── Extensions.swift     # Utility extensions
├── PoseDetection/
│   ├── VisionPoseDetector.swift    # Vision Framework integration
│   ├── GamePoseMapper.swift        # Pose-to-action mapping
│   ├── PoseCalibration.swift       # Auto-calibration system
│   └── PoseFiltering.swift         # Noise filtering
├── Game/
│   ├── GameViewController.swift    # Main game controller
│   ├── GameScene.swift            # SpriteKit game scene
│   ├── Player.swift              # Player character logic
│   └── ObstacleManager.swift     # Obstacle generation
└── UI/
    ├── CameraOverlay.swift        # Camera feed overlay
    └── GameHUD.swift             # Game interface
```

## 🚀 Getting Started

### System Requirements
- **iOS 14.0+** or **iPadOS 14.0+**
- **Device with front-facing camera** (iPhone/iPad)
- **A64 processor or newer**
- **2GB RAM minimum** (3GB+ recommended)

### Installation
1. **Clone the repository**:
   ```bash
   git clone <repository-url>
   cd PoseRunnerGame
   ```

2. **Open in Xcode**:
   ```bash
   open PoseRunnerGame.xcodeproj
   ```

3. **Build and run on device**:
   - Select your iOS device (simulator won't work - camera required)
   - Press Cmd+R to build and run
   - Grant camera permissions when prompted

### First Launch Setup
1. **Camera Permission**: Grant access to the front-facing camera
2. **Auto-Calibration**: Stand in good lighting, arms at sides
3. **Pose Testing**: Try different poses to see detection feedback
4. **Start Playing**: Begin the endless runner adventure!

## 🎯 How to Play

### Basic Controls
- **Move Left**: Step left or lean left
- **Move Right**: Step right or lean right  
- **Jump**: Raise both hands above your head
- **Crouch**: Lower your body (avoid high obstacles)

### Advanced Techniques
- **Quick Lane Changes**: Use lean gestures for faster movement
- **Power-Ups**: Use hand waves to activate special abilities
- **Combo Moves**: Combine poses for bonus points
- **Timing**: Master the rhythm of obstacle patterns

### Tips for Best Experience
- **Good Lighting**: Ensure adequate lighting for pose detection
- **Clear Background**: Stand against a contrasting background
- **Comfortable Space**: Allow room for full body movement
- **Steady Position**: Maintain consistent distance from camera

## ⚙️ Configuration

### Game Settings
```swift
// In GameTypes.swift
struct GameConfiguration {
    static let poseConfidenceThreshold: Float = 0.75
    static let detectionFrameRate: Double = 30.0
    static let gameFrameRate: Double = 60.0
    static let autoCalibrationDuration: TimeInterval = 3.0
}
```

### Performance Tuning
- **Confidence Threshold**: Adjust sensitivity vs accuracy
- **Frame Rates**: Balance performance vs responsiveness  
- **Calibration Time**: Customize auto-calibration duration
- **Visual Effects**: Toggle effects for older devices

## 🔧 Development

### Build Configuration
- **Minimum iOS Version**: 14.0
- **Swift Version**: 5.0+
- **Xcode Version**: 14.0+
- **Device Target**: iPhone/iPad (camera required)

### Testing
- **Unit Tests**: Core game logic and pose detection
- **Performance Tests**: Frame rate and memory usage
- **Device Testing**: Multiple iOS devices and orientations
- **Edge Cases**: Various lighting and pose conditions

### Contributing
1. Fork the repository
2. Create a feature branch
3. Add tests for new functionality
4. Ensure all tests pass
5. Submit a pull request

## 📱 Compatibility

### Supported Devices
- **iPhone**: 8 and newer
- **iPad**: 6th generation and newer
- **iPad Pro**: All models
- **iPad Air**: 3rd generation and newer
- **iPad Mini**: 5th generation and newer

### iOS Versions
- **iOS 14.0+**: Full feature support
- **iOS 15.0+**: Enhanced performance
- **iOS 16.0+**: Additional optimizations

## 🐛 Troubleshooting

### Common Issues

**Pose Detection Not Working**:
- Check camera permissions
- Ensure good lighting
- Stand at appropriate distance (3-6 feet)
- Try auto-calibration again

**Low Performance**:
- Close other apps
- Restart the app
- Check available storage
- Try on newer device

**Camera Feed Issues**:
- Restart the app
- Check iOS camera settings
- Ensure camera isn't being used by other apps

### Debug Information
The app includes built-in debugging tools:
- **Performance Monitor**: Real-time FPS display
- **Pose Confidence**: Live confidence scores
- **Detection Status**: Visual pose detection feedback

## 📄 License

This project is licensed under the MIT License - see the LICENSE file for details.

## 🙏 Acknowledgments

- **Apple Vision Framework**: For advanced computer vision capabilities
- **SpriteKit**: For high-performance 2D game development
- **iOS Developer Community**: For inspiration and best practices

---

**Ready to play?** Open the project in Xcode, build to your iOS device, and start your pose-controlled adventure! 🎮✨
