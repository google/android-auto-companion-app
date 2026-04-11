# Android Auto Companion Reference App

A demo application that showcases the functionality of the Android Auto
Companion Libraries. These libraries are available for both iOS and
Android under the following repositories:

- [Android](https://github.com/google/android-auto-companion-android)
- [iOS](https://github.com/google/android-auto-companion-ios)

## Getting Started

This application is built using Flutter. Refer to the
[official documentation](https://flutter.dev/docs) for how to set up your
environment for building Flutter.

## Building iOS

The project can be opened via `ios/Runner.xcworkspace`. Ensure that you have a
proper development team selected in Xcode for the project.

From the **root project directory**, run the following command to build the application:

```bash
flutter build ios
```

After this, the project should be buildable and deployable via Xcode.

## Building Android

From the **root project directory**, run the following command to build the application:

```bash
flutter build apk
```

> [!NOTE]
> By default, `flutter build apk` builds a single "fat" APK containing both `arm64-v8a` and `x86_64` libraries. The output file is typically located at:
> `build/app/outputs/flutter-apk/app-release.apk`

> [!TIP]
> To build separate APKs for each architecture (creating individual files like `app-arm64-v8a-release.apk`), use the split flag:
> ```bash
> flutter build apk --split-per-abi
> ```
> Or, to build an **App Bundle (.aab)** for Google Play:
> ```bash
> flutter build appbundle
> ```

After this, the project should be buildable and deployable via
[Android Studio](https://developer.android.com/studio).

