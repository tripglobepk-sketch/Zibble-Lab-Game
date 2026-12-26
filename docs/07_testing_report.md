# Phase 6 — Testing & Quality Report

## What was actually run (automated, in GitHub Actions)

Workflow `.github/workflows/build.yml` runs on every push to `main`:

1. **Luau syntax check of every source file** with `luau-analyze` 0.751 (Roblox-independent parser). Result: **all files in `src/` and `tests/` parse with no `SyntaxError`**.
2. **Economy unit tests** (`tests/economy_tests.luau`, bundled by `tools/make_test_bundle.py` and executed with the standalone `luau` 0.751 CLI). Result: **276 assertions passed, 0 failed** (CI run 2026-12-26). Coverage:
   - Config integrity: 13 species, valid rarity/pod/snack references, pod weights sum to 100, 7 daily rewards, 25 achievements defined, 5 passes with ID slots, 8 products with ID slots, 6 tutorial steps, 4 events, index total 37.
   - Util: number/time formatting, clamp, deterministic weighted pick.
   - Economy: tier multipliers (1×, 1.5×, 2.25×, 3.375×), Tier-Up costs (15k → 150k → 1.5M → 15M → ×10), upgrade cost curves and max levels (free vs VIP pedestals), pod/snack pricing with Snack Club and discount floor, sell/insurance formulas, deterministic pod rolls, evolution chains including Cosmo III → Zibble Prime, income calculation (stage ×3/×9, gold ×2, Prime 250k/s, multipliers), total income, tank capacity, lock duration/cooldown, newbie shield, carry slowdown, sentry intervals, daily streak logic including day-7 Rainbow Snack + boost and missed-day reset, offline earnings (20 %, 4 h cap), achievement granting/idempotence/income bonuses, index milestones, profile sanitising of corrupt data, Zibble creation.
3. **Rojo 7.8.1 build**: `rojo build default.project.json -o dist/ZibbleLab.rbxlx` succeeds; the built place file is uploaded as a workflow artifact and committed to `dist/ZibbleLab.rbxlx` (6,000+ lines of XML containing every script).
4. Repeated builds on every commit; current status is visible on the repository's Actions tab.

## What was NOT run (and must be checked in Roblox Studio)

I have no Roblox Studio or live Roblox server in this environment. **No live playtest has been performed.** The following checklist is the manual test plan for the publishing partner (est. 45–60 minutes on desktop + one phone):

### P0 — must pass before release

| # | Test | Expected |
|---|---|---|
| 1 | Open `dist/ZibbleLab.rbxlx` in Studio, press Play (F5) | Server builds the world; player spawns in plot 1 with a Blobby and tutorial step 1 |
| 2 | Output window | No red errors from `ZibbleServer`, `ZibbleClient`, `ZibbleShared` |
| 3 | Feed: tap Zibble → panel → FEED | Snack consumed, model grows/changes name, toast, Index 1→2 |
| 4 | Collect: walk on Collect Pad and press COLLECT | Coins increase, tank resets, tutorial advances |
| 5 | Buy a Pod in Shop → Pods | Coins deducted, pod wobbles 2.5 s, hatches on a free pedestal |
| 6 | Lock button | Shield dome appears, LOCK shows timer, snatching that plot is blocked |
| 7 | Second player (Local Server, 2 players) | Both get separate plots; leaderboards list both |
| 8 | Snatch a neighbour's Zibble | Thief carries it overhead slower; owner gets toast + insurance; placing it in the thief's plot transfers ownership |
| 9 | Swat: equip Slime Swatter, tap near a carrier | Carrier drops it; it returns to the owner's pedestal |
| 10 | Upgrade Sentry + steal from that lab | Sentry beam, thief stunned ~1.5 s |
| 11 | Tier Up at 15,000 coins | Coins reset, tier 2, multiplier ×1.5, pedestal Zibbles cleared, free Blobbo granted, new pod tab entries unlocked |
| 12 | Daily reward | Claim once; second claim blocked; timer resets next UTC day |
| 13 | Enable API Services in Studio, rejoin | Coins, Zibbles, Index, upgrades persist; "welcome back" offline earnings appear after 2+ minutes away |
| 14 | Mobile phone test (Play on device/emulator) | HUD not overlapping, bottom bar buttons work, panels scroll, prompts appear, text readable |
| 15 | Trade (2 players, near each other) | Request → accept → offer → both confirm → Zibbles swap pedestals |
| 16 | Wait for an event (first at ~90 s) | Announcement banner + event works (snacks pickup / golden Zibble claim / mutation beam / 2× rush) |

### P1 — should pass, fix if cheap

| # | Test | Expected |
|---|---|---|
| 17 | Join a full 8-player server or 9th join | 9th player waits and is assigned a plot when one frees |
| 18 | Disconnect mid-hatch | Rejoin: pod cost refunded, no lost coins |
| 19 | Disconnect while carrying a stolen Zibble | Zibble returns to owner (or is kept/sold if owner left) |
| 20 | Spam-click BUY / FEED | No negative coins, no double purchases |
| 21 | Leave a plot while its owner is offline | Plot shows FREE PLOT, no Zibbles visible |
| 22 | Configure test Pass/Product IDs in a test universe | Pass grants perks after purchase; product receipt grants once and saves |

### P2 — polish checks

- UI spacing on small (360 px) and large (tablet) screens; tabs wrap acceptably.
- Particle/Highlight performance on a low-end Android device with 8 players and 10 pedestals each.
- Sound volume levels (built-in placeholder sounds).
- Announcement/event text length on narrow screens.

## Static review findings already fixed during development

- Index total corrected from 40 to the true **37 discoverable forms** (12 species × 3 stages + Zibble Prime), with milestones at 9/18/28/37.
- Missing closing block introduced during a UI edit (trade tab) was caught and fixed before the first CI run.
- Trade execution rewritten to use explicit offered-index sets for free-pedestal validation.
- Tab bar layout children were being duplicated on each panel render; now rebuilt cleanly with LayoutOrder on all rows.
- Added `tickWaiting` so a 9th player never gets stuck without a plot; added autosave every 60 s and stale-lock takeover (120 s).
- Tests bundle needed `Vector3`/`Color3`/`Enum` shims for the standalone Luau runtime (Config references them); added to `tools/make_test_bundle.py`.

## Honest limitations of this report

- Automated coverage is limited to syntax parsing of all files and functional unit tests of the shared economy module. Server/client behaviour, Roblox API usage, UI layout and networking are **unverified at runtime** until the Studio checklist above is executed.
- Any Roblox API behaviour differences in the live engine (e.g., `PromptVIPServerPurchase` signature, `luau-analyze` not knowing Roblox globals) should be confirmed in Studio; none of them can break unrelated systems because every marketplace call is wrapped in `pcall`.
- Performance estimates (≈850 static parts + up to ~110 Zibble models, 4 ticks/s server loop) are design calculations, not profiled numbers.
