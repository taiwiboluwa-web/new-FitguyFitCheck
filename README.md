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
7. Create a Cloud Firestore database. Run the Firebase Emulator security tests before deploying the Firestore and Storage rules: `firebase emulators:exec --only firestore,storage \"npm test\"`. Deploy the reviewed rules with `firebase deploy --only firestore:rules,storage`.
8. For Android, add your debug/release SHA-1 and SHA-256 fingerprints to the Firebase Android app. For iOS, configure APNs and push notification capabilities for phone auth where required.
9. Run `flutter run`.

Firebase project creation, enabling providers, APNs configuration and database provisioning require access to your Firebase account. They cannot be performed from this GitHub repository alone.

## Firestore styles schema
Each `styles/{styleId}` document uses: `name`, `category`, `description`, `imageUrl`, `startingPrice` (NGN), `isTrending`, `isActive`, and `createdAt`.

## Security
Rules are in `firestore.rules`. Deploy only after reviewing the rules against your final backend and admin custom-claims setup. Client apps must never write payment verification state or trusted order totals.


## Product architecture

The full customer + tailor + platform-operations architecture, collection contracts, privacy boundaries, trusted booking/payment workflows and implementation phases are documented in [docs/architecture/full-fashion-tech-ecosystem.md](docs/architecture/full-fashion-tech-ecosystem.md).

## Marketplace foundation

- Customer maker directory reads only active tailor profiles and displays only verified makers.
- Booking enquiries are stored in `booking_requests`; a tailor can see requests addressed to their own account in the Studio workspace.
- A booking enquiry does not charge a customer. A tailor quote and customer approval must happen before an order or deposit is created.
- Customer fit measurements remain private. Do not copy them into a tailor-visible record until the customer explicitly approves a booking snapshot.
- Tailor verification, order creation, order status and payment verification are trusted-server operations. Client-side writes are intentionally denied.

The current branch adds the tailor workspace and the initial customer enquiry flow. Quote creation, Paystack Cloud Functions, messaging, notifications, 3D rigging and garment simulation are follow-on implementation work; they are not represented as live features yet.
