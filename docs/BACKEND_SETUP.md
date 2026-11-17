# FitCheck trusted backend setup

This repository now includes callable Firebase Functions for booking creation, tailor decisions, cancellation requests, Paystack deposits, designer verification, account deletion and order notifications. These functions are source code only until deployed to the Firebase project.

## Prerequisites
- Firebase project on the Blaze plan (Cloud Functions and outbound Paystack requests require billing).
- Firebase Authentication, Firestore and Cloud Storage enabled.
- Firebase CLI authenticated to the FitCheck project.
- A Paystack secret key configured as a Firebase Functions secret. Never add it to Flutter, GitHub source, or a public environment variable.

## Deploy
From the repository root:

```bash
cd functions
npm install
npm run build
cd ..
firebase functions:secrets:set PAYSTACK_SECRET_KEY
firebase deploy --only functions,firestore:rules
```

Configure the Paystack webhook URL shown after deployment to the exported `paystackWebhook` function. Enable only the NGN payment channels you intend to support in the Paystack dashboard. The webhook validates the HMAC signature and exact expected deposit amount before marking an order paid.

## Booking lifecycle
1. Customer calls `createBooking`; server checks that the tailor is verified and active and creates an order with a server-owned amount breakdown.
2. Tailor calls `respondToBooking` to accept or decline.
3. Customer calls `initializeBookingPayment` with the order ID and receipt email after acceptance.
4. Paystack redirects the customer to checkout. The app must not mark an order paid from the redirect; only the signed webhook can do that.
5. Customer may request cancellation through `requestBookingCancellation`. Refund decisions remain an explicit admin/provider workflow; no automatic refund is claimed.

## Designer verification
Designers call `submitTailorVerification`. Applications remain pending and cannot publish products. A trusted administrator with the Firebase custom claim `admin: true` calls `reviewTailorVerification`. Never grant this claim from client code.

## Account deletion
`deleteMyAccount` requires a sign-in no older than five minutes. It removes user-owned profile/subcollection data, tailor profile, owned product records and body-scan files. Customer order records are retained with the customer identity anonymised to preserve financial/order audit history. Storage cleanup errors are logged for administrator follow-up; they do not silently claim all files were erased.

## Notifications
The `notifyOrderParticipants` trigger sends status/payment changes to FCM tokens stored at `users/{uid}/device_tokens/{token}`. The mobile app still needs Firebase Messaging setup, notification permission prompts, token registration and APNs credentials for iOS before push delivery works end-to-end.

## Still external / owner-controlled
- Paystack merchant onboarding, secret, webhook registration and live/test mode.
- Firebase billing and deployment.
- Admin custom claims assignment.
- iOS APNs key and Apple Developer team.
- Refund policy and manual dispute resolution.
- Body measurement AI vendor/model and licensed character/garment assets.
