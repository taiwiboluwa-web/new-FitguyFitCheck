# FitCheck iOS setup and release

## Native project identity
- Bundle identifier: `com.bluehaven.fitcheck`
- Display name: `FitCheck`
- Xcode project: `ios/Runner.xcodeproj`
- Workspace: `ios/Runner.xcworkspace`

The macOS GitHub Actions workflow generates the official Flutter iOS project, sets the bundle identifier, adds camera/photo privacy descriptions, and configures Push Notifications plus Background Modes / Remote Notifications. The Runner entitlements file selects development APNs for Debug and production APNs for Release.

## Signing
The project uses automatic signing but intentionally does not contain an invented Apple Team ID or provisioning profile.

1. Open `ios/Runner.xcworkspace` in Xcode.
2. Select the Runner target → Signing & Capabilities.
3. Select the Apple Developer team that owns `com.bluehaven.fitcheck`.
4. Confirm the App ID exists in the Apple Developer portal and that Push Notifications is enabled.
5. Use automatic provisioning for development and distribution, then register the device used for physical testing.

A signed archive/TestFlight upload cannot be produced until the owner supplies the Apple Developer team and distribution credentials.

## Firebase and push notifications
1. Register an iOS app in the FitCheck Firebase project with bundle ID `com.bluehaven.fitcheck`.
2. Add the generated `GoogleService-Info.plist` to the Runner target, or run FlutterFire configuration to regenerate `lib/firebase_options.dart`.
3. Upload the APNs authentication key (.p8), Key ID and Team ID to Firebase Console → Project Settings → Cloud Messaging.
4. Verify Phone Authentication and FCM on a physical iPhone. Simulator builds do not prove APNs delivery.

The current `firebase_options.dart` is an environment-driven template, not a live Firebase project configuration. Supply the owner-generated Firebase values at build time.

## Build and test
The iOS workflow runs:

```bash
flutter pub get
flutter build ios --simulator --no-codesign
```

The simulator app is uploaded as a workflow artifact. Physical-device camera, OTP, notifications, app lifecycle and signed distribution testing remain release gates.
