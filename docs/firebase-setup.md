# Firebase project setup (required once)

This repository now contains the FlutterFire initialization entry point and Firestore rules, but Firebase Console resources are owned by your Google account. GitHub repository access does not grant permission to create or configure Firebase projects.

## 1. Generate native Flutter platforms
Install Flutter stable, then from this repository root run:

```bash
flutter create --platforms=android,ios --org com.fitcheck.fitcheck .
flutter pub get
```

This generates the Android Gradle project and Xcode workspace. Keep the existing `lib/` source files.

## 2. Register apps with Firebase
1. Open https://console.firebase.google.com/ and create/select the FitCheck project.
2. Add an Android app. Use the application ID generated in `android/app/build.gradle` (or the namespace/applicationId in the generated Gradle file).
3. Add an iOS app using the bundle identifier in the generated Xcode project.
4. Install FlutterFire CLI and run:

```bash
dart pub global activate flutterfire_cli
firebase login
flutterfire configure
```

Select both Android and iOS. FlutterFire replaces the tracked configuration template in `lib/firebase_options.dart` with real project options.

## 3. Enable Phone Authentication
Firebase Console > Build > Authentication > Get started > Sign-in method > Phone > Enable > Save.

For Android, add SHA-1 and SHA-256 fingerprints from your signing key to Project settings > Your apps. For iOS, enable Push Notifications and Background Modes > Remote notifications in Xcode, configure APNs credentials in Firebase Project settings > Cloud Messaging, and verify the app's bundle ID. Firebase may use reCAPTCHA fallback where silent APNs verification is unavailable.

Use Firebase Authentication test phone numbers during development. Never commit real user phone numbers or signing credentials.

## 4. Create Firestore and deploy rules
Firebase Console > Build > Firestore Database > Create database. Choose a region close to your users and keep production mode enabled.

Then install Firebase CLI, select the same project and deploy:

```bash
npm install -g firebase-tools
firebase login
firebase use --add
firebase deploy --only firestore:rules,firestore:indexes
```

## 5. Run
```bash
flutter pub get
flutter analyze
flutter test
flutter run
```

The app uses `users/{uid}`, `styles/{styleId}`, `tailors/{tailorId}`, `reviews/{reviewId}`, `saved_looks/{lookId}`, and `orders/{orderId}`. See README for the styles document shape.

## Important production boundary
The client intentionally cannot create orders or change payment state. Implement order creation, amount calculation, Paystack initialization, and webhook verification in a trusted Cloud Function or backend before enabling checkout. Do not put Paystack secret keys in the app.

## Google and Apple sign-in

The app now presents Google, Apple and phone-number signup. The account-type choice is intentionally the final onboarding step; it determines whether the user receives the customer navigation or the customer experience plus Fashion Studio.

### Google
1. Firebase Console → Authentication → Sign-in method → enable Google.
2. Register the exact Android package `com.fitcheck.fitcheck` and iOS bundle `com.fitcheck.fitcheck` in the same Firebase project.
3. Add the Android SHA-1 and SHA-256 fingerprints for debug and release signing certificates.
4. Download the matching `google-services.json` and `GoogleService-Info.plist` from Firebase. Add the iOS plist to the Runner target in Xcode and configure its `REVERSED_CLIENT_ID` as a URL scheme. Keep these files out of public commits if your project policy requires it.
5. For Google sign-in on Android, configure the OAuth web client ID and verify the Android OAuth client uses the exact package name and SHA fingerprints.

### Apple
1. In the Apple Developer portal, enable Sign in with Apple for the App ID `com.fitcheck.fitcheck`.
2. Firebase Console → Authentication → Sign-in method → Apple: enable the provider and enter the Apple Team ID, Services ID / client ID and private key details requested by Firebase.
3. The iOS Runner target includes the Sign in with Apple entitlement and Xcode capability. The actual Apple team and provisioning profile must be selected by the account owner.
4. For web sign-in, configure the Firebase OAuth redirect domain and the Apple Services ID return URL in Apple Developer.

### Phone
Enable Phone Authentication in Firebase, add the Android SHA fingerprints and configure APNs for iOS. Use Firebase test phone numbers during development. Live SMS verification requires billing/quota and regional availability settings in the Firebase project.

### Preview mode
The browser build launched with `--dart-define=FITCHECK_DEMO=true` shows a preview-only signup journey. Google and Apple buttons simulate the provider step, while the phone preview validates the format and continues without sending an SMS or creating an account. Do not mistake this preview for live authentication.


## Confirmed application identifiers

The Firebase project is `fitcheck-403da`. Register both native apps with the same identifier:

- Android package / application ID: `com.fitcheck.fitcheck`
- iOS bundle identifier: `com.fitcheck.fitcheck`

The Android Gradle configuration applies the Google Services plugin (version 4.6.0) in `android/settings.gradle.kts` and applies it to the app module in `android/app/build.gradle.kts`. This is the Kotlin DSL equivalent of Firebase's project-level and app-level Gradle instructions. Do not add a second plugin declaration to `android/build.gradle.kts`.

Place the Android configuration downloaded from Firebase Console at `android/app/google-services.json`. Its registered package must be exactly `com.fitcheck.fitcheck`.

FitCheck uses FlutterFire, so native Firebase SDK dependencies are resolved by the Flutter plugins. Do not manually add `com.google.firebase:firebase-bom`, `firebase-analytics`, or a second Firebase SDK dependency set to the Android Gradle file. Analytics is included through the Flutter `firebase_analytics` plugin in `pubspec.yaml`; it brings in the compatible Android SDK dependency.

For iOS, register the iOS app in the same Firebase project with bundle ID `com.fitcheck.fitcheck`, download `GoogleService-Info.plist`, and place it at `ios/Runner/GoogleService-Info.plist`. Add it to the Runner target / Copy Bundle Resources in Xcode if the project does not automatically include it. Do not manually add the `firebase-ios-sdk` Swift Package to this Flutter app: FlutterFire resolves the required Firebase Apple SDK packages for the plugins and keeps their versions compatible. The upstream SDK repository is https://github.com/firebase/firebase-ios-sdk and its native Swift Package Manager instructions are intended for native Apple projects or apps not already integrating Firebase through FlutterFire.

The Firebase project alias is stored in `.firebaserc` as `fitcheck-403da`. After both native apps are registered, run:

```bash
dart pub global activate flutterfire_cli
firebase login
flutterfire configure --project=fitcheck-403da --platforms=android,ios,web
flutter pub get
```

This generates the real platform-specific `lib/firebase_options.dart`. The checked-in options file is currently a safe template and is not live project configuration. The Android JSON and iOS plist are app configuration files, not service-account credentials; never commit service-account private keys, Admin SDK credentials, or signing keys.


## Android Firebase configuration status

The Firebase Android configuration supplied for this project has been added at `android/app/google-services.json`. Its project ID is `fitcheck-403da`, its Android package is `com.fitcheck.fitcheck`, and its app ID is `1:235010229978:android:c0d6a4b88d8b4c9d62c7e3`. The package matches the Android Gradle application ID.

`lib/firebase_options.dart` now contains the matching Android Firebase options, so Android no longer depends on placeholder environment variables for Firebase initialisation. The iOS and web options remain intentionally unconfigured until their own app registrations/configuration are supplied; run the FlutterFire CLI command above after registering those apps.

**Google provider is not fully configured yet:** the supplied JSON has empty `oauth_client` and `other_platform_oauth_client` arrays. Enable Google in Firebase Authentication, configure the Android OAuth client using the package name and signing SHA fingerprints, then download the refreshed `google-services.json` if Firebase provides an updated one. The app's native Google sign-in also needs the Web OAuth client ID supplied as `GOOGLE_SERVER_CLIENT_ID` at build time. Do not guess or hardcode an OAuth client ID.

Phone authentication also requires enabling Phone in Firebase Authentication and adding the Android SHA-1/SHA-256 fingerprints. Firebase project configuration alone does not enable sign-in providers.
