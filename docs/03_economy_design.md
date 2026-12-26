# Phase 3 — Game Economy Design

Every number below is implemented in `src/ReplicatedStorage/ZibbleShared/Config.luau` (single source of truth). Values are design targets, not validated live-economy results — a live test should confirm them after launch (see Testing Report).

## 1. Currencies and stores

| Currency | How it is earned | How it is spent |
|---|---|---|
| **Coins** (soft) | Zibbles bank coins on pedestals (income/s); Index/achievement/daily rewards; insurance payouts; offline "Sleep Mode" (20 %, max 4 h); events | Pods, snacks, upgrades, Tier-Up requirement |
| **Snacks** (items) | Snack Stand (coins), daily rewards, Snack Storm / Golden Zibble events, Tier-Up gifts | Fed to Zibbles to mutate them |
| **Tier** (rebirth) | "Tier Up" after reaching a coin threshold | Never spent; raises income multiplier and unlocks pods/snacks |

No premium currency. Robux products grant fixed coins/snacks/boosts directly (transparent, no loot boxes).

## 2. Zibbles — species, rarity, evolution

Income = `baseIncome × stageMult × tierMult × upgradeMult × eventMult × (VIP ? 1.25 : 1)`. Stage multiplier: **Stage I ×1, Stage II ×3, Stage III ×9, Prime ×25** (Prime base 10,000 → 250,000/s).

| # | Species (I → II → III) | Rarity | Pod | Base /s | Feed II | Feed III |
|---|---|---|---|---|---|---|
| 1 | Blobbo → Gloopz → Blobzilla | Common | Basic | 2 | Berry | Crunch |
| 2 | Wubbo → Wubblor → Wubbolord | Common | Basic | 4 | Berry | Crunch |
| 3 | Spudsy → Spudster → Spud Titan | Common | Basic | 7 | Crunch | Bolt |
| 4 | Chompo → Chomper → Chompzilla | Uncommon | Wild | 15 | Crunch | Spicy |
| 5 | Zappi → Zapptric → Zapptron | Uncommon | Wild / Rare | 25 | Bolt | Thunder |
| 6 | Wingy → Wingston → Wingaroth | Rare | Rare | 60 | Bolt | Thunder |
| 7 | Gloopy → Gloopra → Gloopthulhu | Rare | Rare / Epic | 100 | Spicy | Nebula |
| 8 | Crysta → Crystalis → Crystara | Epic | Epic | 350 | Spicy | Thunder |
| 9 | Robbo → Robbot → Robbox | Epic | Epic / Legend | 600 | Bolt | Nebula |
| 10 | Ghosto → Ghostini → Ghostor | Legendary | Legend | 2,200 | Thunder | Nebula |
| 11 | Flamo → Flamio → Infernix | Legendary | Legend | 3,500 | Thunder | Nebula |
| 12 | Cosmo → Cosmix → Galacto | Mythic | Mythic (Tier 4) | 12,000 | Nebula | Nebula |
| 13 | **??? → ??? → ZIBBLE PRIME** (secret) | Secret | — | — | — | Rainbow (from Galacto) |

- Every Zibble hatches at Stage I. Feeding the listed snack mutates it one stage: model grows ~35 %, gains accessories/aura, name changes, an Index entry and a server announcement if it is a first discovery.
- Evolution is **deterministic**: the pedestal UI always shows the needed snack ("Needs: Thunder Snack ×1"). No paid randomness, no failed rolls.
- Zibble Prime is the chase item: only obtained by feeding a Rainbow Snack to Galacto (Stage III Cosmo). Rainbow Snacks come from Day-7 daily (×1), rare event drops, Tier-Up gifts at Tier 4+, or the Rainbow Snack product (149 R$).

### Pods (coins only — no Robux)
Odds are shown in the shop UI as percentages (transparency beyond policy minimum, since pods are bought with soft currency).

| Pod | Cost | Unlock | Contents (odds) |
|---|---|---|---|
| Basic Pod | 150 | start | Blobbo 60 %, Wubbo 30 %, Spudsy 10 % |
| Wild Pod | 1,200 | start | Spudsy 35 %, Chompo 40 %, Zappi 25 % |
| Rare Pod | 8,000 | Tier 2 | Zappi 40 %, Wingy 40 %, Gloopy 20 % |
| Epic Pod | 60,000 | Tier 3 | Gloopy 30 %, Crysta 45 %, Robbo 25 % |
| Legend Pod | 400,000 | Tier 4 | Robbo 40 %, Ghosto 35 %, Flamo 25 % |
| Mythic Pod | 3,000,000 | Tier 5 | Ghosto 25 %, Flamo 30 %, Cosmo 45 % |

A pod hatches in 2.5 s (wobble animation) and needs one free pedestal. Selling a pedestal Zibble refunds 50 % of pod cost + 40 % of snacks invested.

## 3. Snack Stand & recipes

| Snack | Price (coins) | Used for |
|---|---|---|
| Berry Snack | 40 | Blobbo/Wubbo II |
| Crunch Snack | 180 | Blobbo/Wubbo III, Spudsy II, Chompo II |
| Bolt Snack | 900 | Spudsy III, Zappi/Wingy II, Robbo II |
| Spicy Snack | 4,500 | Chompo III, Gloopy II, Crysta II |
| Thunder Snack | 25,000 | Zappi/Wingy/Crysta/Flamo II–III, Ghosto II |
| Nebula Snack | 150,000 | Gloopy/Robbo/Ghosto/Flamo III, Cosmo II–III |
| Rainbow Snack | 1,500,000 (Tier 4+) / daily / events | Galacto → **Zibble Prime** |

The stand shows owned counts and the recipe needed by any selected Zibble. Snack Club pass −25 %; "Snack Saver" upgrade −5 %/level (max 5, so free players reach −25 %). Cost never goes below 50 % of list.

## 4. Lab upgrades (coins, permanent across Tiers)

| Upgrade | Effect per level | Max | Cost formula (level n, 1-based) |
|---|---|---|---|
| Pedestal | Unlock one more pedestal slot | 8 (10 with VIP) | 500 × 4.6^(n−2) → 500, 2.3k, 10.6k, 48.6k, 224k, 1.03M, 4.73M |
| Fast Feeders | +10 % coin income | 20 | 600 × 1.55^(n−1) |
| Bigger Tank | +30 s tank capacity (base 120 s) | 10 | 500 × 1.5^(n−1) |
| Snack Saver | −5 % snack price | 5 | 1,000 × 2.2^(n−1) |
| Lock Timer | +15 s lock duration (base 60 s) | 3 | 2,500 × 2.5^(n−1) |
| Sentry | Unlock + zap faster (5 s → 3.5 s → 2.5 s) | 3 | 3,000 × 3^(n−1) |

Upgrade income multiplier = 1 + 0.10 × FastFeeders level. Tank capacity = 120 s + 30 s × Bigger Tank level (coins over the cap stay on the pedestal? No — once the tank is full, that pedestal stops producing until collected: this is the "come back to base" pressure, softened by Auto Collector pass).

## 5. Tier-Up (rebirth)

| From Tier | Coins required (current balance) | Tier multiplier after | Unlocks |
|---|---|---|---|
| 1 → 2 | 15,000 | ×1.5 | Rare Pod, 1 free pedestal, 1 Rainbow-tier gift set (Bolt+Spicy) |
| 2 → 3 | 150,000 | ×2.25 | Epic Pod, 1 free pedestal |
| 3 → 4 | 1,500,000 | ×3.375 | Legend Pod, 1 free pedestal, Rainbow Snack in stand, Tier-Up gives 1 Rainbow Snack |
| 4 → 5 | 15,000,000 | ×5.06 | Mythic Pod, 1 free pedestal |
| 5+ | ×10 each | ×1.5 each | Extra pedestals up to 10, bragging rights (global Tier board) |

Tier-Up **resets coins to 0 and clears pedestal Zibbles** (Index, upgrades, snacks, achievements and passes are kept). Requirement formula after Tier 5: 15,000,000 × 10^(tier−5).

## 6. Coin pacing check (design targets)

| Moment | Player has | Next goal | Expected time (estimate) |
|---|---|---|---|
| 0:00 | Starter Blobbo, 100 coins, 1 Berry snack | First mutation | ~15 s (feed) |
| 0:30 | Gloopz (6/s), second pedestal 500 coins | Buy Wild Pod | 1–2 min |
| 5:00 | 2–3 Zibbles, some Stage II, ~14–25/s | Rare Pod (8,000), upgrades | 5–8 min |
| 20:00 | 4–5 pedestals, Stage II–III, ~150–400/s | Tier 2 (15,000 coins) | 1–2 min away |
| 60:00 | Tier 2, Rare Pods, Stage III Rares, ~1–3k/s | Tier 3 (150,000) | 1–3 min |
| Day 2–3 | Tier 3, Epic Zibbles, Sentry, trade | Tier 4 (1.5M) | ~30–60 min of play |
| Week 1+ | Tier 4–5, Legend/Mythic, Index ~70–90 %, Prime hunt | Index 100 %, Prime, global board | weeks |

Pod payback periods (expected income, base Tier): Basic ~48 s, Wild ~82 s, Rare ~148 s, Epic ~178 s, Legend ~212 s, Mythic ~422 s before tier multiplier (≈125 s at Tier 5). Feeding is deliberately the highest-ROI action (Wingy III: +480/s for 25.9k coins ≈ 54 s payback), which teaches the core verb.

Fairness rules: (a) every coin faucet is server-computed; (b) no upgrade is purchasable with Robux; (c) coin products equal 10–20 minutes of active play at the relevant Tier — convenience, not a shortcut past the game; (d) no negative events destroy a player's coins or Zibbles; (e) theft never removes Index progress and pays 25 % insurance.

## 7. Daily rewards (7-day streak, resets after a missed UTC day)

| Day | Coins (× tierMult) | Items |
|---|---|---|
| 1 | 500 | Berry ×1 |
| 2 | 1,500 | Crunch ×1 |
| 3 | 4,000 | Bolt ×1 |
| 4 | 10,000 | Spicy ×2 |
| 5 | 30,000 | Thunder ×1 |
| 6 | 90,000 | Nebula ×1 |
| 7 | 250,000 | **Rainbow Snack ×1** + 10-minute 2× coin boost |

The streak shows a calendar strip in the Daily panel; the 7-day loop then repeats (Day 7 rewards every 7th consecutive day). Missing a day resets to Day 1.

## 8. Lab Index (permanent collection)

- 12 species × 3 stages + Zibble Prime = **37 entries**. Discoveries are permanent even if a Zibble is snatched or cleared. Unknown entries show "???" silhouettes, and each species card carries a hint.
- First discovery of a species pays a coin bonus (50 % of its pod cost: 75 to 1.5M).
- Index milestones at 9/18/28/37 entries: +3 % permanent income each (max +12 %; shown in HUD as "Index bonus").
- The first server-wide discovery of **Zibble Prime** triggers a global announcement.

## 9. Achievements (in-game, permanent, coin rewards)

22 achievements covering feeding, hatching, snatching, defending, trading, Tier progression, Index, income and daily streaks (e.g. "First Feed" +100 coins, "Snatch 10" +2 % permanent income, "Reach Tier 3" +25,000 coins, "Zibble Prime" +100,000 coins and +5 % income). Each is evaluated server-side from profile stats. They double as the badge list the publisher can mirror to Roblox badges.

## 10. Events (server-wide, every 4–6 minutes, last 60–120 s)

| Event | What happens | Why it matters |
|---|---|---|
| Snack Storm | 8–12 snacks (tier-appropriate mix) rain around the plaza; first to walk over one keeps it | movement + sharing + rare snack chase |
| Golden Zibble | A wild golden Stage-II Zibble appears on the plaza pedestal (it earns ×2 coins once claimed). Channel 3 s to claim it, then carry it home (slow) — anyone can swat you | the clip moment; also a comeback mechanic for players without a Spicy/Nebula snack |
| Mutation Beam | A beam hits one random occupied pedestal on the server and free-evolves that Zibble one stage | surprise reward, social announcement |
| Rush Hour | All coin income ×2 for 120 s | everyone rushes to collect/upgrade; natural session peak |

## 11. Anti-exploit & anti-inflation rules

- Server is the only writer of coins, snacks, Zibbles and Index; clients send intents only.
- Every remote: strict type checks, length checks, per-player rate limit (token bucket), distance checks for physical actions, ownership checks.
- Pedestal state is keyed by (ownerUserId, pedestalIndex); a Zibble is either on a pedestal, carried (one per player), in a trade, or hatched — never two places (single source of truth: the profile table).
- Tanks are computed server-side from `income × elapsed`, clamped by capacity; collecting adds to coins once and zeroes the tank.
- Save with a per-player session lock in `UpdateAsync` and a job id; stale locks (older than 5 min) can be stolen; `BindToClose` and periodic autosave (60 s); purchases recorded by `PurchaseId` to guarantee idempotent receipts.
- Trade is escrow-based: items leave both pedestals into a pending trade, both confirmations required, timeout 90 s returns everything.
- Coin faucets are bounded (tank caps) so AFK farming is limited; event boosts are short and server-clock based.
