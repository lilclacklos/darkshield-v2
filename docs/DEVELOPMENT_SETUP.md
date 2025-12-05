# DarkShield Flutter Client - Development Setup Guide

## Prerequisites

### System Requirements
- **macOS**: 10.14+
- **Windows**: Windows 10+
- **Linux**: Ubuntu 20.04+ (or equivalent)

### Required Software
- Git
- Flutter SDK (stable channel)
- Dart SDK (included with Flutter)
- IDE: Android Studio, VS Code, or IntelliJ IDEA

## Step-by-Step Setup

### 1. Install Flutter

#### macOS
```bash
# Download Flutter
git clone https://github.com/flutter/flutter.git -b stable

# Add to PATH
export PATH="$HOME/flutter/bin:$PATH"

# Verify installation
flutter doctor
```

#### Windows (PowerShell)
```powershell
# Clone Flutter repository
git clone https://github.com/flutter/flutter.git -b stable

# Add to PATH (permanently via Settings)
# Or use in current session:
$env:Path += ";$PWD\flutter\bin"

# Verify
flutter doctor
```

#### Linux
```bash
# Install dependencies
sudo apt-get update
sudo apt-get install git curl xz-utils zip libglu1-mesa

# Clone Flutter
git clone https://github.com/flutter/flutter.git -b stable

# Add to PATH
export PATH="$HOME/flutter/bin:$PATH"

# Verify
flutter doctor
```

### 2. Platform-Specific Setup

#### iOS Development (macOS only)
```bash
# Install dependencies
sudo softwareupdate -i -a

# Accept Xcode license
sudo xcode-select --switch /Applications/Xcode.app/Contents/Developer
sudo xcodebuild -runFirstLaunch

# Verify
flutter doctor -v
```

#### Android Development
```bash
# Install Android Studio
# From: https://developer.android.com/studio

# Accept Android licenses
flutter doctor --android-licenses

# Verify
flutter doctor -v
```

#### macOS Desktop Development
```bash
# Enable macOS support
flutter config --enable-macos-desktop

# Verify
flutter doctor -v
```

#### Windows Desktop Development
```powershell
# Enable Windows support
flutter config --enable-windows-desktop

# Verify
flutter doctor -v
```

#### Linux Desktop Development
```bash
# Install dependencies
sudo apt-get install build-essential cmake ninja-build

# Enable Linux support
flutter config --enable-linux-desktop

# Verify
flutter doctor -v
```

#### Web Development (All Platforms)
```bash
# Enable web support
flutter config --enable-web

# Verify
flutter doctor -v
```

### 3. Clone DarkShield Repository

```bash
# Clone the repository
git clone https://github.com/darkshield/client.git darkshield_client
cd darkshield_client

# Ensure you're on the development branch
git checkout develop
```

### 4. Project Setup

```bash
# Get Flutter dependencies
flutter pub get

# Generate code (if needed)
flutter pub run build_runner build
```

### 5. IDE Setup

#### Android Studio
1. Open Android Studio
2. Select "Open an existing Android Studio project"
3. Navigate to `android/` folder
4. Select Flutter plugin in preferences
5. Configure Flutter SDK path

#### VS Code
1. Install Flutter extension (DartCode)
2. Install Dart extension
3. Set Flutter SDK path in settings

#### IntelliJ IDEA
1. Install Flutter plugin
2. Install Dart plugin
3. Set Flutter SDK path in Settings > Languages & Frameworks > Flutter

## Verifying Setup

### Run Flutter Doctor
```bash
flutter doctor -v
```

Expected output should show:
- ✓ Flutter version
- ✓ Dart version
- ✓ Android toolchain (if developing for Android)
- ✓ iOS toolchain (if developing on macOS)
- ✓ Chrome/web support
- ✓ No issues!

### Run Sample Tests
```bash
flutter test
```

## Running the App

### First Time Setup
```bash
# Install dependencies
flutter pub get

# Run app (uses connected device or emulator)
flutter run
```

### Running on Specific Device
```bash
# List available devices
flutter devices

# Run on specific device
flutter run -d <device_id>
```

### Platform-Specific Commands

**Android Emulator**:
```bash
# Launch emulator
emulator -avd <emulator_name> &

# Run app
flutter run
```

**iOS Simulator** (macOS only):
```bash
# Launch simulator
open -a Simulator

# Run app
flutter run -d ios
```

**macOS App**:
```bash
flutter run -d macos
```

**Windows App**:
```powershell
flutter run -d windows
```

**Linux App**:
```bash
flutter run -d linux
```

**Web (Chrome)**:
```bash
flutter run -d chrome
```

## Development Workflow

### Hot Reload During Development
```bash
flutter run
# In the terminal, press 'r' for hot reload
# Press 'R' for full restart
```

### Running Tests
```bash
# Run all tests
flutter test

# Run specific test file
flutter test test/widget_test.dart

# Run with coverage
flutter test --coverage
```

### Code Analysis
```bash
# Run analyzer
flutter analyze

# Format code
dart format lib test

# Check formatting without changes
dart format --set-exit-if-changed lib test
```

### Clean Build
```bash
flutter clean
flutter pub get
flutter run
```

## Troubleshooting

### Common Issues and Solutions

#### Flutter SDK Not Found
```bash
# Verify Flutter installation
which flutter

# Update Flutter
flutter upgrade

# Verify again
flutter doctor
```

#### Pod Install Errors (iOS)
```bash
cd ios
rm -rf Pods Podfile.lock
pod install
cd ..
flutter run -d ios
```

#### Gradle Build Errors (Android)
```bash
cd android
./gradlew clean
cd ..
flutter clean
flutter pub get
flutter run
```

#### Device Not Found
```bash
# List devices
flutter devices

# Kill all emulators/simulators
killall "Android Emulator"  # macOS
lsof -ti:5555 | xargs kill -9  # Kill adb daemon

# Reconnect device
adb reconnect
```

#### Certificate Issues (iOS)
```bash
# Update provisioning profiles
# In Xcode: Preferences > Accounts > Download Manual Profiles

# Or use flutter's setup
flutter config --no-analytics
```

#### Package Version Conflicts
```bash
# Clean and update dependencies
flutter clean
rm pubspec.lock
flutter pub get
```

## Using Build Runner

### Generate Code
```bash
# One-time generation
flutter pub run build_runner build

# Watch for changes (auto-regenerate)
flutter pub run build_runner watch
```

### Common Build Runner Issues
```bash
# If build_runner fails
flutter clean
flutter pub get
flutter pub run build_runner build --delete-conflicting-outputs
```

## IDE Extensions/Plugins

### Android Studio / IntelliJ
- Flutter
- Dart
- Dart Data Class Generator (optional)

### VS Code
- Flutter (DartCode)
- Dart
- Material Icon Theme
- Error Lens (optional)

## Git Setup

### Pre-commit Hooks
```bash
# Install pre-commit hooks (TODO)
# Automatically run flutter analyze and test
```

### Recommended Git Config
```bash
# Set user
git config user.name "Your Name"
git config user.email "your.email@example.com"

# Set default branch to main
git config --global init.defaultBranch main
```

## Performance Profiling

### Build Time Optimization
```bash
# Analyze build time
flutter build apk --debug --verbose

# Use split-debug-info
flutter build apk --debug --split-debug-info=symbols
```

### Runtime Profiling
```bash
# Open DevTools
flutter pub global activate devtools
devtools

# Or use in-app profiler
# Run with: flutter run --profile
```

## Documentation

- [Flutter Documentation](https://flutter.dev/docs)
- [Dart Language Tour](https://dart.dev/guides/language/language-tour)
- [Pub.dev Packages](https://pub.dev)
- Project Architecture: `docs/FLUTTER_ARCHITECTURE.md`
- API Documentation: `docs/architecture/`

## Additional Resources

### Official
- [Flutter Installation](https://flutter.dev/docs/get-started/install)
- [Flutter FAQ](https://flutter.dev/docs/development/faq)
- [Dart Style Guide](https://dart.dev/guides/language/effective-dart/style)

### Community
- [Stack Overflow - Flutter](https://stackoverflow.com/questions/tagged/flutter)
- [Reddit - r/FlutterDev](https://reddit.com/r/FlutterDev)
- [Flutter Community](https://flutter.dev/community)

## Next Steps

1. ✅ Complete setup as described above
2. ✅ Run `flutter doctor` to verify
3. ✅ Clone the repository
4. ✅ Run `flutter pub get`
5. ✅ Run `flutter test` to verify tests pass
6. ✅ Run `flutter run` to launch app
7. 📖 Read `docs/FLUTTER_ARCHITECTURE.md` for project overview
8. 🔧 Start developing!

## Support

For setup issues or questions:
- Check [Flutter troubleshooting](https://flutter.dev/docs/testing/troubleshooting)
- Review project README: `README.md`
- Check CI/CD workflows: `.github/workflows/`
