# FitCheck Android release setup

## Android identity

- Application ID / namespace: `com.bluehaven.fitcheck`
- Display name: `FitCheck`
- Version: sourced from `pubspec.yaml` (`1.0.0+1`)
- Minimum Android API: Flutter minimum, at least API 23 for Firebase compatibility
- Target and compile SDK: sourced from the installed Flutter SDK so the build uses that SDK's current supported Android API level

The application ID is a permanent Play Store identity. Confirm that the client owns this namespace before the first Play Console upload. It cannot be changed for an existing Play Store listing.

## Prerequisites

1. Install Flutter stable, Android Studio, Android SDK Platform Tools and Java 17.
2. From the repository root run `flutter doctor -v` and `flutter pub get`.
3. The Android Gradle project uses Android Gradle Plugin 9.1.1, Gradle 9.3.1 and Kotlin Gradle Plugin 2.2.10 to match the current Flutter stable toolchain. Run `cd android && ./gradlew --version` (macOS/Linux) or `cd android; .\\gradlew.bat --version` (Windows) to confirm the wrapper can start.
4. In Firebase Console register an Android app with package name `com.bluehaven.fitcheck`.
5. Add the Android app's Firebase configuration to FlutterFire using `flutterfire configure`. Keep Firebase client configuration files out of Git if the project policy requires that; never commit service-account credentials.
6. Enable Phone sign-in in Firebase Authentication. Add the release SHA-1 and SHA-256 certificate fingerprints to the Firebase Android app, then download/refresh configuration as directed by FlutterFire.

## Create the upload keystore

Run this once on a secure machine. Keep the generated keystore and passwords in secure backups. Do not send them in chat or commit them.

```bash
keytool -genkeypair -v -keystore android/app/fitcheck-upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias fitcheck-upload
```

Create `android/key.properties` locally (this file is ignored by Git):

```properties
storePassword=YOUR_UPLOAD_STORE_PASSWORD
keyPassword=YOUR_UPLOAD_KEY_PASSWORD
keyAlias=fitcheck-upload
storeFile=fitcheck-upload-keystore.jks
```

Use the exact passwords and alias chosen during key generation. Back up the keystore and credentials separately. Enrol in Google Play App Signing when creating the Play listing; the keystore above is the upload key, not the Google-managed app-signing key.

## Build

```bash
flutter clean
flutter pub get
flutter build appbundle --release
```

The Play Store upload file is:

`build/app/outputs/bundle/release/app-release.aab`

For a locally installable release APK:

```bash
flutter build apk --release
```

## Before uploading

- Confirm the final application ID and legal ownership.
- Confirm Firebase Android registration and production project selection.
- Add release SHA-1 and SHA-256 to Firebase; re-test phone OTP on a physical device.
- Test photo picker, upload, camera/body-scan flow, 3D viewer fallback, app resume, deep links and network failure.
- Verify target SDK against the current Play Console policy.
- Increment the build number in `pubspec.yaml` for every upload.
- Complete Play App Content, Data safety, privacy policy, content rating, app access and account deletion declarations.
- Upload an Android App Bundle (AAB), not a debug APK, for Play production.

## Signed release workflow (GitHub Actions)

The repository includes a manual workflow at **Actions → Signed Android release bundle**. Before running it, add these repository Actions secrets:

- `ANDROID_KEYSTORE_BASE64` — base64-encoded owner-generated upload keystore.
- `ANDROID_KEYSTORE_PASSWORD`
- `ANDROID_KEY_ALIAS`
- `ANDROID_KEY_PASSWORD`
- `FIREBASE_API_KEY`
- `FIREBASE_APP_ID`
- `FIREBASE_MESSAGING_SENDER_ID`
- `FIREBASE_PROJECT_ID`
- `FIREBASE_STORAGE_BUCKET`

The workflow writes the signing material only into ignored temporary runner files, builds the signed AAB and publishes it as a 30-day workflow artifact. It does not commit the keystore or key properties. Generate and back up the upload key securely; losing it can block future Play Store updates.
