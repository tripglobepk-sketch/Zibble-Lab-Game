# Phase 8 — Publishing Handoff

This is everything the publishing partner needs to put **Zibble Lab** into Roblox Studio, test it and release it. Nothing here has been published; no claim in this repository says the game is live.

## 1. Deliverables map

| Requested | Where |
|---|---|
| Roblox Studio place file | `dist/ZibbleLab.rbxlx` (built by CI with Rojo 7.8.1 from `src/`; rebuild anytime with `rojo build default.project.json -o dist/ZibbleLab.rbxlx`) |
| Source scripts | `src/ReplicatedStorage/ZibbleShared/` (4 modules), `src/ServerScriptService/ZibbleServer/` (10 modules incl. `Main.server.luau`), `src/StarterPlayer/StarterPlayerScripts/ZibbleClient/` (2 scripts) |
| Assets | `assets/branding/` (icon, thumbnail), `assets/keyart/`, `assets/concepts/`, `assets/promo/` + manifest in `docs/05_visual_identity_and_assets.md` |
| Documented economy & monetization | `docs/03_economy_design.md`, `docs/04_monetization.md` |
| Testing report | `docs/07_testing_report.md` |
| Known limitations | `docs/10_known_limitations.md` |
| 30-day update roadmap | `docs/08_update_roadmap_30_days.md` |
| Market research & concept rationale | `docs/01_market_research.md`, `docs/02_concept_selection.md` |

## 2. Game page metadata

- **Title:** `Zibble Lab` (no "Roblox"/"Blox", one brand word, under 20 chars so Home tiles show it whole).
- **Tagline / short description:** `Feed. Mutate. Snatch.` — run your own slime lab, mutate Zibbles, snatch your friends'.
- **Genre:** Simulation (Tycoon). **Secondary tags:** pets, collecting, steal, cute, simulator, trading, slime.
- **Maturity:** Minimal (cartoon slime creatures, comic theft/swatting, no blood, no chat filtering we control beyond Roblox's).
- **Server size:** 8 players (8 plots).
- **Devices:** phone, tablet, desktop, console (default Roblox controls; all gameplay also via HUD buttons + ProximityPrompts).
- **Suggested long description (paste into the game details):**

```
Welcome to ZIBBLE LAB - Feed. Mutate. Snatch.

You are a junior scientist with your own slime lab. Hatch Zibbles from Pods, feed them snacks to mutate them into bigger, weirder, richer forms, and watch the coins roll in.

HOW TO PLAY
1. Tap your Zibble and press FEED to mutate it.
2. Collect your coins at the glowing Collect Pad.
3. Buy Pods in the Shop for new Zibbles - then feed them too!
4. Press LOCK to protect your lab, and build a Sentry to zap thieves.
5. Snatch Zibbles from unlocked labs, run home, and place them on your pedestals.
6. Swat thieves with your Slime Swatter to make them drop what they stole.
7. Tier Up at the Promotion Chamber for a permanent income multiplier and new Pods.
8. Complete the Zibble Index, claim your daily streak, and discover the secret ZIBBLE PRIME!

13 Zibble species - 37 forms - live lab events - secure trading - Trading Hub
Free to play, everything can be earned. Private servers supported.
```

- **Icon:** `assets/branding/icon_1024.jpg` (crop/upload 512×512).
- **Thumbnails:** `assets/branding/thumbnail_16x9.jpg` first (upload 1920×1080); add a second thumbnail later using `assets/promo/zibble_prime_hero.jpg`.
- **Gameplay video (Home feed boost):** record 25–35 s of real gameplay in Studio Play mode: hatch → feed → mutate → snatch chase → lock. Upload under Creator Hub → Placefile settings → Videos (Roblox's docs say no narration/trailers; show the real loop).
- **Badges (optional):** mirror the 25 in-game achievements from `Config.Achievements` as Roblox badges.

## 3. Studio setup (10 minutes)

1. Open `dist/ZibbleLab.rbxlx` in Roblox Studio (File → Open from File). The Workspace starts empty on purpose — the entire world is created by `WorldService.build()` when the server starts. Press **Play (F5)** and the world appears.
2. **Home → Game Settings → Security → Enable Studio Access to API Services** (needed for DataStores). Without it, in Studio only, the server falls back to an unsaved test profile and shows a toast.
3. In Play mode, check the Output window for red errors, then walk the checklist in `docs/07_testing_report.md` (P0 first).
4. Optional: test in Studio with **Local Server → 2–8 players** for snatching, trade, leaderboards and events.
5. To publish: **File → Publish to Roblox**, create the experience under the partner's account/group, paste the title/description, upload icon/thumbnails, and follow section 4 below for the 2026 publishing rules.

**Editing workflow:** change files in `src/` and rebuild with `rojo build` (or push to GitHub and let the Actions workflow rebuild `dist/ZibbleLab.rbxlx`). If you prefer editing inside Studio, note that a later `rojo build` overwrites the place with `src/`. Pick one source of truth per change.

## 4. 2026 publishing path (Roblox rules verified 2026-12; confirm in Creator Hub)

New public experiences launch to **age-checked 16+ players only**. To open Zibble Lab to Roblox Kids (5–8) and Select (9–15), the publisher's account must:

1. Be age-checked/verified and have 2-Step Verification enabled.
2. Complete the full Content Maturity & Compliance questionnaire with a **Minimal** (or Mild) rating.
3. Pay the refundable per-game fee (1,000 Robux at the time of research) **or** hold Roblox Plus / Premium for two consecutive months.
4. Reach **100 unique plays from highly engaged players within 60 days** (age-checked 16+ players with recent platform spend), then pass Roblox's evaluation (checked hourly in Creator Hub).
5. Until then, use **early testers** (invite up to 10 age-checked friends) to test in the Roblox app, and consider a Roblox ad with the "Engagement" goal to collect the 100 engaged plays (pause the ad once reached).

Other launch mechanics: share links are unlimited — create one per creator/channel for TikTok/YouTube; gameplay videos on Home lift RFY plays; social-media traffic "accelerates consideration" but only organic Home players count for RFY ranking (Roblox docs).

## 5. Monetization configuration (Creator Hub)

Create these exactly as named, then paste each Asset/Product ID into `src/ReplicatedStorage/ZibbleShared/Config.luau` (`PassIds` / `ProductIds`) and rebuild. IDs left at `0` show as "SOON" in-game and cause no errors.

**Passes** (Monetization → Passes):

| Key | Name | Suggested price | Pass ID slot |
|---|---|---|---|
| `vip` | VIP Lab | 399 R$ | `PassIds.vip` |
| `autocollect` | Auto Collector | 249 R$ | `PassIds.autocollect` |
| `snackclub` | Snack Club | 199 R$ | `PassIds.snackclub` |
| `steadyhands` | Steady Hands | 149 R$ | `PassIds.steadyhands` |
| `labguard` | Lab Guard | 299 R$ | `PassIds.labguard` |

**Developer products** (Monetization → Developer Products):

| Key | Name | Suggested price | Contents | Product ID slot |
|---|---|---|---|---|
| `coins_10k` | Pocket of Coins | 25 R$ | 10,000 Coins | `ProductIds.coins_10k` |
| `coins_60k` | Jar of Coins | 99 R$ | 60,000 Coins | `ProductIds.coins_60k` |
| `coins_400k` | Tank of Coins | 299 R$ | 400,000 Coins | `ProductIds.coins_400k` |
| `coins_2500k` | Vat of Coins | 799 R$ | 2,500,000 Coins | `ProductIds.coins_2500k` |
| `crate_spicy` | Spicy Crate | 49 R$ | Spicy Snack ×3 + Thunder Snack ×2 | `ProductIds.crate_spicy` |
| `crate_nebula` | Nebula Crate | 149 R$ | Thunder Snack ×3 + Nebula Snack ×2 | `ProductIds.crate_nebula` |
| `boost_2x` | 2x Coin Boost | 39 R$ | 15 minutes of 2× coins | `ProductIds.boost_2x` |
| `rainbow_snack` | Rainbow Snack | 149 R$ | 1 Rainbow Snack (turns Galacto into Zibble Prime) | `ProductIds.rainbow_snack` |

**Other settings:**

- **Private servers:** Creator Hub → Creations → Zibble Lab → Audience → Advanced Settings → Private Servers → enable; suggested 25–50 R$/month (or free). The in-game Coins tab has a "SET UP" button that calls `MarketplaceService:PromptVIPServerPurchase` inside `pcall`.
- **Paid random items:** none. Tick "No" on the paid-random-items questionnaire question (pods are bought with soft currency, and their odds are still displayed in the shop).
- **Free trials on passes:** disabled by default for new passes; enabling them is fine.
- **DataStores:** automatic (uses `ZibbleLab_Profiles_v1` and OrderedDataStore `ZibbleLab_TopCoins_v1`). No setup required. In a test universe, DataStores may take a few minutes to become available after first publish.
- **Product/pass icons:** when uploading, use square crops of the generated creature art (≤ 512×512).

## 6. What the publishing partner still has to do (cannot be done from this repo)

1. Open and smoke-test `dist/ZibbleLab.rbxlx` in Studio (run the P0 checklist).
2. Create the Roblox experience, upload icon/thumbnails/gameplay video, paste metadata.
3. Create the 5 passes + 8 products, paste IDs into `Config`, rebuild (or edit the Config ModuleScript in Studio).
4. Enable private servers; complete account verification/2FA and the content questionnaire; publish to 16+ and run early-tester sessions; reach the 100-engaged-player threshold and pass evaluation to open to all ages.
5. Optionally upload the generated branding and custom SFX (section "Asset conversion / import workflow" in `docs/05_visual_identity_and_assets.md`).
6. Optional: mirror the 25 in-game achievements as badges.

## 7. Post-launch

Follow `docs/08_update_roadmap_30_days.md`. Every number in the economy lives in `Config.luau`, so balance hotfixes are one-file changes plus a rebuild — no gameplay code rewrite.
