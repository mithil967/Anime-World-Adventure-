# Anime World Adventure — Visual & Gameplay Direction

This document is based on the ten reference images in the companion repository:
https://github.com/mithil967/Anime-World-Adventure-Images

## Non-negotiable visual target

The target is a polished, colorful, stylized 3D anime-adventure world. It is NOT a primitive low-poly prototype.

### Environment
- A large tropical starter island surrounded by bright turquoise/blue ocean.
- Layered cliffs, beaches, rocky coves, green hills, dense trees and palms.
- A lived-in coastal village: varied houses, roofs, stairs, paths, docks, piers, boats and small harbor details.
- A volcano/mountain landmark visible beyond the jungle and village.
- Strong distance composition: foreground shoreline, readable mid-ground village, distant island/mountain silhouettes.
- Painterly/stylized materials, rich lighting, clear water, soft clouds and saturated but balanced colors.

### Player and camera
- Third-person camera behind and slightly above the player, framing the character against the world.
- A fully modeled anime-style hero with recognizable silhouette, hair, clothing, sword and animation.
- No capsule-only or block-person player in the presentation build.

### Combat
- Fast anime combat with readable sword swings, hit reactions, impact flashes and strong ability VFX.
- Elemental abilities must have distinct color and shape language; references include vivid purple lightning and bright green/blue energy.
- Effects should be timed to attacks, not static glowing decorations.

### Ocean and boss encounters
- The ocean is a playable space and a major part of the world, not a flat blue floor.
- Include ships/boats and a large sea-monster encounter with a readable boss silhouette, attack telegraphs, player response and hit feedback.
- The sea monster must be an actual modeled enemy, not a floating placeholder shape.

## First playable milestone

Build one carefully scoped vertical slice before expanding to multiple islands:
1. One detailed tropical harbor village island.
2. Third-person controllable anime hero.
3. Working sword combo and one polished elemental ability.
4. At least one enemy with health, damage, hit reaction and defeat.
5. A short boat/shore interaction and a sea-monster boss encounter.
6. Responsive mobile controls and a stable browser build on low-end Android.

## Technical quality gates

- Do not call primitive placeholder geometry a finished character, enemy, boat or boss.
- Do not add many empty islands instead of finishing one believable island.
- Keep draw calls, texture sizes, effects and geometry within a low-end Android budget.
- Test the actual deployed browser build on mobile before describing it as playable.
- APK export is a separate milestone and must be verified by a successful install/test, not merely by an uploaded artifact.

## Asset and copyright rule

Use original or properly licensed models, textures, animations and audio. The reference images define visual direction only; do not copy protected game assets.
