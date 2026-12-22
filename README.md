# Android Auto Companion Reference App

A demo application showcasing the functionality of the Android Auto Companion
Libraries on Android and iOS:

- [Android (`google/android-auto-companion-android`)](https://github.com/google/android-auto-companion-android)
- [iOS (`google/android-auto-companion-ios`)](https://github.com/google/android-auto-companion-ios)

## Prerequisites & Toolchain Configuration

- **Flutter SDK**: Flutter 3.24+ (Dart `>=3.0.0 <4.0.0`)
- **JDK (for Android builds)**: **JDK 17 or JDK 21** is required by Gradle 8.14
  and Android Gradle Plugin (AGP) 8.11.1.
  - If your system default `java` is newer than JDK 21 (for example, JDK 25),
    configure Flutter to use JDK 17 or JDK 21 before building:
    ```bash
    flutter config --jdk-dir=/usr/lib/jvm/java-21-openjdk-amd64
    ```
- **Android Build Configuration**:
  - Uses Flutter's declarative Gradle plugin loader
    (`dev.flutter.flutter-plugin-loader` and
    `dev.flutter.flutter-gradle-plugin`) in `android/settings.gradle` and
    `android/app/build.gradle`.
  - Configured with **Gradle 8.14**, **AGP 8.11.1**, **Kotlin 2.2.20**, and
    **`compileSdkVersion 36`** (required by `mobile_scanner`).
  - Uses Flutter v2 Android embedding plugins (`device_info_plus: ^11.1.0`,
    `package_info_plus: ^8.1.0`, `permission_handler: ^11.3.1`, and
    `mobile_scanner: ^6.0.2`).

## Running Unit & Widget Tests

From the repository root:

```bash
flutter pub get
dart run build_runner build
flutter test
```

## Building Android

`android/app/build.gradle` pulls the Android Auto Companion SDK
(`com.google.android.car.connectionservice:connectionservice:4.0.0`) directly
from Google Maven (`dl.google.com`).

To build the APK from the repository root:

```bash
flutter pub get

# Build debug APK (outputs build/app/outputs/flutter-apk/app-debug.apk):
flutter build apk --debug

# Build release APK (outputs build/app/outputs/flutter-apk/app-release.apk):
flutter build apk --release
```

*(Optional)* If you are testing local changes to
`android-auto-companion-android` before they are published to Google Maven, you
can replace the Maven dependency in `android/app/build.gradle` with a path to
your locally built AAR:

```groovy
implementation files('path/to/connectionservice.aar')
```

## Building iOS (macOS)

1. Initialize the `android-auto-companion-ios` submodule (which provides the
   `AndroidAutoConnectedDeviceManager` pod referenced by `ios/Podfile`):
   ```bash
   git submodule update --init --recursive
   ```

2. Fetch Flutter packages and install CocoaPods dependencies:
   ```bash
   flutter pub get
   cd ios && pod install && cd ..
   ```

3. Build the iOS app:
   ```bash
   # Build for iOS Simulator (no code signing required):
   flutter build ios --simulator

   # Build for physical iOS device without code signing:
   flutter build ios --release --no-codesign
   ```

4. To sign and deploy to a physical iOS device, open `ios/Runner.xcworkspace` in
   Xcode and select your development team.
