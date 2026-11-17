# FitCheck trusted backend setup

This repository now includes callable Firebase Functions for booking creation, tailor decisions, cancellation requests, Paystack booking payments, designer verification, account deletion and order notifications. These functions are source code only until deployed to the Firebase project.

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

Configure the Paystack webhook URL shown after deployment to the exported `paystackWebhook` function. Enable only the NGN payment channels you intend to support in the Paystack dashboard. The webhook validates the HMAC signature and exact expected booking amount before marking an order paid.

## Booking lifecycle
1. Customer calls `createBooking`; server checks that the tailor is verified and active and creates an order using the customer's estimate; no platform or delivery fees are added until FitCheck configures them.
2. Tailor calls `respondToBooking` to accept or decline and confirms the final tailoring price before acceptance.
3. Customer calls `initializeBookingPayment` with the order ID and receipt email after acceptance.
4. Paystack redirects the customer to checkout. The app must not mark an order paid from the redirect; only the signed webhook can do that.
5. After payment, the tailor uses `updateOrderProgress` for `in_progress` and `ready_for_collection`; the customer confirms receipt with `confirmOrderCompletion`.
6. Customer may request cancellation through `requestBookingCancellation`; the tailor reviews it with `reviewCancellationRequest`.
7. Either participant can open an issue with `openOrderDispute`. An administrator resolves/closes it with `resolveOrderDispute`.
8. An administrator can request a Paystack refund with `issuePaystackRefund`. The order is marked refunded only after the signed `refund.processed` webhook.

## Designer verification
Designers call `submitTailorVerification`. Applications remain pending and cannot publish products. A trusted administrator with the Firebase custom claim `admin: true` calls `reviewTailorVerification`. Never grant this claim from client code.

## Account deletion
`deleteMyAccount` requires a sign-in no older than five minutes. It removes user-owned profile/subcollection data, tailor profile/application, saved looks, reviews, owned product records and uploaded body-scan/garment files. Order and dispute audit records are retained with participant identifiers anonymised; measurement snapshots and dispute descriptions are cleared/redacted. Storage cleanup runs before account records are removed. If file cleanup fails, the function stops and reports that deletion needs to be retried or completed by support.

## Notifications
The `notifyOrderParticipants` trigger sends status/payment changes to FCM tokens stored at `users/{uid}/device_tokens/{token}`. The app now exposes an explicit “Enable booking notifications” action and stores Android/iOS FCM tokens. iOS still requires the Apple Developer push capability, APNs authentication key and Firebase Cloud Messaging APNs configuration before delivery works on iPhone.

## Still external / owner-controlled
- Paystack merchant onboarding, secret, webhook registration and live/test mode.
- Firebase billing and deployment.
- Admin custom claims assignment.
- iOS APNs key and Apple Developer team.
- Refund policy and administrator handling of refund/dispute decisions.
- Body measurement AI vendor/model and licensed character/garment assets.
