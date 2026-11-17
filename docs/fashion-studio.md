# FitCheck Fashion Studio

Tailor and fashion-designer accounts use the same FitCheck shell as customers. The Discover, My Twin, Try-on, Makers and Fit profile destinations remain available; a tailor account additionally sees the Studio destination.

## First implementation

- **Garment catalogue:** upload a finished garment photo, enter its title/category/description/price, record the intended size label and garment dimensions in centimetres or inches, and save model presentation/preview-quality preferences.
- **Customer marketplace:** active tailor products are read from `tailor_products` and shown alongside curated styles in Discover. Product detail pages show the saved size specification.
- **Design sketchbook:** draw with touch or mouse, undo/clear strokes and save the vector stroke data privately under the tailor's account.
- **Private client book:** store a client's name, optional phone number, measurements with a cm/in unit and fitting notes. Records are private to the owning account.
- **Shared customer experience:** tailors retain the same marketplace and customer fitting tabs.

## Firestore collections

- `tailor_products/{productId}` — published garment metadata, owner UID, size label, unit, size measurements and display-model preferences.
- `users/{uid}/client_book/{clientId}` — private customer measurement records and fitting notes.
- `users/{uid}/design_sketches/{sketchId}` — private freehand sketch strokes.

## Storage

Garment photos upload to `users/{uid}/garments/{productId}/main.jpg`. The owner-only upload rule currently accepts image files below 15 MB.

## Deploy security rules

After reviewing the rules, deploy them to the Firebase project used by FitCheck:

```bash
firebase deploy --only firestore:rules,storage
```

## Important capability boundaries

The current garment upload saves real product photography and the dimensions entered by the designer. The display-model settings are saved as product metadata, but they do not yet drive a calibrated 3D body mesh. The current Ara viewer still uses its supported preset outfits; it does not reconstruct the exact uploaded garment, stitch pattern pieces, simulate fabric physics or guarantee fit from the size chart. Those require a garment asset pipeline and a calibrated fitting engine.

Client measurement records are private to the tailor account under the current rules. A future client-sharing workflow should require explicit client consent and an auditable share/revoke permission rather than making these records public.
