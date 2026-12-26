-- Zibble Lab economy unit tests (pure Luau, run with the `luau` CLI).
-- The test bundle wraps Config, Util and Economy module bodies so that
-- `Config`, `Util` and `Economy` are in scope here.

local passed = 0
local failed = 0

local function expect(cond: any, msg: string)
	if cond then
		passed += 1
	else
		failed += 1
		print("FAIL: " .. msg)
	end
end

local function approx(a: number, b: number): boolean
	return math.abs(a - b) < 1e-6
end

local ZERO_CTX = { tierMult = 1, upgradeMult = 1, indexMult = 1, achMult = 1, vipMult = 1, eventMult = 1 }

-- 1. Config integrity ---------------------------------------------------------

expect(#Config.SpeciesOrder == 13, "13 species configured")
local totalIndex = 0
for _, species in ipairs(Config.SpeciesOrder) do
	local sp = Config.Species[species]
	expect(sp ~= nil, "species exists: " .. species)
	if sp then
		expect(Config.Rarities[sp.rarity] ~= nil, "rarity valid for " .. species)
		expect(Config.Pods[sp.pod] ~= nil, "pod valid for " .. species)
		expect(Config.Snacks[sp.needs[1]] ~= nil and Config.Snacks[sp.needs[2]] ~= nil, "needs snacks exist for " .. species)
		expect(type(sp.baseIncome) == "number" and sp.baseIncome > 0, "baseIncome positive for " .. species)
		totalIndex += (species == "prime") and 1 or 3
	end
end
expect(totalIndex == 37 and Config.IndexTotal == 37, "index total is 37")

for _, podId in ipairs(Config.PodOrder) do
	local pod = Config.Pods[podId]
	local sum = 0
	for _, entry in ipairs(pod.odds) do
		sum += entry[2]
		expect(Config.Species[entry[1]] ~= nil, "pod species exists: " .. tostring(entry[1]))
	end
	expect(sum == 100, "pod odds sum to 100: " .. podId)
end

expect(#Config.DailyRewards == 7, "7 daily rewards")
for day, reward in ipairs(Config.DailyRewards) do
	expect(reward.coins > 0, "daily coins day " .. day)
end

for _, key in ipairs(Config.PassOrder) do
	expect(Config.Passes[key] ~= nil, "pass def exists: " .. key)
	expect(Config.PassIds[key] ~= nil, "pass id slot exists: " .. key)
end

for _, product in ipairs(Config.Products) do
	expect(Config.ProductIds[product.key] ~= nil, "product id slot exists: " .. product.key)
	expect(product.robux > 0, "product price positive: " .. product.key)
	if product.grant.snacks then
		for snackId in pairs(product.grant.snacks) do
			expect(Config.Snacks[snackId] ~= nil, "product snack exists: " .. snackId)
		end
	end
end

for _, id in ipairs(Config.AchievementOrder) do
	expect(Config.Achievements[id] ~= nil, "achievement def exists: " .. id)
end
expect(#Config.AchievementOrder == 25, "25 achievements")

for i = 0, Config.TutorialMax do
	expect(type(Config.Tutorial[i]) == "string", "tutorial step " .. i)
end

for _, id in ipairs(Config.EventOrder) do
	expect(Config.Events[id] ~= nil, "event def exists: " .. id)
end

-- 2. Util helpers -------------------------------------------------------------

expect(Util.formatNumber(999) == "999", "formatNumber 999")
expect(Util.formatNumber(1000) == "1.00K", "formatNumber 1000")
expect(Util.formatNumber(1500) == "1.50K", "formatNumber 1500")
expect(Util.formatNumber(1234567) == "1.23M", "formatNumber 1.23M")
expect(Util.formatNumber(2000000000) == "2.00B", "formatNumber 2B")
expect(Util.formatTime(45) == "45s", "formatTime seconds")
expect(Util.formatTime(90) == "1m 30s", "formatTime minutes")
expect(Util.formatTime(3600) == "1h 00m", "formatTime hours")
expect(Util.clamp(5, 1, 3) == 3 and Util.clamp(-1, 0, 10) == 0, "clamp")
expect(Util.weightedPick({ { "a", 50 }, { "b", 50 } }, function() return 0.0 end) == "a", "weightedPick low")
expect(Util.weightedPick({ { "a", 50 }, { "b", 50 } }, function() return 0.75 end) == "b", "weightedPick high")

-- 3. Tier and upgrade formulas -------------------------------------------------

expect(approx(Economy.tierMultiplier(1), 1), "tier 1 mult")
expect(approx(Economy.tierMultiplier(2), 1.5), "tier 2 mult")
expect(approx(Economy.tierMultiplier(3), 2.25), "tier 3 mult")
expect(approx(Economy.tierMultiplier(4), 3.375), "tier 4 mult")
expect(Economy.tierUpCost(1) == 15000, "tier up cost 1")
expect(Economy.tierUpCost(2) == 150000, "tier up cost 2")
expect(Economy.tierUpCost(3) == 1500000, "tier up cost 3")
expect(Economy.tierUpCost(4) == 15000000, "tier up cost 4")
expect(Economy.tierUpCost(5) == 150000000, "tier up cost 5 (x10)")
expect(Economy.upgradeCost("pedestal", 0, false) == 500, "pedestal cost 1")
expect(Economy.upgradeCost("pedestal", 1, false) == 2300, "pedestal cost 2")
expect(Economy.upgradeCost("pedestal", 6, false) == nil, "pedestal max free")
expect(Economy.upgradeCost("pedestal", 7, true) ~= nil, "pedestal vip level 8 exists")
expect(Economy.upgradeCost("pedestal", 8, true) == nil, "pedestal max vip")
expect(Economy.upgradeCost("income", 0, false) == 600, "income cost 1")
expect(Economy.upgradeCost("income", 20, false) == nil, "income max")
expect(Economy.upgradeCost("bogus", 0, false) == nil, "unknown upgrade")

-- 4. Feeding / evolution chains -------------------------------------------------

local function zb(species: string, stage: number, gold: boolean?): any
	return { id = "t", species = species, stage = stage, gold = gold == true, podCost = 150, snackSpent = 0 }
end

local s1, r1, n1 = Economy.nextFeed(zb("blobbo", 1))
expect(s1 == "berry" and r1 == "blobbo" and n1 == 2, "blobbo feed 1")
local s2, _, n2 = Economy.nextFeed(zb("blobbo", 2))
expect(s2 == "crunch" and n2 == 3, "blobbo feed 2")
expect(Economy.nextFeed(zb("blobbo", 3)) == nil, "blobbo maxed")
local s3, r3, n3 = Economy.nextFeed(zb("cosmo", 3))
expect(s3 == "rainbow" and r3 == "prime" and n3 == 4, "cosmo stage 3 -> zibble prime")
expect(Economy.nextFeed(zb("prime", 4)) == nil, "prime maxed")
expect(Economy.displayName("prime", 4) == "Zibble Prime", "prime display name")
expect(Economy.displayName("blobbo", 2) == "Gloopz", "blobbo stage 2 name")
expect(Economy.displayName("nope", 1) == "???", "unknown species name")

-- 5. Income -------------------------------------------------------------------

expect(Economy.incomeFor("blobbo", 1, false, ZERO_CTX) == 2, "blobbo I income")
expect(Economy.incomeFor("blobbo", 3, false, ZERO_CTX) == 18, "blobbo III income (x9)")
expect(Economy.incomeFor("blobbo", 1, true, ZERO_CTX) == 4, "gold zibble x2")
expect(Economy.incomeFor("cosmo", 3, false, ZERO_CTX) == 108000, "galacto income")
expect(Economy.incomeFor("prime", 4, false, ZERO_CTX) == 250000, "zibble prime income")
expect(approx(Economy.incomeFor("blobbo", 1, false, { tierMult = 1, upgradeMult = 1.25, indexMult = 1, achMult = 1, vipMult = 1, eventMult = 1 }), 2.5), "income applies upgrade mult")
expect(Economy.incomeFor("unknown", 1, false, ZERO_CTX) == 0, "unknown species income 0")

local profile = Economy.newProfile(1000)
expect(profile.coins == 100 and profile.tier == 1 and profile.snacks.berry == 1, "new profile defaults")
expect(profile.stats.plays == 1, "new profile plays")
profile.slots[1] = zb("blobbo", 1)
profile.slots[2] = zb("wubbo", 2)
expect(Economy.totalIncome(profile, ZERO_CTX) == 14, "total income sums slots")

-- 6. Pricing and discounts ------------------------------------------------------

expect(Economy.snackPrice("berry", Economy.newProfile(1), {}) == 40, "berry base price")
expect(Economy.snackPrice("berry", { upgrades = { discount = 5 } }, { snackclub = true }) == 20, "snack price floor at 50%")
expect(Economy.snackPrice("berry", { upgrades = { discount = 5 } }, {}) == 30, "snack discount upgrade 25%")
expect(Economy.podPrice("basic", {}) == 150, "pod base price")
expect(Economy.podPrice("basic", { snackclub = true }) == 112, "snack club pod discount")
expect(Economy.snackPrice("nope", {}, {}) == 0, "unknown snack price 0")

-- 7. Sell / insurance ----------------------------------------------------------

expect(Economy.sellValue({ podCost = 8000, snackSpent = 90000 }) == 40000, "sell value formula")
expect(Economy.insuranceValue({ podCost = 8000, snackSpent = 90000 }) == 24500, "insurance formula")
expect(Economy.sellValue(nil) == 0, "sell value nil safe")

-- 8. Pod randomness (deterministic) ----------------------------------------------

expect(Economy.randomPodSpecies("basic", function() return 0.0 end) == "blobbo", "basic pod 0.0 -> blobbo")
expect(Economy.randomPodSpecies("basic", function() return 0.65 end) == "wubbo", "basic pod 0.65 -> wubbo")
expect(Economy.randomPodSpecies("basic", function() return 0.95 end) == "spudsy", "basic pod 0.95 -> spudsy")
expect(Economy.randomPodSpecies("bogus", function() return 0.5 end) == nil, "unknown pod nil")

-- 9. Daily streak ------------------------------------------------------------------

local day = 100
local NOW = day * 86400 + 100
local p = Economy.newProfile(NOW)
local st = Economy.dailyState(p, NOW)
expect(st.canClaim and st.nextDay == 1 and st.projectedStreak == 1, "day 1 daily state")
local reward = Economy.claimDaily(p, NOW)
expect(reward ~= nil and reward.day == 1 and reward.coins == 500, "day 1 reward")
expect(p.coins == 600, "day 1 coins added")
expect(p.snacks.berry == 2, "day 1 berry added")
expect(p.daily.streak == 1, "streak 1")
expect(Economy.claimDaily(p, NOW) == nil, "cannot claim twice")
local st2 = Economy.dailyState(p, NOW + 86400)
expect(st2.canClaim and st2.nextDay == 2 and st2.projectedStreak == 2, "day 2 projected")
local reward2 = Economy.claimDaily(p, NOW + 86400)
expect(reward2 ~= nil and reward2.day == 2 and p.daily.streak == 2 and p.snacks.crunch == 1, "day 2 claim")
-- missing a day resets the streak
local p3 = Economy.newProfile(NOW)
p3.daily.lastDay = day
p3.daily.streak = 5
local st3 = Economy.dailyState(p3, (day + 2) * 86400 + 50)
expect(st3.canClaim and st3.projectedStreak == 1 and st3.nextDay == 1, "missed day resets streak")
-- day 7 gives the rainbow snack + boost
local p7 = Economy.newProfile(NOW)
p7.daily.lastDay = day + 5
p7.daily.streak = 6
local t7 = (day + 6) * 86400 + 50
local st7 = Economy.dailyState(p7, t7)
expect(st7.nextDay == 7, "day 7 projected")
local reward7 = Economy.claimDaily(p7, t7)
expect(reward7 ~= nil and reward7.boostSeconds == 600, "day 7 boost present")
expect(p7.snacks.rainbow == 1, "day 7 rainbow snack")
expect(approx(p7.buffs.boostUntil, t7 + 600), "day 7 boost timer")

-- 10. Offline earnings ----------------------------------------------------------------

local po = Economy.newProfile(1000)
po.slots[1] = zb("blobbo", 1)
expect(Economy.offlineEarnings(po, {}, 30) == 0, "offline under a minute is 0")
expect(Economy.offlineEarnings(po, {}, 3600) == 1440, "offline 1h at 20%")
expect(Economy.offlineEarnings(po, {}, 36000) == 5760, "offline capped at 4h")

-- 11. Achievements ----------------------------------------------------------------------

local pa = Economy.newProfile(1000)
pa.stats.feeds = 1
local earned = Economy.checkAchievements(pa)
expect(#earned == 1 and earned[1].id == "first_feed", "first_feed earned")
expect(pa.coins == 200, "achievement coins granted")
expect(#Economy.checkAchievements(pa) == 0, "achievement not granted twice")
expect(Economy.achievementIncomeBonus({ achievements = { snatch_10 = true, first_prime = true } }) > 0.069 and Economy.achievementIncomeBonus({ achievements = { snatch_10 = true, first_prime = true } }) < 0.071, "achievement income bonus")
local pi = Economy.newProfile(1000)
for species, _ in ipairs(Config.SpeciesOrder) do
	pi.index[Economy.indexKey(Config.SpeciesOrder[species], 1)] = true
end
expect(Economy.indexCount(pi) == 13, "index count")
expect(Economy.indexMilestoneCount(13) == 1, "milestone count at 13")
expect(Economy.indexMilestoneCount(37) == 4, "milestone count at 37")
local ctx = Economy.context(pi, {}, false, false)
expect(ctx.indexMult > 1.029 and ctx.indexMult < 1.031, "index mult at first milestone")

-- 12. Lock / carry / sentry / pedestals --------------------------------------------------

local pl = Economy.newProfile(1000)
expect(Economy.lockDuration(pl, {}) == 60, "base lock 60s")
pl.upgrades.lock = 3
expect(Economy.lockDuration(pl, {}) == 105, "lock 105s at level 3")
expect(Economy.lockDuration(pl, { labguard = true }) == 135, "lab guard adds 30s")
expect(Economy.lockCooldown({}) == 90 and Economy.lockCooldown({ labguard = true }) == 60, "lock cooldown")
expect(Economy.newbieShieldSeconds({}) == 90 and Economy.newbieShieldSeconds({ labguard = true }) == 180, "newbie shield")
expect(approx(Economy.carrySlowFactor({}), 0.6) and approx(Economy.carrySlowFactor({ steadyhands = true }), 0.8), "carry slow")
local ps = Economy.newProfile(1000)
expect(Economy.sentryInterval(ps) == nil, "sentry locked at level 0")
ps.upgrades.sentry = 1
expect(Economy.sentryInterval(ps) == 5, "sentry interval 1")
ps.upgrades.sentry = 3
expect(Economy.sentryInterval(ps) == 2.5, "sentry interval 3")
expect(Economy.pedestalsOwned(Economy.newProfile(1), false) == 2, "start with 2 pedestals")
local pp = Economy.newProfile(1)
pp.upgrades.pedestal = 6
expect(Economy.pedestalsOwned(pp, false) == 8, "8 pedestals free max")
pp.upgrades.pedestal = 8
expect(Economy.pedestalsOwned(pp, true) == 10, "10 pedestals vip max")
expect(Economy.tankCapacity(ps) == 120, "base tank 120s")
ps.upgrades.tank = 10
expect(Economy.tankCapacity(ps) == 420, "tank cap at level 10")

-- 13. Profile sanitising -------------------------------------------------------------------

local clean = Economy.sanitizeProfile(nil, 500)
expect(clean.coins == 100 and clean.tier == 1 and type(clean.slots) == "table", "sanitize nil profile")
local dirty = Economy.sanitizeProfile({
	coins = -50,
	tier = 0,
	upgrades = { income = 999, pedestal = -4, bogus = 3 },
	snacks = { berry = -3, rainbow = 4 },
	slots = "not a table",
	daily = { lastDay = -1, streak = "x" },
	stats = { feeds = -9, coinsEarned = 1234 },
	purchases = "bad",
}, 500)
expect(dirty.coins == 0, "sanitize negative coins")
expect(dirty.tier == 1, "sanitize tier minimum")
expect(dirty.upgrades.income == 20, "sanitize upgrade clamp")
expect(dirty.upgrades.pedestal == 0, "sanitize pedestal clamp")
expect(dirty.snacks.berry == 0, "sanitize snack clamp")
expect(dirty.snacks.rainbow == 4, "sanitize keeps valid snack counts")
expect(type(dirty.slots) == "table", "sanitize slots shape")
expect(dirty.daily.streak == 0, "sanitize streak")
expect(dirty.stats.feeds == 0 and dirty.stats.coinsEarned == 1234, "sanitize stats")
expect(type(dirty.purchases) == "table", "sanitize purchases")

-- 14. Zibble creation -------------------------------------------------------------------------

local nz = Economy.newZibble("wingy", 8000)
expect(nz.species == "wingy" and nz.stage == 1 and nz.gold == false and nz.podCost == 8000 and nz.snackSpent == 0, "new zibble fields")
expect(type(nz.id) == "string" and #nz.id > 8, "new zibble id")

print(string.format("ZIBBLE TESTS: %d passed, %d failed", passed, failed))
if failed > 0 then
	error(string.format("%d test(s) failed", failed))
end
