# Phase 3b — Monetization Design

Principles (informed by the 2026 market research):
- **Free-to-play is the complete game.** Every Zibble, every evolution, every Tier and Zibble Prime are reachable without Robux. Passes only speed up or decorate.
- **No paid random items.** Nothing bought with Robux is randomized, so Roblox's Paid Random Items policy (odds disclosure + PolicyService gating) is not triggered. Pods use coins and show their odds anyway.
- **No pressure prompts.** No countdowns next to a Buy button, no "limited time" scarcity for core items, no "unlock" wording on things the player doesn't own. Purchase UI always lists exact contents and price.
- **No pay-to-win combat.** Passes are capped conveniences (≤ +25 % income, capacity, carry speed) and cosmetics.
- **Prices are set by the publisher** in Creator Hub; the game reads IDs from one config table. No IDs are hard-coded claims of live products.

## 1. Game passes (one-time, permanent per account)

| Pass | Suggested price | Effect | Why it is fair |
|---|---|---|---|
| **VIP Lab** | 399 R$ | +25 % coins, 2 extra pedestal slots (max 10), gold name tag, golden Zibble skin toggle | Biggest bundle; matches genre norms (Steal a Brainrot VIP 375 R$), friends can still beat a VIP |
| **Auto Collector** | 249 R$ | Pedestal tanks bank straight into coins (still capped at tank capacity) | Saves walking; free players keep the Collect Pad + "Collect All" button |
| **Snack Club** | 199 R$ | 25 % off pods & snacks, +1 Berry Snack every 5 min (max 20 stored) | Pure convenience; Snack Saver upgrade gives free players the same discount |
| **Steady Hands** | 149 R$ | Carry slowdown while snatching drops from 40 % to 20 % | Slight edge in chases; defenders still have lock, Sentry and the swatter |
| **Lab Guard** | 299 R$ | Lock duration +30 s, lock cooldown −30 s, newbie shield 3 min | Defensive, self-only; no effect on other players' income |

All passes are checked server-side with `UserOwnsGamePassAsync` (cached, pcall-protected) and can be bought in-game from the Shop → Passes tab via `PromptGamePassPurchase`.

## 2. Developer products (repeatable, fixed contents)

| Product | Suggested price | Contents |
|---|---|---|
| Pocket of Coins | 25 R$ | 10,000 coins |
| Jar of Coins | 99 R$ | 60,000 coins |
| Tank of Coins | 299 R$ | 400,000 coins |
| Vat of Coins | 799 R$ | 2,500,000 coins |
| Spicy Crate | 49 R$ | Spicy ×3, Thunder ×2 |
| Nebula Crate | 149 R$ | Thunder ×3, Nebula ×2 |
| 2× Coin Boost (15 min) | 39 R$ | 15 min ×2 coins (does not stack with itself; extends) |
| Rainbow Snack | 149 R$ | 1 Rainbow Snack (also free from Day-7 streak, events, Tier-Up) |

Receipts are handled in `MarketplaceService.ProcessReceipt` with idempotent purchase-ID logging (last 30 IDs stored per profile), granted on the server, and always return `PurchaseGranted` once applied.

## 3. Private servers

Enabled in Creator Dashboard → Audience → Advanced Settings → Private Servers (suggested 25–50 R$/month; free is also fine). An in-game "Private Server" button in the Shop calls `MarketplaceService:PromptVIPServerPurchase()` inside a pcall so older clients fail gracefully. Useful for friends-only labs, classroom/parent play and creators recording clips. Note: players under 13 may be limited by parental settings (Roblox docs).

## 4. Cosmetics & identity (future-proofed)

The pass and skin system is built so seasonal cosmetic sets (lab themes, Zibble hats, name-tag styles) can be added as new passes or products without touching economy code. Zibble skins are visual-only.

## 5. What we deliberately do not do

- No paid loot boxes, spin wheels, or "lucky" random items.
- No energy systems, no pay-to-continue timers, no loss-of-progress threats.
- No selling gameplay power above the caps above; no "admin commands".
- No purchase prompt on the death screen; no countdown timers near prices.
- No cross-game sales.

## 6. Publisher setup checklist (requires Creator Hub access)

1. Publish the place, then open **Monetization → Passes** and create the five passes with the names above.
2. Open **Monetization → Developer Products** and create the eight products with exact names.
3. Copy each asset ID into `src/ReplicatedStorage/ZibbleShared/Config.luau` → `PassIds` and `ProductIds` (or set the same-named StringValues under `ReplicatedStorage.ZibbleShared` at runtime). IDs left at `0` are treated as "not configured": the UI shows "Coming soon" and the server skips ownership checks.
4. Enable private servers under **Audience → Advanced Settings**.
5. Optional: enable free trials on passes (new passes default to trials disabled).
6. Keep prices as listed unless the live economy tests suggest otherwise; price experiments should be documented in the update log.

## 7. Compliance notes for the questionnaire

- Paid random items: **No** (no Robux purchase results in a random item).
- Content maturity: **Minimal** (cartoon slime creatures, comic "snatch"/"swat", no blood, no chat we control beyond Roblox's own).
- Badges: optional mirrors of the 22 in-game achievements.
- Languages: strings are English; all UI text is generated by code, so localization can be added via Roblox's auto-translation.
