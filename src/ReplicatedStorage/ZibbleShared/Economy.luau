--!strict
-- Economy: all formulas and profile rules. Pure Lua (no Roblox APIs) so it can be unit-tested.

local Config = require(script.Parent.Config)
local Util = require(script.Parent.Util)

local Economy = {}

Economy.PROFILE_VERSION = Config.Version

function Economy.indexKey(species: string, stage: number): string
	return species .. ":" .. tostring(stage)
end

function Economy.displayName(species: string, stage: number): string
	local sp = Config.Species[species]
	if not sp then
		return "???"
	end
	return sp.stages[stage] or sp.stages[#sp.stages] or "???"
end

function Economy.stageMultiplier(stage: number): number
	return Config.StageMult[stage] or 1
end

function Economy.tierMultiplier(tier: number): number
	return Config.TierMultGrowth ^ (math.max(1, tier) - 1)
end

function Economy.tierUpCost(tier: number): number
	if tier <= 0 then
		tier = 1
	end
	if tier <= #Config.TierBaseCosts then
		return Config.TierBaseCosts[tier]
	end
	return Config.TierBaseCosts[#Config.TierBaseCosts] * (Config.TierStepAfterFive ^ (tier - #Config.TierBaseCosts))
end

function Economy.pedestalLevelMax(hasVip: boolean): number
	local base = Config.Upgrades.pedestal.max
	if hasVip then
		return base + Config.VIPExtraPedestals
	end
	return base
end

function Economy.pedestalsOwned(profile: any, hasVip: boolean): number
	local maxLevel = Economy.pedestalLevelMax(hasVip)
	local level = Util.safeInt(profile.upgrades and profile.upgrades.pedestal, 0, 0, maxLevel)
	return Config.StartPedestals + level
end

function Economy.upgradeCost(upgradeId: string, level: number, hasVip: boolean?): number?
	local up = Config.Upgrades[upgradeId]
	if not up then
		return nil
	end
	local maxLevel = up.max
	if upgradeId == "pedestal" then
		maxLevel = Economy.pedestalLevelMax(hasVip == true)
	end
	if level >= maxLevel then
		return nil
	end
	return math.floor(up.base * (up.growth ^ level))
end

function Economy.snackDiscount(profile: any, pass: any): number
	local level = Util.safeInt(profile.upgrades and profile.upgrades.discount, 0, 0, 5)
	local discount = 0.05 * level
	if pass and pass.snackclub then
		discount += Config.SnackClubDiscount
	end
	return math.min(0.5, discount)
end

function Economy.snackPrice(snackId: string, profile: any, pass: any): number
	local snack = Config.Snacks[snackId]
	if not snack then
		return 0
	end
	local price = snack.price * (1 - Economy.snackDiscount(profile, pass))
	price = math.max(snack.price * 0.5, price)
	return math.max(1, math.floor(price))
end

function Economy.podPrice(podId: string, pass: any): number
	local pod = Config.Pods[podId]
	if not pod then
		return 0
	end
	local discount = 0
	if pass and pass.snackclub then
		discount = Config.SnackClubDiscount
	end
	return math.max(1, math.floor(pod.cost * (1 - discount)))
end

function Economy.indexCount(profile: any): number
	local count = 0
	if profile.index then
		for _, v in pairs(profile.index) do
			if v then
				count += 1
			end
		end
	end
	return count
end

function Economy.indexMilestoneCount(indexCount: number): number
	local n = 0
	for _, milestone in ipairs(Config.IndexMilestones) do
		if indexCount >= milestone then
			n += 1
		end
	end
	return n
end

function Economy.achievementIncomeBonus(profile: any): number
	local bonus = 0
	if profile.achievements then
		for id, done in pairs(profile.achievements) do
			if done then
				local def = Config.Achievements[id]
				if def and def.income then
					bonus += def.income
				end
			end
		end
	end
	return bonus
end

-- Income context for a profile at a moment in time.
function Economy.context(profile: any, pass: any, eventActive: boolean, boostActive: boolean): any
	local tier = Util.safeInt(profile.tier, 1, 1, 99)
	local tierMult = Economy.tierMultiplier(tier)
	local upgradeMult = 1 + 0.10 * Util.safeInt(profile.upgrades and profile.upgrades.income, 0, 0, 20)
	local indexCount = Economy.indexCount(profile)
	local indexMult = 1 + Config.IndexBonusPerMilestone * Economy.indexMilestoneCount(indexCount)
	local achMult = 1 + Economy.achievementIncomeBonus(profile)
	local vipMult = (pass and pass.vip) and Config.VIPIncomeMult or 1
	local eventMult = 1
	if eventActive or boostActive then
		eventMult = math.max(Config.RushHourMult, Config.BoostMult)
	end
	return {
		tier = tier,
		tierMult = tierMult,
		upgradeMult = upgradeMult,
		indexMult = indexMult,
		achMult = achMult,
		vipMult = vipMult,
		eventMult = eventMult,
		indexCount = indexCount,
	}
end

function Economy.incomeFor(species: string, stage: number, gold: boolean, ctx: any): number
	local sp = Config.Species[species]
	if not sp then
		return 0
	end
	local stageMult = Economy.stageMultiplier(stage)
	local goldMult = gold and Config.GoldIncomeMult or 1
	return sp.baseIncome * stageMult * goldMult * ctx.tierMult * ctx.upgradeMult * ctx.indexMult * ctx.achMult * ctx.vipMult * ctx.eventMult
end

function Economy.tankCapacity(profile: any): number
	local level = Util.safeInt(profile.upgrades and profile.upgrades.tank, 0, 0, 10)
	return Config.BaseTankSeconds + Config.TankStepSeconds * level
end

-- Sum of income/s for all Zibbles stored in the profile slots.
function Economy.totalIncome(profile: any, ctx: any): number
	local total = 0
	if profile.slots then
		for _, z in pairs(profile.slots) do
			if type(z) == "table" and z.species then
				total += Economy.incomeFor(z.species, z.stage or 1, z.gold == true, ctx)
			end
		end
	end
	return total
end

function Economy.sellValue(zibble: any): number
	if type(zibble) ~= "table" then
		return 0
	end
	local podCost = Util.safeNumber(zibble.podCost, 0, 0)
	local snackSpent = Util.safeNumber(zibble.snackSpent, 0, 0)
	return math.floor(podCost * Config.SellPodRefund + snackSpent * Config.SellSnackRefund)
end

function Economy.insuranceValue(zibble: any): number
	if type(zibble) ~= "table" then
		return 0
	end
	local podCost = Util.safeNumber(zibble.podCost, 0, 0)
	local snackSpent = Util.safeNumber(zibble.snackSpent, 0, 0)
	return math.floor((podCost + snackSpent) * Config.InsuranceRate)
end

-- Returns snackId, resultSpecies, resultStage for the next mutation, or nil when maxed.
function Economy.nextFeed(zibble: any): (string?, string?, number?)
	if type(zibble) ~= "table" then
		return nil
	end
	local sp = Config.Species[zibble.species]
	if not sp then
		return nil
	end
	local stage = Util.safeInt(zibble.stage, 1, 1, 4)
	if zibble.species == "prime" then
		return nil
	end
	if stage == 1 then
		return sp.needs[1], zibble.species, 2
	elseif stage == 2 then
		return sp.needs[2], zibble.species, 3
	elseif stage == 3 then
		if zibble.species == "cosmo" then
			return "rainbow", "prime", 4
		end
		return nil
	end
	return nil
end

function Economy.randomPodSpecies(podId: string, rand: (() -> number)?): string?
	local pod = Config.Pods[podId]
	if not pod then
		return nil
	end
	return Util.weightedPick(pod.odds, rand)
end

function Economy.lockDuration(profile: any, pass: any): number
	local level = Util.safeInt(profile.upgrades and profile.upgrades.lock, 0, 0, 3)
	local duration = Config.BaseLockSeconds + Config.LockStepSeconds * level
	if pass and pass.labguard then
		duration += Config.GuardLockBonus
	end
	return duration
end

function Economy.lockCooldown(pass: any): number
	local cooldown = Config.LockCooldownSeconds
	if pass and pass.labguard then
		cooldown -= Config.GuardLockCooldownCut
	end
	return cooldown
end

function Economy.newbieShieldSeconds(pass: any): number
	if pass and pass.labguard then
		return Config.GuardNewbieShieldSeconds
	end
	return Config.NewbieShieldSeconds
end

function Economy.carrySlowFactor(pass: any): number
	if pass and pass.steadyhands then
		return Config.SteadyHandsSlowFactor
	end
	return Config.CarrySlowFactor
end

function Economy.sentryInterval(profile: any): number?
	local level = Util.safeInt(profile.upgrades and profile.upgrades.sentry, 0, 0, 3)
	if level <= 0 then
		return nil
	end
	return Config.SentryIntervals[math.min(level, #Config.SentryIntervals)]
end

-- Daily streaks ---------------------------------------------------------

function Economy.dayIndex(now: number): number
	return math.floor(now / 86400)
end

function Economy.dailyState(profile: any, now: number): any
	local today = Economy.dayIndex(now)
	local daily = profile.daily or { lastDay = 0, streak = 0, bestStreak = 0 }
	local lastDay = Util.safeInt(daily.lastDay, 0, 0)
	local streak = Util.safeInt(daily.streak, 0, 0, 100000)
	local canClaim = lastDay ~= today
	local projectedStreak
	if lastDay == today - 1 then
		projectedStreak = streak + 1
	else
		projectedStreak = 1
	end
	local nextDay = ((projectedStreak - 1) % 7) + 1
	local displayStreak = 0
	if lastDay == today then
		displayStreak = streak
	elseif lastDay == today - 1 then
		displayStreak = streak
	end
	return {
		canClaim = canClaim,
		nextDay = nextDay,
		projectedStreak = projectedStreak,
		streak = displayStreak,
		reward = Config.DailyRewards[nextDay],
		claimedToday = lastDay == today,
	}
end

-- Applies a daily claim. Mutates profile; returns reward table or nil if not claimable.
function Economy.claimDaily(profile: any, now: number): any?
	local state = Economy.dailyState(profile, now)
	if not state.canClaim then
		return nil
	end
	local today = Economy.dayIndex(now)
	profile.daily = profile.daily or { lastDay = 0, streak = 0, bestStreak = 0 }
	profile.daily.lastDay = today
	profile.daily.streak = state.projectedStreak
	if profile.daily.streak > (profile.daily.bestStreak or 0) then
		profile.daily.bestStreak = profile.daily.streak
	end
	profile.stats.dailyClaims = (profile.stats.dailyClaims or 0) + 1
	local reward = Config.DailyRewards[state.nextDay]
	local tierMult = Economy.tierMultiplier(profile.tier or 1)
	local coins = math.floor(reward.coins * tierMult)
	profile.coins = (profile.coins or 0) + coins
	profile.snacks = profile.snacks or {}
	for snackId, count in pairs(reward.snacks or {}) do
		profile.snacks[snackId] = (profile.snacks[snackId] or 0) + count
	end
	if reward.boostSeconds then
		profile.buffs = profile.buffs or {}
		local now2 = now
		profile.buffs.boostUntil = math.max(profile.buffs.boostUntil or 0, now2) + reward.boostSeconds
	end
	return { day = state.nextDay, coins = coins, snacks = reward.snacks, boostSeconds = reward.boostSeconds }
end

-- Offline "Sleep Mode" earnings at 20% for up to 4 hours.
function Economy.offlineEarnings(profile: any, pass: any, absentSeconds: number): number
	if absentSeconds <= 60 then
		return 0
	end
	local capped = math.min(absentSeconds, Config.OfflineMaxSeconds)
	local ctx = Economy.context(profile, pass, false, false)
	local income = Economy.totalIncome(profile, ctx)
	return math.floor(income * Config.OfflineRate * capped)
end

-- Achievements ----------------------------------------------------------

function Economy.achievementProgress(profile: any, def: any, indexCount: number): number
	local cond = def.cond
	if cond.type == "stat" then
		return Util.safeInt(profile.stats and profile.stats[cond.key], 0, 0)
	elseif cond.type == "index" then
		return indexCount
	elseif cond.type == "prime" then
		return (profile.index and profile.index["prime:4"]) and 1 or 0
	elseif cond.type == "bestIncome" then
		return Util.safeInt(profile.stats and profile.stats.bestIncome, 0, 0)
	elseif cond.type == "streak" then
		return Util.safeInt(profile.daily and profile.daily.bestStreak, 0, 0)
	elseif cond.type == "tier" then
		return Util.safeInt(profile.tier, 1, 1)
	end
	return 0
end

-- Checks every achievement, grants new ones to the profile, returns list of newly earned ids with coin rewards.
function Economy.checkAchievements(profile: any): { { id: string, coins: number, name: string } }
	local earned = {}
	profile.achievements = profile.achievements or {}
	local indexCount = Economy.indexCount(profile)
	for _, id in ipairs(Config.AchievementOrder) do
		if not profile.achievements[id] then
			local def = Config.Achievements[id]
			if def and Economy.achievementProgress(profile, def, indexCount) >= def.cond.target then
				profile.achievements[id] = true
				profile.coins = (profile.coins or 0) + def.coins
				table.insert(earned, { id = id, coins = def.coins, name = def.name })
			end
		end
	end
	return earned
end

-- Profile lifecycle -----------------------------------------------------

function Economy.emptyStats(): any
	return {
		feeds = 0, hatches = 0, snatches = 0, defends = 0, locks = 0,
		coinsEarned = 0, tierUps = 0, trades = 0, dailyClaims = 0,
		bestIncome = 0, plays = 0, timePlayed = 0, primesFound = 0,
	}
end

function Economy.emptySnacks(): any
	local snacks = {}
	for _, id in ipairs(Config.SnackOrder) do
		snacks[id] = 0
	end
	return snacks
end

function Economy.emptyUpgrades(): any
	return { pedestal = 0, income = 0, tank = 0, discount = 0, lock = 0, sentry = 0 }
end

function Economy.newZibble(species: string, podCost: number): any
	return {
		id = string.format("z%d_%d_%d", os.time(), math.random(100000, 999999), math.random(1000, 9999)),
		species = species,
		stage = 1,
		gold = false,
		podCost = podCost,
		snackSpent = 0,
		bornAt = os.time(),
	}
end

function Economy.newProfile(now: number): any
	local snacks = Economy.emptySnacks()
	for id, count in pairs(Config.StartSnacks) do
		snacks[id] = count
	end
	local stats = Economy.emptyStats()
	stats.plays = 1
	return {
		version = Config.Version,
		coins = Config.StartCoins,
		tier = Config.StartTier,
		slots = {},
		upgrades = Economy.emptyUpgrades(),
		snacks = snacks,
		index = {},
		achievements = {},
		stats = stats,
		daily = { lastDay = 0, streak = 0, bestStreak = 0 },
		tutorialStep = 0,
		buffs = { boostUntil = 0 },
		purchases = {},
		createdAt = now,
		lastSeen = now,
		starterGranted = false,
	}
end

-- Defensive load-time repair: never trust stored data shapes.
function Economy.sanitizeProfile(raw: any, now: number): any
	local profile = type(raw) == "table" and raw or {}
	local base = Economy.newProfile(now)
	for key, value in pairs(base) do
		if profile[key] == nil then
			profile[key] = value
		end
	end
	profile.version = Config.Version
	profile.coins = Util.safeNumber(profile.coins, Config.StartCoins, 0, 1e15)
	profile.tier = Util.safeInt(profile.tier, 1, 1, 99)
	profile.upgrades = type(profile.upgrades) == "table" and profile.upgrades or {}
	for id in pairs(Economy.emptyUpgrades()) do
		local maxLevel = Config.Upgrades[id].max
		if id == "pedestal" then
			maxLevel = Economy.pedestalLevelMax(true)
		end
		profile.upgrades[id] = Util.safeInt(profile.upgrades[id], 0, 0, maxLevel)
	end
	profile.snacks = type(profile.snacks) == "table" and profile.snacks or {}
	for _, id in ipairs(Config.SnackOrder) do
		profile.snacks[id] = Util.safeInt(profile.snacks[id], 0, 0, 1e9)
	end
	profile.index = type(profile.index) == "table" and profile.index or {}
	for key, value in pairs(profile.index) do
		if type(key) ~= "string" or value ~= true then
			profile.index[key] = true
		end
	end
	profile.achievements = type(profile.achievements) == "table" and profile.achievements or {}
	profile.stats = type(profile.stats) == "table" and profile.stats or {}
	for key, value in pairs(Economy.emptyStats()) do
		profile.stats[key] = Util.safeInt(profile.stats[key], value, 0, 1e15)
	end
	profile.daily = type(profile.daily) == "table" and profile.daily or { lastDay = 0, streak = 0, bestStreak = 0 }
	profile.daily.lastDay = Util.safeInt(profile.daily.lastDay, 0, 0)
	profile.daily.streak = Util.safeInt(profile.daily.streak, 0, 0, 100000)
	profile.daily.bestStreak = Util.safeInt(profile.daily.bestStreak, 0, 0, 100000)
	profile.tutorialStep = Util.safeInt(profile.tutorialStep, 0, 0, Config.TutorialMax)
	profile.buffs = type(profile.buffs) == "table" and profile.buffs or { boostUntil = 0 }
	profile.buffs.boostUntil = Util.safeNumber(profile.buffs.boostUntil, 0, 0)
	profile.purchases = type(profile.purchases) == "table" and profile.purchases or {}
	profile.createdAt = Util.safeNumber(profile.createdAt, now, 0)
	profile.lastSeen = Util.safeNumber(profile.lastSeen, now, 0)
	profile.starterGranted = profile.starterGranted == true
	profile.slots = type(profile.slots) == "table" and profile.slots or {}
	return profile
end

return Economy
