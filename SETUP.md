# PoseRunnerGame - Setup Instructions

## ✅ Project Status
**The project has been successfully reviewed and fixed!** 

### Build Status: ✅ **SUCCESS**
- ✅ All Swift files compile without errors
- ✅ All dependencies resolved  
- ✅ Project structure organized
- ✅ Info.plist configured correctly
- ✅ Storyboard connections working
- ⚠️ Some warnings fixed (related to Extensions.swift)

## 🚀 Quick Start

### 1. **Open in Xcode**
```bash
cd /Users/user62/Desktop/RetroFit/PoseRunnerGame
open PoseRunnerGame.xcodeproj
```

### 2. **Set Development Team (Required for Device)**
- In Xcode, select the project in the navigator
- Go to "Signing & Capabilities"
- Select your Apple Developer account under "Team"
- This is only needed for running on physical devices

### 3. **Choose Target Device**
**For Testing:**
- Use iOS Simulator (iPhone 16, iPhone 15, etc.)
- No camera needed, poses can be simulated

**For Full Experience:**
- Use physical iPhone/iPad with camera
- Camera permission will be requested on first launch

### 4. **Build and Run**
- Press `Cmd + R` or click the Play button
- Choose your target device
- App will launch and request camera permissions

## 🎮 How to Use

### First Launch
1. **Camera Permission**: Grant access when prompted
2. **Auto-Calibration**: Stand in front of camera, arms at sides
3. **Pose Detection**: Try different poses to see them detected
4. **Start Game**: Tap "Start Game" to begin playing

### Game Controls
- **Jump**: Raise both hands above your head
- **Crouch**: Lower your body/crouch down  
- **Move Left**: Step left or lean left
- **Move Right**: Step right or lean right
- **Power-ups**: Use hand gestures (clap, wave, etc.)

### Tips for Best Experience
- 🔆 **Good Lighting**: Ensure well-lit room
- 📱 **Device Position**: Place device 3-6 feet away
- 🧍 **Clear Background**: Stand against contrasting background
- 👕 **Clothing**: Wear contrasting colors to background

## 🔧 Technical Details

### Project Structure
```
PoseRunnerGame/
├── Sources/
│   ├── Core/           # Game types and utilities
│   ├── PoseDetection/  # Vision Framework integration
│   ├── Game/           # Game logic and scenes
│   └── UI/             # User interface components
├── Resources/          # Assets, storyboards, etc.
└── Info.plist        # App configuration
```

### Key Features Implemented
- ✅ **Real-time Pose Detection** using Vision Framework
- ✅ **3-Lane Endless Runner** game mechanics
- ✅ **Hair-trigger Sensitivity** for responsive controls
- ✅ **Auto-calibration** system for personalization
- ✅ **Visual Feedback** with camera overlay
- ✅ **Performance Monitoring** (debug mode)
- ✅ **Power-up System** with gesture activation
- ✅ **Combo Detection** for advanced gameplay

### System Requirements
- **iOS 14.0+** or **iPadOS 14.0+**
- **iPhone/iPad with camera** (for full experience)
- **A64 processor or newer**
- **2GB RAM minimum**

## 🐛 Troubleshooting

### Build Issues
- **Code Signing Error**: Set development team in project settings
- **Missing Dependencies**: Clean build folder (`Cmd + Shift + K`)

### Runtime Issues
- **Camera Not Working**: Check permissions in Settings > Privacy > Camera
- **Pose Detection Poor**: Improve lighting, check distance from camera
- **Low Performance**: Close other apps, restart device

### Common Problems
- **"Camera Permission Required"**: Go to Settings > Privacy & Security > Camera > PoseRunnerGame → Enable
- **"No Camera Available"**: Use physical device (simulator has no camera)
- **Poses Not Detected**: Stand 3-6 feet from camera, ensure good lighting

## 📱 Testing on Simulator vs Device

### iOS Simulator
- ✅ App launches and UI works
- ✅ Game mechanics functional
- ❌ No camera, so pose detection disabled
- ✅ Good for testing UI and basic functionality

### Physical Device  
- ✅ Full pose detection functionality
- ✅ Real-time camera feed
- ✅ Complete game experience
- ✅ Performance optimized for device

## 🎯 Next Steps

### For Development
1. **Test on Device**: Run on physical iPhone/iPad for full experience
2. **Adjust Sensitivity**: Modify thresholds in `GamePoseMapper.swift`
3. **Add Content**: Create more obstacles, power-ups, levels
4. **Polish UI**: Enhance visual effects and animations

### For Distribution
1. **Add App Icon**: Create proper app icon in Assets.xcassets
2. **Add Screenshots**: Prepare App Store screenshots
3. **Set Bundle ID**: Change from `com.example.PoseRunnerGame` to your domain
4. **Configure Signing**: Set up proper provisioning profiles

## 📚 Code Overview

### Main Classes
- **`GameViewController`**: Main view controller integrating camera and game
- **`VisionPoseDetector`**: Handles Vision Framework pose detection
- **`GamePoseMapper`**: Maps detected poses to game actions
- **`GameScene`**: SpriteKit scene managing game logic
- **`Player`**: Player character with pose-based animations

### Key Features
- **Hair-trigger sensitivity** for responsive controls
- **Automatic calibration** for personalized detection
- **Smooth filtering** to eliminate jitter
- **Performance monitoring** for optimization
- **Comprehensive logging** for debugging

---

## ✨ Ready to Play!

Your PoseRunnerGame is now fully functional! Open it in Xcode, run it on a device with a camera, and enjoy the pose-controlled gaming experience. 

The app uses Apple's Vision Framework for advanced body pose detection, providing a responsive and engaging way to control your character through body movements.

**Have fun gaming! 🎮**
