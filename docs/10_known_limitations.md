# Phase 8 — Known Limitations & Honest Status

## Current status

- **Built and packaged:** yes — Luau source, Rojo project, CI-tested economy logic, `dist/ZibbleLab.rbxlx`, docs, generated branding art.
- **Published on Roblox:** **no**.
- **Played in Roblox Studio / on a live server:** **no** (no Studio in this environment). Everything runtime-related is documented in `docs/07_testing_report.md` with a manual checklist.
- **Assets uploaded to Roblox:** **no** — generated images are local files; the in-game world and UI are procedural so the place works without uploads.

## Technical limitations

1. **No live runtime test.** Syntax of all 25 Luau files is verified with `luau-analyze`, and the shared economy module is unit-tested on the standalone Luau CLI, but server/client Roblox API behaviour, UI layout and multiplayer sync have not been executed. Expect possible small Studio-only fixes (most likely UI spacing on some screen sizes or a Roblox API nickname).
2. **UI layout is code-generated and visually unverified.** Panels use scale-based layout with size constraints, but exact spacing on very small phones (under 360 px wide), tablets and console prompts should be checked visually. Buttons remain large and scrollable content prevents overflow.
3. **Placeholder audio.** Only built-in `rbxasset://sounds/electronicpingshort.wav` is used (clicks, alerts). No music, no custom SFX until the partner uploads sounds.
4. **Procedural art only in-engine.** Zibbles are built from anchored parts and SpecialMesh primitives; the Gemini images are branding/concepts, not in-game decals. No 3D models, textures or animation rigs.
5. **No custom animations.** Zibbles are static models; movement feedback is beams, highlights, particles, size/colour changes and pod wobble.
6. **Character movement** uses standard Roblox controls; no custom controller, camera or mobile thumbstick UI beyond the default Roblox touch controls + HUD buttons.
7. **Pass/product IDs default to 0.** Purchases are disabled ("SOON") until the publisher creates the items and fills `Config.PassIds` / `Config.ProductIds`. `PromptVIPServerPurchase` is wrapped in `pcall` because its signature may differ across client versions; if unavailable, the button does nothing harmful.
8. **Global leaderboard depends on OrderedDataStore** and on `Players:GetNameFromUserIdAsync` (pcall); if Roblox throttles either, the global list is temporarily empty or shows "Player <id>" names. Server boards are unaffected.
9. **Session lock edge cases.** The DataStore session lock (120 s stale timeout, refreshed every 60 s by autosave) protects against duplicate saves in normal operation. A server crash right after a save, a Roblox DataStore outage, or rejoining within 2 minutes of a crash can show the "data is locked" kick; retrying after ~2 minutes resolves it. Roblox's `UpdateAsync` is not a distributed transaction; this is a lightweight custom lock, not ProfileService.
10. **8-player servers.** Server size is set to 8 in the place; a 9th player waits in a queue (`tickWaiting`) until a plot frees. Roblox can rarely overfill a server briefly; the queue handles it.
11. **Trade constraints.** One trade at a time per player, up to 3 Zibbles per side, 90 s timeout, both players must be within ~34 studs and online; offered tanks are banked to their owner at execution. No trading of coins/snacks (deliberate, reduces scam/dupe risk).
12. **Snatch edge cases.** If a thief leaves the server while carrying and the owner is also gone, the Zibble is saved into the thief's lab (if room) or auto-sold. If the owner has no free pedestal when a Zibble is returned by a swat, it is auto-sold to the owner at sell value. These are deliberate, documented fallbacks.
13. **Events run only while a server is active** and start ~90 s after server start, then every 3.5–5.5 minutes. Golden Zibble is removed when its event ends unclaimed; a claimed Golden Zibble stays carried until placed (even after the event ends).
14. **No localization.** All strings are English in code; Roblox auto-translation can cover the UI text.
15. **Index display for the secret species** shows three "???" placeholders followed by Zibble Prime (the real entry count is 1 for Prime; total 37).

## Design & product limitations to be aware of

1. **Balance is theory, not telemetry.** Pacing targets in `docs/03_economy_design.md` are calculations. First-day analytics (tutorial completion, Tier 2 time, snatch frequency, pod mix) should drive a balance pass in week 1 — every value is in `Config.luau`.
2. **"Snatch" is deliberately softened** (insurance, newbie shield, kept Index, 8 s protections, returning swats). If the launch audience wants harsher PvP, tune `Config.InsuranceRate`, `Config.PlaceProtectSeconds` and shield durations first; don't remove protections in the first week.
3. **Market data is a snapshot (2026-12-26)** from public trackers and official Roblox communications; chart positions and trends change daily.
4. **Revenue projections:** none are claimed. Third-party revenue estimates exist for other games and were not used as promises for this one.
5. **Name check is best-effort.** "Zibble Lab" returned no known Roblox game in a web search on 2026-12-26, but Roblox names are not unique and trademark clearance is the publisher's responsibility.

## Policy / audience notes (2026 rules)

- New games are open to **age-checked 16+ players only** until the publisher completes verification, the full content questionnaire, the refundable fee (or Plus/Premium) and reaches **100 plays from highly engaged players within 60 days**, then passes evaluation. This is a platform gate outside the game code; the partner must plan for it (early testers, ads with the engagement goal, community clips).
- No paid random items → no odds-disclosure or `PolicyService` obligation for Robux purchases; pod odds are shown anyway.
- No countdown-timed purchase prompts, no "limited time" scarcity for core items, no pay-to-win admin tools.
- The experience collects no personal data itself; only Roblox-provided DataStore profile data keyed by UserId.
