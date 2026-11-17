# FitCheck Avatar Emulator — 3D Asset Contract

## Current implementation boundary

The Avatar tab now contains a procedural Three.js 3D body scene in the Flutter mobile app. The torso mesh has real glTF-style relative morph attributes generated at runtime for shoulder width, chest/bust volume, waist width, hip width, thigh volume and body height. Flutter controls update those named morph influences through a JavaScript bridge. The browser build currently keeps the 2D silhouette fallback. This is a working 3D morph prototype, not yet a calibrated body scan, production anatomical asset, or garment-physics simulation.

The current `model_viewer_plus` renderer displays GLB assets and supports camera interaction, but its public scene-graph API does not expose a general morph-target weight setter. Do not claim that Flutter sliders reshape a 3D mesh until a renderer bridge or a renderer with morph-target support is integrated.

## Required production avatar asset

Deliver one optimized, licensed GLB body asset (or a matched masculine/feminine base pair) with:

- A neutral A-pose or relaxed T-pose, feet on a shared ground plane, centered at the origin.
- A consistent real-world scale in metres and documented height reference.
- A humanoid skeleton with stable, documented bone names.
- A single body mesh where practical, with clean topology and UVs.
- PBR skin material(s), neutral base skin tone and no baked lighting.
- Facial and body geometry suitable for the intended user age range; no sexualized proportions.
- Mobile-friendly geometry, textures and draw calls; target a compressed asset and validate on mid-range Android hardware.
- A clear licence permitting commercial use, modification and redistribution inside FitCheck.

## Required morph-target names

The model author must export these exact morph targets (or provide a signed mapping file if the authoring tool requires different names):

| Morph target | Normalized control | Intended effect |
|---|---|---|
| `shoulder_width` | 0–1 | Shoulder breadth |
| `chest_bust_volume` | 0–1 | Chest/bust volume |
| `waist_width` | 0–1 | Waist circumference proxy |
| `hip_width` | 0–1 | Hip breadth |
| `thigh_volume` | 0–1 | Upper-leg volume |
| `arm_volume` | 0–1 | Upper-arm volume |
| `calf_volume` | 0–1 | Calf volume |
| `body_height` | 0–1 | Proportion-safe height adjustment |

Morph targets must preserve skin continuity, avoid self-intersections and remain visually plausible at intermediate weights. Height should preferably be handled with a documented skeleton/proportion strategy rather than stretching the entire mesh.

## Fit profile mapping

- Store user-entered measurements in centimetres as the canonical unit.
- Convert display units only at the UI boundary.
- Keep measured values separate from estimated avatar parameters.
- Never infer a user's actual body measurements from a selected silhouette preset.
- A morph weight is a visual parameter, not a measurement and not a tailoring measurement.
- Keep the avatar profile private under the authenticated user's fit-profile namespace.
- Save a version and timestamp whenever the user confirms a profile update.
- Require explicit user approval before attaching a measurement snapshot to a tailor order.

## Runtime acceptance criteria

1. Each slider updates the corresponding named morph target while the user drags it.
2. The 3D preview remains interactive: orbit, zoom, front, side and back views.
3. Skin-tone changes update the body material without replacing the underlying geometry.
4. Body presentation switches only between compatible model assets; it must not silently load the same model for both options.
5. The user's settings survive app restart and are restored to the correct account.
6. Missing, invalid or incompatible assets show a graceful fallback and never pretend that 3D morphing succeeded.
7. Tests cover morph-weight clamping, measurement-unit conversion, serialization and profile ownership.
8. The final asset is validated with the Khronos glTF Validator and tested on real iOS and Android devices.

## Next engineering milestone

Select and license the production human base mesh, obtain its morph-target inventory, then implement the renderer bridge that maps the normalized avatar profile to those exact target names. The first procedural 3D morph runtime is now in place. Next replace its stylised generated body with a production anatomical mesh that exports the same morph target contract, then validate the target behaviour and visual quality on real Android and iOS devices.
