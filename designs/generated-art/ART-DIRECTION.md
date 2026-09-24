# Destiny Lines artwork refresh

Created 2026-09-24 with the built-in image generation tool (not the CLI/API fallback).
Final production files are in `DestinyLines/Resources/Celestial.xcassets`:

- `CelestialMark.imageset/mark.png`: transparent brand emblem, used in headers and authentication.
- `AppIcon.appiconset/AppIcon-1024.png`: opaque app icon, mechanically resized to Apple's required 1024 square.
- `CelestialPalm.imageset/artwork.png`: transparent sculptural palm, used in home, scanner and reading results.
- `CelestialHero.imageset/artwork.png`: celestial hero, used in welcome and Destiny Pass.
- `CelestialJournal.imageset/artwork.png`: transparent journal illustration, used in empty history.

The excluded legacy carnival resource catalog remains untouched. Native SF Symbols remain for functional controls. No release version change, archive or TestFlight upload was made.

## Generation prompts

### Brand emblem
Use case: logo-brand. Create a finished premium iOS app brand symbol for Destiny Lines, a refined celestial palm reading app. Single centered symbol, genuine transparent background. An elegant anatomically recognizable upright open palm with exactly five fingers (thumb on left), beautifully balanced tapered champagne-gold strokes, three graceful palm creases, small four-point north star floating above middle fingertip, one thin incomplete orbital circle surrounding the hand. Sophisticated luxury editorial identity, precise smooth curves, understated warm gold #f6d365 and pale champagne, no cartoon, no occult letters, no text, no mockup, no border, no extra symbols, no glitter, no chunky fingers. Legible silhouette at 34px. Square 1024 canvas, generous 12% clear padding. Actual transparent alpha, not a checkerboard drawing.

### Sculptural palm
Use case: stylized-concept. Production illustration for premium celestial iOS palm-reading app Destiny Lines. One exquisite sculptural open right hand facing viewer, thumb on viewer left, exactly five anatomically correct gently spread fingers, complete palm and short wrist visible. Straight-on symmetric upright composition centered, fingertips at 8% height wrist ends at 92%, entire hand fits comfortably. Champagne gold satin bronze sculpture with finely engraved natural palm creases, delicate lifelike joints, museum-quality craftsmanship, soft warm highlights and deep muted plum shadows. Sophisticated fine art, calm luxurious celestial mood. Isolated on actual transparent alpha background, no circle, no halo, no stars, no text, no pedestal, no jewellery, no symbols or letters on skin, no scene, no border. Portrait canvas 1024x1536. This will have native animated light orbiting around it in an app, keep artwork clean and silhouetted.

### App icon
Reference: generated brand emblem above.

Use case: logo-brand. Adapt this reference brand emblem into the finished Destiny Lines iOS app icon. Preserve the same five-finger palm silhouette, palm creases, open circular orbit and four-point star. Simplify finger interior detailing so it reads clearly at small sizes, refined champagne gold metal on solid opaque midnight plum #15111f background, almost imperceptible warm central light. Center symbol occupying 72% of square canvas with generous breathing room. Beautiful crisp polished edges. Exact square 1024x1024 artwork, full bleed opaque background, no transparency, no rounded corners (iOS supplies those), no text, no border, no mockup.

### Celestial hero
Use case: stylized-concept. A premium editorial celestial illustration for Destiny Lines welcome and premium membership screens. Landscape 1536x1024 composition, one exquisitely sculpted satin champagne-gold open palm facing viewer, exactly five anatomically correct fingers, thumb left, elegant short wrist, hand centered occupying middle 45% width and 78% height. Thin gold astronomical orbital rings encircle the hand, one restrained four-point star above, sparse fine pinprick stars. Midnight plum #15111f background that fades to uniform #15111f on all four edges, subtle lavender haze behind the hand. Museum-quality sculptural craft, tasteful high-end celestial editorial art, beautiful negative space on left and right. No letters, no text, no symbols engraved on fingers, no tarot cards, no carnival, no frame, no photoreal human skin, no extra hands. Calm elegant luxurious lighting, delicate luminous rim light, gold not orange.

### Journal
Use case: stylized-concept. Single refined editorial illustration for Destiny Lines celestial palm reading journal empty state. A beautiful small closed midnight plum linen journal seen in three-quarter view, fine champagne gold page edges, tasteful gold embossed five-finger hand and four-point star on cover, one narrow gold ribbon bookmark. A thin elliptical gold orbit around journal, three tiny luminous stars. Premium sculptural product illustration, soft warm studio light, understated luxury craftsmanship. Isolated on genuinely transparent alpha background, square canvas, object centered occupying 75% canvas, no scene or floor, no words, no letters, no UI, no decorative border. Palette midnight plum #15111f and muted champagne gold #f6d365, subtle lavender shadows. No cartoon, no plastic.

## Motion

`PalmProcessingArtwork` is native SwiftUI, inspired by the sweeping halo in the supplied `analyzing_halo.mp4`. It combines generated palm artwork, an ascending/descending luminous ellipse, a revolving orbit and restrained moving points of light. It does not display a fabricated percentage or claim anatomical detection. Status follows existing preparation and AI request states. Motion pauses in inactive scenes and when Reduce Motion is enabled; the static artwork remains visible. The DEBUG-only `processing` route allows visual QA without a paid API request.
