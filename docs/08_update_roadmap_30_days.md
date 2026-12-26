# Phase 7 — 30-Day Post-Launch Update Roadmap

Design principle from the market research: **events and updates reskin or extend the loop players already know** (Grow a Garden's weather, Steal An Egg's new biomes). Nothing below replaces the core loop; every item adds new reasons to feed, mutate, defend and show off. Dates assume launch on Day 0; adjust to the actual publish date. Milestones are also listed on the project's in-app roadmap so they can be started from the chat.

## Week 1 (Days 1–7): Launch & stabilise

| Day | Item | Type | What ships |
|---|---|---|---|
| 0 | **Launch build** | Release | Zibble Lab v1.0 (this repository): 13 species, 37 Index forms, 8 labs, 4 events, trade, Tier-Up, 5 passes, 8 products |
| 1–2 | **Launch hotfix watch** | Balance / QA | Monitor first-day analytics: first-play bounce, tutorial completion, Tier 2 reach time, snatch frequency, average coins/s. Tune `Config` numbers (no code rewrite needed) for any bottleneck found in the Studio checklist |
| 2–3 | **Uploaded branding pass** | Presentation | Upload icon, thumbnail, pass/product icons and a gameplay video to the game page; replace placeholder UI sounds with uploaded SFX (see asset manifest). Roblox's Home feed rewards a real gameplay video |
| 3–4 | **First clip wave** | Marketing | Post 6–10 vertical clips from real gameplay: first mutation, a lock-defence, a swat, a Golden Zibble steal, a Tier-Up, the Zibble Prime reveal. Exact name "Zibble Lab" on screen + caption + share link in bio |
| 5–7 | **"Snack Shop Refresh"** | Feature (small) | Rotating stock in the Snack Stand: one random rare snack appears for 5 minutes every ~15 minutes, announced in the server. Adds the proven "restock anticipation" hook without paid randomness |
| 7 | **Week-1 community event** | Community | "Lab of the Week": screenshot contest in the group/Discord for the best-looking lab; winners get an in-game title tag next update |

## Week 2 (Days 8–14): New collectibles & first seasonal beat

| Day | Item | Type | What ships |
|---|---|---|---|
| 8–10 | **+4 species (New species wave 1)** | Collectibles | 4 new Zibbles with 3 stages each (12 new Index forms, Index total → 49): "Cacto" (prickly rare), "Slushy" (ice slime), "Buzzy" (bee-striped), "Chroma" (rainbow legendary). New snacks "Frost Snack" and "Honey Snack"; two new pods |
| 10–12 | **Mutation Lab machine** | Progression depth | A new plot upgrade: a Mutation Lab where two duplicate Zibbles can be fused into one Zibble with a random *cosmetic* pattern (stripes, stars, galaxy) that adds 10–25 % income. Cosmetic only, coins only, odds shown |
| 12–14 | **Buddy Play bonus** | Social / co-play | Intentional co-play boost: when two players trade in the same server, both get a 10-minute +10 % coin buff. Rewards the co-play signal Roblox's algorithm measures |
| 14 | **First balance pass** | Balance | Re-tune pod payback, Tier thresholds and Titanium/ Nebula snack prices from live analytics; publish patch notes in the game description |

## Week 3 (Days 15–21): Competitive layer & limited-time event

| Day | Details |
|---|---|
| 15–18 | **Zibble Cup leaderboard event (limited time)**: a dedicated in-world board ranks labs by income gained during the event window; top 3 get a gold lab sign and a crown accessory for one Zibble. Server-scoped + global top 10 |
| 18–21 | **"Goo Tide" seasonal mini-event (repeatable framework)**: for 30 seconds every ~10 minutes, slime floods the plaza and a rare "Tide Pod" (free, coins-only) floats in the centre; the first player to carry it home hatches a Tide-variant Zibble. Reuses the Golden Zibble carry contest, so no new systems |
| 19–21 | **Daily Quests** | 3 rotating daily tasks (feed 5 Zibbles, snatch 1 Zibble, collect 3 tanks, complete a trade) that pay coins + one snack. Designed as a free season-pass spine for future months |

## Week 4 (Days 22–30): Depth, retention & the next content beat

| Day | Item | What ships |
|---|---|---|
| 22–25 | **Lab Themes (cosmetics)** | 4 purchasable/earnable lab floor & neon colour themes (Candy, Toxic, Space, Winter); VIPs get one free theme. Purely visual, persisted in profile |
| 24–26 | **Second species wave + new secret** | 3 more species and a second secret evolution ("Zibble Omega") discovered by feeding a new "Void Snack" to a Stage III Ghosto; global announcement, Index total grows |
| 26–28 | **Season 1 free/pass track** | 30-tier free quest track built on the Daily Quest system; optional premium lane with cosmetic rewards only (no paid power, no paid randomness). New developer product: "Season 1 Pass" (fixed contents listed up front) |
| 28–30 | **Halloween-ready Seasonal Switch** | Config-driven seasonal theme flag (decor colours, event names, limited cosmetic skins) so the lab can flip to "Slime Night" for Halloween / "Frozen Lab" for winter with a small update. First seasonal content drop goes live |

## Always-on live-ops cadence (after Day 30)

- **Weekly:** one new species, pod, or secret; one clip batch; analytics review.
- **Bi-weekly:** limited-time event reskin (Tide, Meteor, Blizzard, Brainrot-style cross-over parody without using others' IP).
- **Monthly:** new Tier-5+ reward, new upgrade branch (e.g., "Auto-Feed Hand" — coins-only), balance pass, quality-of-life.
- **Seasonal:** full theme switch via Config + new key art generated with the same visual identity.

## Metrics to watch (Roblox Creator Analytics)

| Signal | Why | Target direction |
|---|---|---|
| First play bounce rate (RFY signal) | Whether new players understand within seconds | Keep low; tutorial step 1 completion > 70 % |
| Play-through rate / qualified sessions | Home-feed ranking driver | Rising week over week |
| Play days per user (D1 / D2–7 / D8–28) | 28-day retention window is the 2026 RFY focus | D1 ≥ 25 %, D7 ≥ 8 % probes for a new game |
| Intentional co-play days | Trade and events should lift this | Increase after Buddy Play and Trade Hub visibility |
| Spend days / Robux spent | Monetization health | Stable, no spike that correlates with churn |
| Tier-Up funnel | Progression pacing | Tier 2 reached in first session by most players |

## Deliberate non-goals (to protect the audience)

- No paid random items / loot boxes / spin wheels.
- No energy systems or purchase-pressuring countdowns.
- No trading for Robux; trading stays Zibble-for-Zibble, server-validated.
- No copy of another game's characters, names, maps or branding.
