# Phase 4 — Visual Identity & Asset Manifest

## Brand

- **Name:** Zibble Lab — tagline **"Feed. Mutate. Snatch."**
- **Fantasy:** a neon slime laboratory run by goofy junior scientists; the creatures (Zibbles) are glossy, wobbly, expressive goo blobs that visibly mutate into bigger, wilder forms.
- **Style rules:** strong rounded silhouettes; huge expressive eyes; thick comic outlines; saturated teal / hot pink / purple with gold for rewards; chunky rounded UI; everything readable at a glance on a phone.
- **Why it stands out:** no current top-50 Roblox game owns the slime-lab look; the market leaders are gardens, forests, eggs, brainrots and generic labs. Zibble Lab's palette and creature silhouettes are deliberately different: green goo + magenta accents on a deep indigo world.

## Colour system (matches `Config.Colors` / `Config.Rarities`)

| Role | Hex | RGB |
|---|---|---|
| World background / UI backdrop | `#101226` | 16, 18, 38 |
| Panel | `#1C2040` | 28, 32, 64 |
| Panel light | `#2A305C` | 42, 48, 92 |
| Accent (teal) | `#00E6B4` | 0, 230, 180 |
| Accent 2 (hot pink) | `#FF5AA0` | 255, 90, 160 |
| Gold / coins | `#FFD246` | 255, 210, 70 |
| Text | `#F5F8FF` | 245, 248, 255 |
| Good | `#5AEB78` | 90, 235, 120 |
| Bad | `#FF5A5A` | 255, 90, 90 |
| Rarity: Common / Uncommon / Rare / Epic / Legendary / Mythic / Secret | `#AAB4C8` / `#5ADC78` / `#50A0FF` / `#BE6EFF` / `#FFA03C` / `#FF466E` / `#FF6EE6` | — |

**Type:** `FredokaOne` (Roblox built-in font) for every label and button — chunky, rounded, legible on small screens.

## Generated assets (Google Gemini, gemini.google.com, 2026-12-26)

All six images were generated with Gemini's image generator ("Nano Banana") from original prompts written for this project. They are **local files only — nothing has been uploaded to Roblox**. The files in `assets/` are high-quality captures of the generated images taken from the chat browser; full-resolution originals remain in the Gemini conversation ("Zibble Lab Art") and can be saved with the image's download (⋯ → Download) if the publisher wants the untouched PNGs.

| File | What it is | Where it belongs | Roblox upload notes |
|---|---|---|---|
| `assets/branding/icon_1024.jpg` | Game icon: goggles-wearing lime slime blob with potion flask on neon lab background | Game page icon, social avatar | Upload as 512×512 (square crop already centred) in Creator Hub → Creations → … → Icon. Also works as pass/product icon source (crop the creature) |
| `assets/branding/thumbnail_16x9.jpg` | Game thumbnail: lab-coated player carrying a crowned golden Zibble while a rival swings a slime swatter; "SNATCH!" comic caption | Game page thumbnail set (first thumbnail) | Upload at 1920×1080 in Creator Hub → Thumbnails. The "SNATCH!" caption and the Zibble sign sell the loop in one glance |
| `assets/keyart/zibble_lab_keyart.jpg` | Key art / logo lockup: "ZIBBLE LAB" logo, giant slime mascot, tagline "FEED - MUTATE - SNATCH" | Social posts, YouTube/TikTok covers, update banners, Discord | Not used in-game; use for marketing and the publish "About" artwork |
| `assets/concepts/creature_evolution_sheet.jpg` | Creature design line-up: 5 stages from tiny green blob to golden rainbow slime king | Art direction reference for future 3D models, update thumbnails | Reference only; species names/colours in-game follow `Config.Species` |
| `assets/concepts/environment_concept.jpg` | Environment concept: circular slime plaza with vat, snack kiosk, pod shop and neon lab plots | Art direction reference for map passes and marketing | Reference only; in-game map is built procedurally by `WorldService.build()` |
| `assets/promo/zibble_prime_hero.jpg` | Secret "Zibble Prime" hero art: golden rainbow slime king with crown, halo and wings over a pedestal | Launch promo, "secret found" clip thumbnails, update banner for the Prime event | Upload with the first "Zibble Prime discovered" community post |

### Prompts used (for regeneration and future updates)

1. **Key art** — "Vibrant video game key art for a Roblox game called ZIBBLE LAB. Big chunky 3D cartoon logo text in bright slime green and hot pink with thick outlines, above a giant cute goofy lime-green goo creature with huge eyes. Around it, small bright neon slime laboratories on a circular plaza with glowing pedestals, snack jars and purple and teal neon lights. Tagline: FEED - MUTATE - SNATCH. Exaggerated colorful funny cartoon 3D style, 16:9."
2. **Icon** — "App icon for a Roblox game called Zibble Lab: one cute glossy lime-green slime blob creature with big goofy eyes and a happy open mouth, wearing tiny lab goggles, a bright teal bubbling potion flask behind it, neon purple and hot pink laboratory background, thick bold outlines, centered square composition, no text."
3. **Thumbnail** — "Roblox game thumbnail, 16:9: blocky player in a lab coat runs toward the camera carrying a glowing golden crowned slime creature while another blocky player swings a glowing cyan slime swatter; pedestals with cute slime creatures, neon lab, big comic caption SNATCH! in the top left."
4. **Creature sheet** — "Five original slime creatures in a row showing evolution stages: tiny lime blob, sky-blue goo with cat ears, hot pink chomping slime with spikes, purple winged horned slime with halo, giant golden rainbow slime king with crown and three eyes; thick outlines, glossy 3D cartoon, no text."
5. **Environment** — "Wide-angle concept art of a slime laboratory plaza: central glowing green vat, snack kiosk, pod shop kiosk with green capsules, eight neon lab plots in a ring with pedestals and slime creatures; purple-blue night, teal and pink neon, blocky Roblox-style architecture, no text."
6. **Zibble Prime** — "Cute giant golden rainbow slime king creature with jeweled crown, glowing halo and small glassy wings, hovering over a glowing lab pedestal in a neon purple and teal laboratory, gold confetti, glossy 3D cartoon game art, 16:9, no text."

## In-game visual identity (procedural, no uploads required)

Everything the players see inside the experience is built in Luau so the place file works the moment it is opened in Studio:

- **World:** indigo ground, round plaza with a glowing slime vat centrepiece, 12 neon pillars, five colour-coded kiosks (Pod Shop, Snack Stand, Tier Up flame chamber, Trade Hub, How To Play), a three-board leaderboard wall, an event pedestal, and eight 54×54 neon lab plots with 10 pedestals each, collect pads, incubators, lock consoles, sentry posts and owner signs.
- **Zibbles:** procedural models per species (mesh type, body size, body/accent colours, 2–3 eyes) with stage-gated accessories (antenna, ears, horns, spikes, crown, halo, wings, crystal, flame, arms), size scaling (1×, 1.32×, 1.68×, 2.4×), gold highlight + sparkles for Golden Zibbles, and a Highlight for Zibble Prime.
- **Feedback:** neon beams for mutations, snatches, swats, sentry zaps and pod hatches; shield dome on locked/shielded labs; particle sparkles on the vat, flame accessory and pickups; toast stack, announcement banner, event banner and alert toasts.
- **UI:** chunky rounded panels with UIStroke outlines, FredokaOne type, gold coins, teal/pink accents, big thumb-friendly bottom action bar (Collect / Lock / Swat / Tier Up / Trade) and a right-hand nav column (Shop / Index / Daily / Ranks / Help), all built by `UIController.luau`.
- **Audio (placeholder):** built-in `rbxasset://sounds/electronicpingshort.wav` for UI clicks and alerts. Upload original SFX/music (manifest below) and swap the SoundIds for a full audio identity.

## Asset conversion / import workflow (for the publishing partner)

1. **Icons & thumbnails are ready as-is** (JPG, 1024² and 1344×756). Upload the icon (square, 512×512 recommended) and the thumbnail (1920×1080 recommended; the 16:9 source upscales cleanly or can be re-exported at full resolution from the Gemini conversation) in Creator Hub → Creations → Zibble Lab → Icon / Thumbnails.
2. **Pass & product icons:** Roblox asks for ≤ 512×512 images. Use the creature/concept art crops (or generate dedicated small icons with the same prompts + "game pass icon, single object on flat colour background"). Upload them when creating each pass/product.
3. **Optional in-game images:** after upload, copy the Roblox asset IDs and use them in `ImageLabel.Image` (e.g., replace the text logo in the Shop header) or Decal instances. No game code depends on uploaded images, so nothing breaks if they are added later.
4. **Audio:** upload 5–8 short SFX (UI click, coin collect, mutation pop, snatch alarm, swat, zap, hatch, event fanfare) + one 60–90 s looping ambient lab track, then replace the `rbxasset://` SoundIds in `UIController.luau` (UI/alert sounds) and add Sounds to the relevant events in `WorldService.luau` / `EventService.luau`.
5. **3D models (future):** the creature sheet and environment concept are the art direction for the "3D model pass" in the 30-day roadmap.

## Suggested future asset list (not yet generated)

| Asset | Use |
|---|---|
| Pass/product icons (5 passes + 8 products) | Creator Hub listings |
| 8–12 SFX + 1 ambient loop | Audio identity |
| Seasonal key art (Halloween "Slime Night", Winter "Frozen Lab", Valentine "Love Goo") | Update thumbnails and events |
| 6 social clip covers (9:16) | TikTok / Shorts uploads |
| Optional 3D creature models | Replacing procedural Zibbles after launch |

## Honest status

- Generated locally with Gemini: **yes** (6 images).
- Uploaded to Roblox: **no** — this requires the publishing partner's Creator Hub access; nothing in this repo should be read as "live assets".
- Used inside the running game: **no** — the experience uses procedural art so it runs with zero uploads; the images are branding, marketing and art direction.
