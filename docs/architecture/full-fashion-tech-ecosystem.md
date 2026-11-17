# FitCheck — Full Fashion-Tech Ecosystem Architecture

Status: implementation baseline  
Scope: customer + tailor marketplace, fit identity, 3D body twin, virtual try-on, bookings, orders, payments, messaging, reviews and platform operations.

## Product promise

FitCheck helps a customer move from inspiration to a garment that fits: discover a style, create a private fit profile, preview a look, find a suitable maker, agree on a brief, book, pay securely, track production and review the result. Tailors receive a professional workspace to present their craft, manage enquiries and fulfil orders.

## Product surfaces and roles

### Customer mobile app
- Progressive phone-OTP onboarding and personalized style profile.
- Private Fit Profile: versioned measurements, unit preference, optional body-shape descriptors, height and avatar appearance settings.
- Discover: curated styles, search, categories, makers and editorial collections.
- Fit Studio: 3D avatar, saved looks and virtual try-on sessions.
- Maker profiles, portfolio, specialties, availability, reviews and location.
- Booking request, quote approval, immutable measurement/brief snapshot, deposit and order timeline.
- Messaging, notifications, support, privacy controls and account deletion.

### Tailor workspace
- Tailor onboarding and verification submission; public listing stays unpublished until approved.
- Studio profile, specialties, service areas, portfolio and lead-time settings.
- Enquiry inbox; request clarification; quote and milestone proposal.
- Booking calendar, customer-approved brief and measurement snapshot.
- Order pipeline: accepted → in production → fitting → ready → completed, with cancellation/dispute paths.
- Customer messaging, review responses, earnings and payout records.

### Platform operations
- Admin console for identity verification, tailor approval, catalogue moderation, disputes, refunds, fraud flags and audit logs.
- Admin actions must be server-authorized and audited; never trust a client-supplied role or admin boolean.

## Recommended system shape

Keep the existing Flutter + Riverpod + Firebase foundation. Use Firebase Authentication for phone OTP; Cloud Firestore for operational records; Cloud Storage for private fit media and public portfolio assets; Cloud Functions (2nd gen) for trusted workflows; Firebase App Check for abuse resistance; FCM for notifications. Use Paystack only from trusted server code for NGN transactions. Use a separately licensed, rigged GLB avatar with documented morph-target names for the 3D viewer. Treat garment simulation as a dedicated service/integration, not as a color-picker pretending to be try-on.

Client app → Firebase Auth/App Check → Firestore and Storage.  
Trusted Cloud Functions handle payments, booking/order state transitions, tailor verification, notifications and audit events.

## Core data model

Use Firestore document IDs as canonical IDs. Store money as integer kobo, not floating-point naira. Store timestamps as Firestore Timestamp. Keep public profile data separate from private customer fit data.

| Collection | Purpose | Important fields |
|---|---|---|
| users/{uid} | Identity and account | uid, role, fullName, phoneNumber, photoUrl, createdAt, updatedAt, onboardingState |
| users/{uid}/fit_profiles/current | Private fit identity | preferredUnit, fitPreferences, bodyShape, heightCm, avatarModel, avatarSettings, consentVersion |
| users/{uid}/measurements/{versionId} | Versioned measurements | userId, values, unit, source, capturedAt, createdAt |
| styles/{styleId} | Moderated style catalogue | name, category, description, imageUrl, startingPriceKobo, tags, isActive |
| tailors/{uid} | Public maker profile | name, bio, location, specialties, portfolio, ratingAggregate, isVerified, isActive |
| tailor_private/{uid} | Private tailor operations | verificationStatus, payoutProfileRef, contact details, moderationNotes |
| booking_requests/{id} | Initial customer request | customerId, tailorId, styleId, brief, requestedDate, status, createdAt |
| quotes/{id} | Tailor proposal | bookingRequestId, customerId, tailorId, lineItems, totalKobo, depositKobo, expiresAt, status |
| orders/{id} | Accepted production contract | customerId, tailorId, quoteId, styleId, measurementSnapshot, briefSnapshot, totalsKobo, status |
| payments/{id} | Payment ledger | orderId, customerId, amountKobo, currency, provider, providerReference, status, verifiedAt |
| saved_looks/{id} | Customer inspiration | userId, styleId, renderConfig, imageRefs, createdAt |
| fit_sessions/{id} | Try-on session metadata | userId, styleId, avatarVersion, garmentAssetVersion, renderStatus |
| conversations/{id} | Conversation metadata | participantIds, orderId, createdAt, lastMessageAt |
| conversations/{id}/messages/{id} | Messages | senderId, body, attachmentRefs, createdAt, readBy |
| reviews/{id} | Verified feedback | orderId, customerId, tailorId, rating, body, createdAt |
| notifications/{uid}/items/{id} | User notifications | type, title, body, entityRef, readAt, createdAt |
| admin_audit/{id} | Immutable admin audit trail | actorId, action, targetType, targetId, reason, createdAt |

## Fit data and consent

Measurements and avatar settings are personal data. Keep them in the customer's private namespace, deny public queries, and share only a frozen snapshot with the assigned tailor after the customer confirms the booking. Every snapshot records measurement version, unit and capture timestamp. Customers can update or delete their private profile without silently changing a measurement snapshot already attached to an order. Explain purpose and sharing before collection; provide export and deletion workflows.

## Trusted workflows

1. Onboarding: OTP verifies phone ownership. A server-validated profile is created with a fixed customer or tailor role. Tailor accounts cannot self-assign verification or admin claims.
2. Tailor verification: tailor submits evidence to private storage; admin reviews; trusted function updates verification status and public visibility.
3. Booking: customer submits request; tailor sends quote; customer accepts quote; trusted function snapshots the approved fit profile and brief, calculates totals and creates the order.
4. Deposit: server creates Paystack transaction using server-only secret; client receives authorization URL/reference. Webhook signature is verified server-side; transaction is verified with Paystack before success is recorded. Idempotency prevents duplicate payment records.
5. Order updates: trusted functions enforce allowed state transitions and actor permissions; transitions append audit events and notify participants.
6. Messaging: only conversation participants may read or send; attachments are validated and stored under participant-scoped paths.
7. Reviews: only a customer on a completed order can submit one review; one review per order.

## Security boundaries

- Client app never writes order totals, payment status, Paystack references as proof of payment, tailor verification, admin roles or payout state.
- Admin privileges come from Firebase custom claims set only by trusted administration code.
- App Check is enforced for production callable functions and Firestore/Storage where supported.
- Validate document shape, field types, allowed state transitions and ownership in rules and again in server code.
- Rate-limit OTP-sensitive and payment-initiation workflows; use idempotency for webhooks and order creation.
- Keep Paystack secret, service-account credentials and AI/model provider secrets in managed server secrets. Never place secrets in client-visible build variables.
- Storage rules separate public portfolio assets from private measurements, body images and verification documents.
- Add retention, account export/deletion and incident-response procedures before public launch.

## Implementation sequence

### Phase 1 — safe platform foundation
- Architecture and collection contracts.
- Tight Firestore and Storage rules; indexes for actual query patterns.
- Role-safe profile and measurement persistence.
- Remove hard-coded demo makers/prices from production data paths.

### Phase 2 — two-sided marketplace
- Tailor onboarding, verification, public profile and portfolio.
- Booking requests, quote approval, order creation and state machine.
- Tailor dashboard, customer order tracking and participant messaging.

### Phase 3 — commerce and trust
- Paystack initialize/verify/webhook functions, ledger and refunds workflow.
- Reviews tied to completed orders, disputes, notifications and audit trail.

### Phase 4 — fashion-tech differentiation
- Rigged avatar asset contract and morph-target integration.
- Versioned fit profile and measurement-to-avatar mapping.
- Try-on asset pipeline and garment rendering integration with explicit quality labels.
- Personalized discovery based on customer-controlled preferences and saved activity.

## Definition of done for production

- Rules tests prove cross-user reads/writes are denied and role escalation is impossible.
- Emulator tests cover booking, quote, order and payment state transitions.
- Payment webhooks are signature-verified, server-verified and idempotent.
- A tailor cannot become verified or active by editing their own document.
- Customer measurements are private by default and only shared through a customer-approved order snapshot.
- No sample businesses, fake reviews, hard-coded prices or simulated payment success are shown as live data.
- Flutter analyze/tests pass on CI; Android and iOS builds are tested on real devices.
- Store privacy disclosures, deletion/export, support and legal terms are reviewed before release.
