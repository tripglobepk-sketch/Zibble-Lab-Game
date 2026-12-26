# Zibble Lab — Feed. Mutate. Snatch.

An original, playable Roblox game (Luau) built as a complete, publishing-ready project. Run your own slime lab: hatch Zibbles from pods, feed them snacks to mutate them along visible evolution chains, defend your pedestals from rival scientists, snatch theirs with locks, sentries and swatters, complete the Index, Tier Up for permanent multipliers, and hunt the secret **Zibble Prime**.

**Status:** complete project, **not published**. Automated CI verifies syntax, runs the economy unit tests and builds the place file; live Studio/play testing is documented but still to be performed by the publishing partner (see `docs/07_testing_report.md`).

## What is in the box

| Path | What it is |
|---|---|
| `dist/ZibbleLab.rbxlx` | Ready-to-open Roblox Studio place file (built by CI from `src/` with Rojo 7.8.1) |
| `src/` | All Luau source: shared config/economy, 10 server modules, client UI + controller |
| `default.project.json` | Rojo project (build locally with `rojo build default.project.json -o dist/ZibbleLab.rbxlx`) |
| `tests/economy_tests.luau`, `tools/make_test_bundle.py` | Pure-Luau economy test suite (run by CI with Luau 0.751) |
| `.github/workflows/build.yml` | CI: syntax check → tests → Rojo build → artifact + auto-commit of `dist/ZibbleLab.rbxlx` |
| `docs/01_market_research.md` | Phase 1 market intelligence (verified vs estimated, sources, insights) |
| `docs/02_concept_selection.md` | Five concepts scored, winner and why |
| `docs/03_economy_design.md` | Full economy, progression, pacing, rewards, events, anti-exploit |
| `docs/04_monetization.md` | Fair, policy-safe passes/products/private server plan + setup |
| `docs/05_visual_identity_and_assets.md` | Visual identity, colour system, asset manifest and import workflow |
| `docs/06_technical_architecture.md` | Architecture, authority model, anti-cheat review, performance notes |
| `docs/07_testing_report.md` | What was run (CI), what was not, manual Studio checklist |
| `docs/08_update_roadmap_30_days.md` | 30-day update and live-ops plan |
| `docs/09_publishing_handoff.md` | Title/description, icons, metadata, Studio steps, Creator Hub setup, 2026 publishing path |
| `docs/10_known_limitations.md` | Honest limitations and status |
| `assets/` | Six original images generated with Google Gemini: icon, thumbnail, key art, creature sheet, environment concept, Zibble Prime hero |

## The game in 10 seconds

1. Tap your Zibble → **FEED** → it mutates into a bigger, richer form (Stage I → II → III, ×3 / ×9 income).
2. **COLLECT** coins from pedestal tanks; buy pods, snacks and upgrades in the Shop.
3. **LOCK** your lab; build a Sentry; equip the Slime Swatter.
4. **SNATCH** a neighbour's Zibble (you slow down while carrying) and bring it home.
5. **TIER UP** at 15,000 coins for +50 % income and new pods, snacks and pedestal slots.
6. Complete the 37-form **Index**, keep your daily streak (day 7 = Rainbow Snack), trade safely at the Trade Hub, and chase the secret **Zibble Prime**.

## Quick start for the publishing partner

1. Open `dist/ZibbleLab.rbxlx` in Roblox Studio and press Play — the whole world is generated at server start (Home → Game Settings → Security → *Enable Studio Access to API Services* for DataStores).
2. Run the P0 checklist in `docs/07_testing_report.md`.
3. Follow `docs/09_publishing_handoff.md` for title/description, icon/thumbnail, passes/products IDs, private servers and the 2026 publishing path (16+ first, then 100 highly engaged players to reach all ages).
4. Optional but recommended: push to a GitHub repo and let the Actions workflow re-run the tests and rebuild the place file on every change.

## Repository & CI

Private GitHub repository created for this project: `https://github.com/tripglobepk-sketch/Zibble-Lab` — the `Build and test Zibble Lab` workflow runs on every push to `main`.

## Credits / IP

Original game design, code and art direction for this project. "Zibble", "Zibble Lab", all species, snack and event names are original. Generated images were created with Google Gemini from original prompts; no assets, maps, names or characters from other games are used.
