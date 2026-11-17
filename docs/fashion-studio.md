# FitCheck Fashion Studio

Tailor and fashion-designer accounts use the same FitCheck shell as customers. Discover, My Twin, Try-on, Makers and Fit profile remain available; a tailor account additionally sees the Studio destination.

## Designer workspace

- **Garment catalogue:** upload a finished garment photo, enter its title/category/description/price, record the intended size label and finished garment dimensions in centimetres or inches, and save model presentation/preview-quality preferences.
- **Model and size preview:** the designer can set a display-model presentation, enter body dimensions and see a live Ara preview using the closest available outfit preset. Garment dimensions and display-model measurements are stored separately.
- **Customer marketplace:** active tailor products are read from `tailor_products` and shown alongside curated styles in Discover. Product detail pages show the saved size specification and open Try-on with the matching available outfit preset.
- **Design sketchbook:** draw with touch or mouse, undo/clear strokes and save sketch data privately under the tailor's account.
- **Private client book:** store a client's name, optional phone number, measurements with a cm/in unit and fitting notes. A client consent confirmation is required before saving.
- **Shared customer experience:** tailors retain the same marketplace and customer fitting tabs.

## Customer fit profile

The Fit profile stores measurements under `users/{uid}/measurements/profile`. Values are stored in canonical centimetres, with the selected display unit remembered separately. My Twin and Try-on stream the profile and pass supported dimensions to the web character engine.

## Try-on studio

The main Try-on screen offers garment presets, seven environments (studio, runway, walkway, fashion mall, garden, rooftop and gallery), pose controls, garment colour selection, and Fast/Balanced/High-detail model quality settings.

## Firestore collections

- `tailor_products/{productId}` — published garment metadata, owner UID, size label, unit, size measurements and display-model preferences.
- `users/{uid}/client_book/{clientId}` — private client measurement records and fitting notes.
- `users/{uid}/design_sketches/{sketchId}` — private freehand sketch strokes.
- `users/{uid}/measurements/profile` — customer body measurements stored in centimetres.

## Storage

Garment photos upload to `users/{uid}/garments/{productId}/main.jpg`. The owner-only upload rule currently accepts image files below 15 MB.

## Deploy security rules

After reviewing the rules, deploy them to the Firebase project used by FitCheck:

```bash
firebase deploy --only firestore:rules,storage
```

## Important capability boundaries

The current garment upload saves real product photography and dimensions entered by the designer. Display-model settings are saved as product metadata, but the Ara preview still uses supported preset outfits. It does not reconstruct the exact uploaded garment, stitch pattern pieces, simulate fabric physics or guarantee fit from the size chart. Exact listing-to-avatar garment fitting requires a 3D garment asset pipeline and a calibrated fitting engine.

The customer measurement profile feeds supported body dimensions into the web Ara character. Not every saved measurement maps to an independent Ara morph, and the preview is not a certified tailoring pattern or measurement guarantee. Customer body-scan AI inference and calibrated 3D reconstruction remain separate integrations.

Client measurement records are private to the tailor account under the current rules. A future client-sharing workflow should require explicit client consent and an auditable share/revoke permission rather than making these records public.
