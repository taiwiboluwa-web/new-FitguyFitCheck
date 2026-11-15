# FitCheck

Flutter marketplace connecting customers with tailors in Abuja, Nigeria.

## Requirements
- Flutter stable (Dart SDK >=3.4)
- Firebase project with Android and iOS apps
- Firebase Authentication (Phone) and Cloud Firestore

## Setup
1. Install Flutter and run `flutter doctor`.
2. Clone this repository and run `flutter pub get`.
3. Install FlutterFire CLI: `dart pub global activate flutterfire_cli`.
4. Authenticate: `firebase login`.
5. From the project root run: `flutterfire configure`, select your Firebase project and Android/iOS apps. This generates `lib/firebase_options.dart`.
6. In Firebase Console enable Authentication > Sign-in method > Phone.
7. Create a Cloud Firestore database. Deploy `firestore.rules` using Firebase CLI: `firebase deploy --only firestore:rules`.
8. For Android, add your debug/release SHA-1 and SHA-256 fingerprints to the Firebase Android app. For iOS, configure APNs and push notification capabilities for phone auth where required.
9. Run `flutter run`.

Firebase project creation, enabling providers, APNs configuration and database provisioning require access to your Firebase account. They cannot be performed from this GitHub repository alone.

## Firestore styles schema
Each `styles/{styleId}` document uses: `name`, `category`, `description`, `imageUrl`, `startingPrice` (NGN), `isTrending`, `isActive`, and `createdAt`.

## Security
Rules are in `firestore.rules`. Deploy only after reviewing the rules against your final backend and admin custom-claims setup. Client apps must never write payment verification state or trusted order totals.
