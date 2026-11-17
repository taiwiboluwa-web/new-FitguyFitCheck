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

The Android Gradle configuration applies the Google Services plugin (version 4.6.0) through the settings plugin block and applies it to the app module. Place the Firebase Android configuration downloaded from the Firebase Console at `android/app/google-services.json`. Do not add a separate native Firebase BoM or Analytics dependency just for FlutterFire: the Flutter Firebase plugins manage their native SDK dependencies. Add the Flutter `firebase_analytics` package only if product analytics is intentionally enabled.

For iOS, place the matching `GoogleService-Info.plist` in `ios/Runner` and ensure it is added to the Runner target in Xcode. Run FlutterFire CLI configuration after both apps are registered to generate the platform-specific `lib/firebase_options.dart` file. The checked-in options file is currently a template and is not live project configuration.
