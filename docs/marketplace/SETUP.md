# FitCheck Marketplace deployment and configuration

## Runtime architecture

FitCheck is a Flutter app. Marketplace server operations are Firebase callable / HTTPS Cloud Functions in `functions/src/index.ts`, not Next.js API routes. The Flutter client calls the callable functions in the `africa-south1` region.

## Required secrets

Set these in the Firebase project with the Firebase CLI. Never put either value in Flutter code, GitHub source files, or public build variables.

```bash
firebase functions:secrets:set PAYSTACK_SECRET_KEY
firebase functions:secrets:set FAL_KEY
```

The existing Paystack secret is also used by the older booking payment functions. If it is already configured in project `fitcheck-403da`, do not create a duplicate secret; confirm that the deployed functions are bound to its latest version.

## Paystack seller split

For every approved tailor or supplier:

1. Create a Paystack NGN subaccount for the seller.
2. Set `percentage_charge` to `20` on that subaccount.
3. Confirm the subaccount is active and its bank settlement details are correct.
4. A platform administrator runs the `setMarketplaceSellerSubaccount` callable with the seller UID and `subaccount_code`. The function re-checks the live Paystack subaccount settings and stores the code in `users/{sellerUid}.paystackSubaccountCode`. This field is server/admin-managed and cannot be edited by the seller app.

Paystack's split-payment rules send the configured percentage charge to the main Paystack account and the remainder to the subaccount. With `percentage_charge: 20`, FitCheck's main account receives 20% and the seller subaccount receives 80%. Marketplace initialization checks the subaccount settings before opening checkout.

Configure a Paystack webhook for the deployed `marketplacePaystackWebhook` HTTPS function and subscribe to `charge.success` and `charge.failed`. The handler verifies the HMAC-SHA512 signature and independently verifies the transaction with Paystack before changing an order.

## Marketplace payment policy in this implementation

- Custom outfits: 50% booking deposit is charged at checkout. The outstanding 50% is recorded as the remaining balance and is not collected by this first payment flow.
- Tailoring supplies: full item total is charged at checkout.
- All stored prices are whole NGN; Cloud Functions convert to kobo for Paystack.
- Asset stock is reserved when an order is created, then released on failed payment or checkout expiry.
- Late successful payments after the reservation expires are sent for refund rather than being treated as a valid in-stock order.
- A client redirect is never accepted as proof of payment; the app calls `verifyMarketplacePayment`.
- Sellers can advance paid orders from their Tailor Studio or Supplier Studio: `paid` → `in_progress` → `delivered`, enforced by `updateMarketplaceOrderStatus`.

## AI fitting

- `generateMarketplaceAvatar` submits a user's saved front-view body reference to `fal-ai/flux-pro/kontext` and stores the generated image in the user's private avatar folder.
- `startMarketplaceTryOn` submits the saved avatar (or private front-view reference) and the selected outfit photo to `fal-ai/fashn/tryon/v1.6`.
- `getMarketplaceAiJob` polls the fal queue and copies the completed image into the user's private Firebase Storage folder.
- fal credentials remain server-side. The UI explains that AI imagery is a visual preview, not certified body measurement or guaranteed fit prediction.

## Supplier approval

Supplier signup creates a private `supplier_applications/{uid}` record. The user's normal app role remains customer until an administrator approves the application with `reviewSupplierApplication`. Approval changes the role to supplier and sets `isVerifiedVendor: true`. Only verified suppliers can publish assets.

Tailors publish marketplace outfits from Fashion Studio. Only verified active designers can publish.

## Firebase billing prerequisite

The project was last recorded on the Spark plan. This Marketplace backend cannot be deployed or used against production Storage while the project remains on Spark:

- Firebase Cloud Functions requires the Blaze plan.
- Cloud Storage for Firebase now requires Blaze for access to existing buckets as well as new buckets.

No billing-plan change has been made. A Blaze upgrade is a user decision; it is pay-as-you-go, and actual charges depend on usage. Firebase documents the no-cost Cloud Functions quota and Cloud Storage pricing separately. Do not deploy these functions or expect Firebase Storage uploads to work on Spark.

## Validation and deployment sequence

1. Run the GitHub backend compile workflow and Flutter web / Android workflows.
2. Configure the two secrets after the project has an approved billing plan.
3. Deploy Firestore rules, Storage rules, indexes and Cloud Functions.
4. Add seller subaccounts and their 20% percentage-charge configuration.
5. Configure the Paystack webhook URL.
6. Test with Paystack test keys and test subaccounts before enabling live payments.
7. Test avatar generation and FASHN try-on with a consenting test account and a saved front-view body reference.

Never use live Paystack keys for CI or test builds.
