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


## 3D character engine — Ara 3D Gen

FitCheck's web Avatar Atelier embeds the open-source Ara 3D Gen character engine in `web/ara_avatar.html`.

- The Flutter web screen mounts this experience through `AraAvatarStage`.
- Character generation, rigging, skin, hair, clothing and animation are provided by Ara 3D Gen.
- Current in-app controls: live Ara character rebuilds from supported macro body parameters (gender, height proportion, weight, muscle, proportions, breast/chest volume), heritage/skin tint, hairstyle/hair colour, eye colour, facial expression, cheekbone/chin/head-shape morphs, garment selection/colour, detail level and animation. The controls use Ara's documented `ara-character` JSON schema and body `modifiers` IDs verified against the upstream source. Avatar settings are stored locally in the browser only; no account sync is claimed.
- Ara's generator currently loads its public character data from jsDelivr. The character is generated in the visitor's browser; FitCheck does not send body measurements or face references to Ara.
- The native Flutter fallback is intentionally separate; a bundled native GLB export is still required before native iOS/Android builds can display the same generated character engine.

### Licensing

Ara 3D Gen code is MIT-licensed. Its MakeHuman-derived character data is CC0. Ara's published documentation identifies CMU Graphics Lab motion-capture data as the source of its animations; review the upstream notices before redistributing motion assets independently.

Upstream:
- https://github.com/olatunde85/3d-gen
- https://ara3dgen.com/docs/library/
- https://ara3dgen.com/docs/embed/
- https://ara3dgen.com/docs/characters/

### Current integration boundary

The current embed uses Ara's supported preset, expression, animation, detail and colour attributes. It currently exposes Ara's supported macro body parameters as live rebuild controls. These are shape controls, not a validated conversion from centimetre measurements; the existing FitCheck measurement form is not yet connected to these values. The browser saves the character configuration locally only. It does not yet persist avatar configuration to Firestore or simulate physical cloth dynamics. Garments supplied by Ara are regenerated/fitted to the morphed body, but this is geometric garment fitting rather than real-time cloth physics.

## Customer fit profile and virtual Try-on

The Fit profile screen saves customer measurements to `users/{uid}/measurements/profile`. Values are stored canonically in centimetres, while the customer can enter and view them in centimetres or inches. The profile includes height, bust/chest, waist, hips, shoulder width, arm length, sleeve length, neck, upper arm, wrist, thigh, inseam, outseam and garment length.

The saved physical measurements are streamed into My Twin and the Try-on character stage. The web Ara character receives supported body dimensions as real-world values and converts them into its available visual morph controls. Unsupported dimensions remain in the fit profile even when Ara cannot independently morph them.

The main Try-on tab includes garment preset selection, Studio/Runway/Walkway/Mall/Garden/Rooftop/Gallery scenes, pose controls, garment colour and Fast/Balanced/High-detail modes. Offscreen character iframes use lazy loading to reduce unnecessary initial work.

## Guided body scan and style try-on

The Avatar Atelier now links to a guided three-view camera capture flow:
- Front, side and back full-body captures, plus a user-entered height reference.
- Explicit consent before uploading; photos are stored under the signed-in user's private Firebase Storage path.
- Scan metadata is written to `users/{uid}/body_scans/{scanId}`. The customer can mark the scan as a reusable private body reference; tailor sharing defaults to false.
- Deploy both Firestore and Storage rules with `firebase deploy --only firestore:rules,storage`.

The current scan capture and private storage flow is implemented, but the AI body-measurement inference service and calibrated 3D reconstruction are **not connected yet**. New scans are deliberately marked `awaiting_ai_service`; the app does not invent bust, hip, arm, leg or other measurements. A production integration still needs a validated multi-view body-measurement provider, confidence scores, customer review/correction, and a trusted server-side processor using Firebase Admin credentials. The customer must approve any measurement sharing with a tailor.

Style cards now open a garment detail view. The first-stage try-on chooses the closest available Ara outfit preset based on the listing category. It is an approximate silhouette preview, not an exact reconstruction of the tailor's sample, fabric texture, or physical cloth drape. Exact listing-to-avatar garment fitting requires a 3D garment asset (or a supported garment reconstruction service) for each listing.

## Firebase configuration files (kept out of Git)

Firebase client configuration is environment-specific and must be supplied by each developer or deployment environment. The repository intentionally does not track these generated files:

- `android/app/google-services.json`
- `ios/Runner/GoogleService-Info.plist`
- `lib/firebase_options.dart`

To configure a local checkout, run `flutterfire configure` for the Firebase project and the Android/iOS app identifiers. Download the Android and iOS configuration files from Firebase Console when required by the native build setup, and place them at the paths above. Do not commit these files; they are already listed in `.gitignore`. Do not put service-account JSON files, private keys, Paystack secret keys, or other server credentials in the Flutter client repository. Use restricted client API keys and server-side environment secrets for privileged services.

Removing the tracked Firebase configuration files from this branch does not erase their earlier Git history. Review and restrict the Firebase API keys in Google Cloud Console, and rotate them if they were unrestricted or otherwise exposed. If the keys must be removed from all Git history, perform a coordinated history rewrite and invalidate the old keys; deleting the current files alone is not history scrubbing.
