--!strict
-- LabService: server-authoritative lab gameplay - pedestals, pods, feeding,
-- mutations, upgrades, Tier-Up, daily rewards, locks, income and collecting.

local Workspace = workspace
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("ZibbleShared")
local Config = require(Shared:WaitForChild("Config"))
local Economy = require(Shared:WaitForChild("Economy"))
local Util = require(Shared:WaitForChild("Util"))

local State = require(script.Parent.State)
local WorldService = require(script.Parent.WorldService)
local Sync = require(script.Parent.Sync)

local LabService = {}
local rng = Random.new()

local function hex(c: Color3): string
	return string.format("#%02x%02x%02x", math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5))
end

function LabService.newSession(player: Player, profile: any, ephemeral: boolean): any
	local session: any = {
		player = player,
		userId = player.UserId,
		name = player.DisplayName,
		profile = profile,
		active = false,
		ephemeral = ephemeral,
		plotIndex = nil,
		plot = nil,
		pass = { vip = false, autocollect = false, snackclub = false, steadyhands = false, labguard = false },
		ped = {},
		reserved = {},
		lockUntil = 0,
		lockCooldownUntil = 0,
		shieldUntil = 0,
		lastZap = 0,
		carried = nil,
		stunUntil = 0,
		snatchCdUntil = 0,
		swatCdUntil = 0,
		tradeRequest = nil,
		tradeId = nil,
		pending = 0,
		waitingPlot = false,
		lastSnackClub = 0,
		lastLabel = 0,
		bucket = Util.newBucket(45, 25),
	}
	for i = 1, 10 do
		session.ped[i] = { tank = 0, protectedUntil = 0, model = nil, height = 0 }
	end
	return session
end

function LabService.getCtx(session: any, now: number?): any
	local t = now or State.now()
	local profile = session.profile
	return Economy.context(profile, session.pass, State.rushUntil > t, (profile.buffs and profile.buffs.boostUntil or 0) > t)
end

-- Plot lifecycle -----------------------------------------------------------

function LabService.assignPlot(session: any): boolean
	local plotIndex = nil
	for i = 1, Config.PlotCount do
		if State.plotOwners[i] == nil then
			plotIndex = i
			break
		end
	end
	if not plotIndex then
		return false
	end
	session.plotIndex = plotIndex
	session.plot = WorldService.plots[plotIndex]
	State.plotOwners[plotIndex] = session.player
	session.plot.ownerName = session.name
	for i = 1, 10 do
		session.ped[i] = { tank = 0, protectedUntil = 0, model = nil, height = 0 }
		session.reserved[i] = nil
		WorldService.clearPedestalModel(plotIndex, i)
		WorldService.setPedestalActive(plotIndex, i, false)
	end
	WorldService.setPedestalOwner(plotIndex, session.userId)
	WorldService.setSign(plotIndex, string.format("LAB %d\n%s", plotIndex, session.name))
	session.lockUntil = 0
	session.lockCooldownUntil = 0
	session.lastZap = 0
	WorldService.setShield(plotIndex, false)
	WorldService.setSentryLevel(plotIndex, session.profile.upgrades.sentry or 0)
	return true
end

function LabService.releasePlot(session: any)
	local plotIndex = session.plotIndex
	if not plotIndex then
		return
	end
	for i = 1, 10 do
		WorldService.clearPedestalModel(plotIndex, i)
		WorldService.setPedestalActive(plotIndex, i, false)
		WorldService.setPedestalLabel(plotIndex, i, '<font color="#7f86a8">FREE LAB</font>')
	end
	WorldService.setShield(plotIndex, false)
	WorldService.setSentryLevel(plotIndex, 0)
	WorldService.setPedestalOwner(plotIndex, 0)
	WorldService.setSign(plotIndex, string.format("LAB %d\nFREE PLOT", plotIndex))
	if State.plotOwners[plotIndex] == session.player then
		State.plotOwners[plotIndex] = nil
	end
	if session.plot then
		session.plot.ownerName = nil
	end
	session.plotIndex = nil
	session.plot = nil
end

function LabService.activateOwned(session: any)
	if not session.plot then
		return
	end
	local owned = Economy.pedestalsOwned(session.profile, session.pass.vip)
	for i = 1, 10 do
		WorldService.setPedestalActive(session.plotIndex, i, i <= owned)
	end
end

-- Placement of Zibble models ------------------------------------------------

function LabService.placeZibbleModel(session: any, pedIndex: number, zibble: any, protect: boolean?)
	if not session.plot then
		return
	end
	local model, height = WorldService.buildZibbleModel(zibble.species, zibble.stage or 1, zibble.gold == true)
	WorldService.setPedestalModel(session.plotIndex, pedIndex, model, height)
	local ps = session.ped[pedIndex]
	ps.model = model
	ps.height = height
	if protect ~= false then
		ps.protectedUntil = State.now() + Config.PlaceProtectSeconds
	end
end

function LabService.isNearPedestal(session: any, pedIndex: number, range: number): boolean
	local plot = session.plot
	if not plot then
		return false
	end
	local ped = plot.pedestals[pedIndex]
	if not ped then
		return false
	end
	local char = session.player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not hrp or not hrp:IsA("BasePart") then
		return false
	end
	return (hrp.Position - ped.topPos).Magnitude <= range
end

-- Display name / label text ------------------------------------------------

local function displayNameRich(species: string, stage: number, gold: boolean?): string
	local sp = Config.Species[species]
	local color = sp and Config.Rarities[sp.rarity] or Color3.fromRGB(255, 255, 255)
	local name = Economy.displayName(species, stage)
	if gold then
		name = "GOLD " .. name
		color = Config.Colors.Gold
	end
	return string.format('<font color="%s">%s</font>', hex(color), name)
end
LabService.displayNameRich = displayNameRich

function LabService.labelFor(session: any, pedIndex: number, ctx: any, cap: number, now: number): string
	local profile = session.profile
	local z = profile.slots[pedIndex]
	if not z then
		if session.reserved[pedIndex] then
			return '<font color="#ffe08a">HATCHING...</font>\n<font color="#9aa2c4">Pod in incubator</font>'
		end
		return '<font color="#aab0cc">EMPTY</font>\n<font color="#7f86a8">Buy a Pod in the Shop</font>'
	end
	local ps = session.ped[pedIndex]
	local income = Economy.incomeFor(z.species, z.stage or 1, z.gold == true, ctx)
	local lines = {}
	table.insert(lines, displayNameRich(z.species, z.stage or 1, z.gold == true))
	table.insert(lines, string.format('<font color="#7dffb0">+%s/s</font>', Util.formatNumber(income)))
	if (ps.protectedUntil or 0) > now then
		table.insert(lines, string.format('<font color="#8fd0ff">Protected %ds</font>', math.ceil(ps.protectedUntil - now)))
	else
		table.insert(lines, string.format('<font color="#ffd45e">Tank %s / %s</font>', Util.formatNumber(math.floor(ps.tank)), Util.formatNumber(cap)))
	end
	local needs = Economy.nextFeed(z)
	if needs then
		local snack = Config.Snacks[needs]
		table.insert(lines, string.format('<font color="#7fd8ff">Feed: %s</font>', snack and snack.name or "?"))
	else
		table.insert(lines, '<font color="#ff9de2">MAX EVOLUTION</font>')
	end
	return table.concat(lines, "\n")
end

function LabService.updateLabels(session: any, ctx: any?, owned: number?, cap: number?, now: number?)
	local plotIndex = session.plotIndex
	if not plotIndex then
		return
	end
	local t = now or State.now()
	local context = ctx or LabService.getCtx(session, t)
	local ownedCount = owned or Economy.pedestalsOwned(session.profile, session.pass.vip)
	local capacity = cap or Economy.tankCapacity(session.profile)
	for i = 1, ownedCount do
		WorldService.setPedestalLabel(plotIndex, i, LabService.labelFor(session, i, context, capacity, t))
	end
end

-- Discovery / index --------------------------------------------------------

function LabService.recordDiscovery(session: any, species: string, stage: number): boolean
	local profile = session.profile
	local key = Economy.indexKey(species, stage)
	if profile.index[key] then
		return false
	end
	profile.index[key] = true
	local sp = Config.Species[species]
	local name = Economy.displayName(species, stage)
	local reward = 0
	if sp then
		local pod = Config.Pods[sp.pod]
		if pod and stage <= 3 then
			reward = math.floor(pod.cost * 0.5)
		end
	end
	if reward > 0 then
		profile.coins += reward
		profile.stats.coinsEarned += reward
	end
	if species == "prime" then
		profile.stats.primesFound = (profile.stats.primesFound or 0) + 1
	end
	Sync.toast(session, string.format("NEW INDEX ENTRY: %s! +%s coins", name, Util.formatNumber(reward)), "index")
	if sp and (sp.rarity == "Legendary" or sp.rarity == "Mythic" or sp.rarity == "Secret") then
		if species == "prime" then
			Sync.announce(string.format("%s discovered ZIBBLE PRIME!", session.name), "prime")
		else
			Sync.announce(string.format("%s discovered %s!", session.name, name), "index")
		end
	end
	return true
end

-- Achievements --------------------------------------------------------------

function LabService.processAchievements(session: any): number
	local earned = Economy.checkAchievements(session.profile)
	for _, entry in ipairs(earned) do
		Sync.toast(session, string.format("ACHIEVEMENT: %s (+%s coins)", entry.name, Util.formatNumber(entry.coins)), "achievement")
	end
	return #earned
end

-- Starter kit ---------------------------------------------------------------

function LabService.findEmptyPedestal(session: any): number?
	local owned = Economy.pedestalsOwned(session.profile, session.pass.vip)
	for i = 1, owned do
		if session.profile.slots[i] == nil and not session.reserved[i] then
			return i
		end
	end
	return nil
end

function LabService.ensureStarter(session: any): boolean
	local profile = session.profile
	local hasZibble = false
	for _, z in pairs(profile.slots) do
		if type(z) == "table" then
			hasZibble = true
			break
		end
	end
	if hasZibble or profile.coins >= Config.Pods.basic.cost then
		return false
	end
	if session.reserved[1] then
		return false
	end
	local z = Economy.newZibble("blobbo", 0)
	z.starter = true
	profile.slots[1] = z
	profile.index[Economy.indexKey("blobbo", 1)] = true
	LabService.placeZibbleModel(session, 1, z, false)
	Sync.toast(session, "A friendly Blobbo wobbled into your lab!", "good")
	Sync.push(session, true)
	return true
end

-- Join flow -----------------------------------------------------------------

function LabService.onJoin(session: any, now: number)
	local profile = session.profile
	profile.stats.plays = (profile.stats.plays or 0) + 1
	if not LabService.assignPlot(session) then
		session.waitingPlot = true
		Sync.toast(session, "All 8 labs are busy - waiting for a free plot...", "info")
		return
	end
	session.waitingPlot = false
	LabService.finishJoin(session, now)
end

function LabService.tickWaiting(now: number)
	for _, session in pairs(State.sessions) do
		if session.waitingPlot and not session.active then
			if LabService.assignPlot(session) then
				session.waitingPlot = false
				LabService.finishJoin(session, now)
			end
		end
	end
end

function LabService.finishJoin(session: any, now: number)
	local profile = session.profile
	-- offline earnings ("Sleep Mode")
	local absent = math.max(0, os.time() - (profile.lastSeen or os.time()))
	if absent > 120 then
		local earned = Economy.offlineEarnings(profile, session.pass, absent)
		if earned > 0 then
			profile.coins += earned
			profile.stats.coinsEarned += earned
			Sync.toast(session, string.format("Welcome back! Your Zibbles earned %s coins while you were away.", Util.formatNumber(earned)), "coins")
		end
	end
	LabService.activateOwned(session)
	local owned = Economy.pedestalsOwned(profile, session.pass.vip)
	for i = 1, owned do
		local z = profile.slots[i]
		if type(z) == "table" then
			LabService.placeZibbleModel(session, i, z, false)
		else
			profile.slots[i] = nil
		end
	end
	LabService.ensureStarter(session)
	-- newbie shield for the first ten minutes of play
	if (profile.stats.timePlayed or 0) < 600 then
		session.shieldUntil = now + Economy.newbieShieldSeconds(session.pass)
		WorldService.setShield(session.plotIndex, true, Color3.fromRGB(120, 200, 255))
		Sync.toast(session, "Newbie shield active - nobody can snatch your Zibbles for a moment!", "good")
	end
	session.active = true
	WorldService.setSentryLevel(session.plotIndex, profile.upgrades.sentry or 0)
	LabService.updateLabels(session)
	local daily = Economy.dailyState(profile, os.time())
	if daily.canClaim then
		Sync.toast(session, "Your daily reward is ready - open DAILY!", "good")
	end
	Sync.push(session, true)
end

-- Collect coins -------------------------------------------------------------

function LabService.collect(session: any, silent: boolean?): number
	local profile = session.profile
	local owned = Economy.pedestalsOwned(profile, session.pass.vip)
	local total = 0
	for i = 1, owned do
		local ps = session.ped[i]
		if profile.slots[i] and ps.tank >= 1 then
			local given = math.floor(ps.tank)
			ps.tank -= given
			total += given
		end
	end
	if total > 0 then
		profile.coins += total
		profile.stats.coinsEarned += total
		if profile.tutorialStep == 1 then
			profile.tutorialStep = 2
		end
		LabService.processAchievements(session)
		if not silent then
			Sync.toast(session, string.format("+%s coins collected", Util.formatNumber(total)), "coins")
		end
		Sync.push(session)
	end
	return total
end

-- Pods ----------------------------------------------------------------------

function LabService.buyPod(session: any, podId: string)
	local profile = session.profile
	local pod = Config.Pods[podId]
	if not pod then
		return
	end
	if (profile.tier or 1) < pod.tier then
		Sync.toast(session, string.format("%s unlocks at Lab Tier %d", pod.name, pod.tier), "bad")
		return
	end
	local index = LabService.findEmptyPedestal(session)
	if not index then
		Sync.toast(session, "No free pedestal! Sell a Zibble or unlock another pedestal.", "bad")
		return
	end
	local price = Economy.podPrice(podId, session.pass)
	if profile.coins < price then
		Sync.toast(session, "Not enough coins for a " .. pod.name, "bad")
		return
	end
	profile.coins -= price
	session.reserved[index] = true
	session.pending += 1
	-- Hatching pod visual at the incubator
	local podPart = Instance.new("Part")
	podPart.Name = "Pod"
	podPart.Anchored = true
	podPart.CanCollide = false
	podPart.CanTouch = false
	podPart.CanQuery = false
	podPart.Material = Enum.Material.Neon
	podPart.Color = Config.PodLook[podId] or Color3.fromRGB(120, 220, 90)
	podPart.Size = Vector3.new(4.5, 4.5, 4.5)
	podPart.CFrame = session.plot.incubatorCf * CFrame.new(0, 2.6, 0)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = podPart
	podPart.Parent = Workspace
	Sync.push(session)
	task.spawn(function()
		local started = os.clock()
		while os.clock() - started < Config.HatchSeconds do
			local t = os.clock() - started
			local progress = t / Config.HatchSeconds
			local wobble = 1 + math.sin(t * 20) * 0.09 * progress
			if podPart.Parent and session.plot then
				podPart.Size = Vector3.new(4.5 * wobble, 4.5 / wobble, 4.5 * wobble)
				podPart.CFrame = session.plot.incubatorCf * CFrame.new(0, 2.6, 0) * CFrame.Angles(0, t * 5, math.sin(t * 22) * 0.15)
			end
			task.wait(0.05)
		end
		if podPart.Parent then
			podPart:Destroy()
		end
		session.reserved[index] = nil
		session.pending = math.max(0, session.pending - 1)
		local species = Economy.randomPodSpecies(podId, function()
			return rng:NextNumber()
		end) or "blobbo"
		local ownedNow = Economy.pedestalsOwned(profile, session.pass.vip)
		if session.active and session.profile == profile and index <= ownedNow and profile.slots[index] == nil then
			local z = Economy.newZibble(species, pod.cost)
			profile.slots[index] = z
			profile.stats.hatches += 1
			if profile.tutorialStep == 2 then
				profile.tutorialStep = 3
			end
			local ped = session.plot and session.plot.pedestals[index]
			if ped then
				WorldService.flashBeam(ped.topPos + Vector3.new(0, 9, 0), ped.topPos, pod.color, 0.4)
			end
			LabService.recordDiscovery(session, species, 1)
			LabService.placeZibbleModel(session, index, z, true)
			Sync.toast(session, string.format("%s hatched on pedestal %d!", Economy.displayName(species, 1), index), "good")
			LabService.processAchievements(session)
			LabService.updateLabels(session)
			Sync.push(session, true)
		else
			profile.coins += pod.cost
		end
	end)
end

-- Feeding / mutations -------------------------------------------------------

function LabService.feed(session: any, pedIndex: number)
	if type(pedIndex) ~= "number" then
		return
	end
	pedIndex = math.floor(pedIndex)
	local profile = session.profile
	local owned = Economy.pedestalsOwned(profile, session.pass.vip)
	if pedIndex < 1 or pedIndex > owned then
		return
	end
	local z = profile.slots[pedIndex]
	if type(z) ~= "table" then
		Sync.toast(session, "There is no Zibble on that pedestal.", "bad")
		return
	end
	if not LabService.isNearPedestal(session, pedIndex, Config.FeedRange) then
		Sync.toast(session, "Walk closer to your Zibble to feed it.", "bad")
		return
	end
	local snackId, resultSpecies, resultStage = Economy.nextFeed(z)
	if not snackId or not resultSpecies or not resultStage then
		Sync.toast(session, Economy.displayName(z.species, z.stage or 1) .. " is fully evolved!", "info")
		return
	end
	if (profile.snacks[snackId] or 0) < 1 then
		Sync.toast(session, string.format("You need a %s to mutate %s!", Config.Snacks[snackId].name, Economy.displayName(z.species, z.stage or 1)), "bad")
		return
	end
	local oldName = Economy.displayName(z.species, z.stage or 1)
	profile.snacks[snackId] -= 1
	z.snackSpent = (z.snackSpent or 0) + Config.Snacks[snackId].price
	z.species = resultSpecies
	z.stage = resultStage
	profile.stats.feeds += 1
	local ped = session.plot.pedestals[pedIndex]
	WorldService.flashBeam(ped.topPos + Vector3.new(0, 10, 0), ped.topPos + Vector3.new(0, 1, 0), Config.Snacks[snackId].color, 0.35)
	LabService.placeZibbleModel(session, pedIndex, z, false)
	session.ped[pedIndex].protectedUntil = State.now() + 3
	local newName = Economy.displayName(z.species, z.stage)
	Sync.toast(session, string.format("%s mutated into %s!", oldName, newName), "good")
	LabService.recordDiscovery(session, z.species, z.stage)
	if profile.tutorialStep == 0 then
		profile.tutorialStep = 1
	end
	LabService.processAchievements(session)
	LabService.updateLabels(session)
	Sync.push(session, true)
end

-- Selling -------------------------------------------------------------------

function LabService.sell(session: any, pedIndex: number)
	if type(pedIndex) ~= "number" then
		return
	end
	pedIndex = math.floor(pedIndex)
	local profile = session.profile
	local owned = Economy.pedestalsOwned(profile, session.pass.vip)
	if pedIndex < 1 or pedIndex > owned then
		return
	end
	local z = profile.slots[pedIndex]
	if type(z) ~= "table" then
		return
	end
	if not LabService.isNearPedestal(session, pedIndex, Config.FeedRange) then
		Sync.toast(session, "Walk to your lab to sell a Zibble.", "bad")
		return
	end
	local ps = session.ped[pedIndex]
	local tankCoins = math.floor(ps.tank)
	ps.tank = 0
	local refund = Economy.sellValue(z) + tankCoins
	profile.slots[pedIndex] = nil
	WorldService.clearPedestalModel(session.plotIndex, pedIndex)
	profile.coins += refund
	profile.stats.coinsEarned += refund
	Sync.toast(session, string.format("Sold %s for %s coins", Economy.displayName(z.species, z.stage or 1), Util.formatNumber(refund)), "coins")
	LabService.ensureStarter(session)
	LabService.processAchievements(session)
	LabService.updateLabels(session)
	Sync.push(session, true)
end

-- Snacks --------------------------------------------------------------------

function LabService.buySnack(session: any, snackId: string, amount: any)
	local profile = session.profile
	local snack = Config.Snacks[snackId]
	if not snack then
		return
	end
	if (profile.tier or 1) < (snack.unlockTier or 1) then
		Sync.toast(session, string.format("%s unlocks at Lab Tier %d", snack.name, snack.unlockTier), "bad")
		return
	end
	local count = 1
	if type(amount) == "number" then
		count = math.clamp(math.floor(amount), 1, 10)
	end
	local unit = Economy.snackPrice(snackId, profile, session.pass)
	local total = unit * count
	if profile.coins < total then
		Sync.toast(session, "Not enough coins for " .. snack.name, "bad")
		return
	end
	profile.coins -= total
	profile.snacks[snackId] = (profile.snacks[snackId] or 0) + count
	Sync.toast(session, string.format("Bought %dx %s", count, snack.name), "coins")
	Sync.push(session)
end

-- Upgrades ------------------------------------------------------------------

function LabService.buyUpgrade(session: any, upgradeId: string)
	local profile = session.profile
	local up = Config.Upgrades[upgradeId]
	if not up then
		return
	end
	local level = (profile.upgrades and profile.upgrades[upgradeId]) or 0
	local maxLevel = up.max
	if upgradeId == "pedestal" then
		maxLevel = Economy.pedestalLevelMax(session.pass.vip == true)
	end
	if level >= maxLevel then
		Sync.toast(session, up.name .. " is at max level!", "info")
		return
	end
	local cost = Economy.upgradeCost(upgradeId, level, session.pass.vip)
	if not cost then
		return
	end
	if profile.coins < cost then
		Sync.toast(session, "Not enough coins for " .. up.name, "bad")
		return
	end
	profile.coins -= cost
	profile.upgrades[upgradeId] = level + 1
	if upgradeId == "pedestal" then
		LabService.activateOwned(session)
		Sync.toast(session, string.format("Pedestal %d unlocked!", Economy.pedestalsOwned(profile, session.pass.vip)), "good")
	elseif upgradeId == "sentry" then
		WorldService.setSentryLevel(session.plotIndex, level + 1)
		Sync.toast(session, "Sentry upgraded - thieves will be zapped faster!", "good")
	else
		Sync.toast(session, up.name .. " upgraded to level " .. tostring(level + 1), "good")
	end
	LabService.updateLabels(session)
	Sync.push(session, true)
end

-- Tier-Up (rebirth) ----------------------------------------------------------

function LabService.tierUp(session: any)
	local profile = session.profile
	local cost = Economy.tierUpCost(profile.tier or 1)
	if profile.coins < cost then
		Sync.toast(session, string.format("You need %s coins to Tier Up", Util.formatNumber(cost)), "bad")
		return
	end
	profile.coins = 0
	profile.tier = (profile.tier or 1) + 1
	profile.stats.tierUps = (profile.stats.tierUps or 0) + 1
	-- Clear pedestal Zibbles (Index, upgrades, snacks and passes are kept)
	for i = 1, 10 do
		profile.slots[i] = nil
		session.ped[i].tank = 0
		WorldService.clearPedestalModel(session.plotIndex, i)
	end
	profile.slots = {}
	-- Free pedestal while under the cap
	local maxLevel = Economy.pedestalLevelMax(session.pass.vip == true)
	if (profile.upgrades.pedestal or 0) < maxLevel then
		profile.upgrades.pedestal = (profile.upgrades.pedestal or 0) + 1
	end
	-- Gifts
	local gift = Config.TierGifts[profile.tier] or Config.TierDefaultGift
	if gift and gift.snacks then
		for snackId, count in pairs(gift.snacks) do
			profile.snacks[snackId] = (profile.snacks[snackId] or 0) + count
		end
	end
	LabService.activateOwned(session)
	Sync.toast(session, string.format("LAB TIER %d! Income x%.2f, +1 pedestal slot and snacks!", profile.tier, Economy.tierMultiplier(profile.tier)), "achievement")
	Sync.announce(string.format("%s reached Lab Tier %d!", session.name, profile.tier), "tier")
	LabService.ensureStarter(session)
	LabService.processAchievements(session)
	LabService.updateLabels(session)
	Sync.push(session, true)
end

-- Daily -----------------------------------------------------------------------

function LabService.claimDaily(session: any)
	local profile = session.profile
	local reward = Economy.claimDaily(profile, os.time())
	if not reward then
		Sync.toast(session, "Daily reward already claimed - come back tomorrow!", "info")
		return
	end
	local text = string.format("Day %d reward: +%s coins", reward.day, Util.formatNumber(reward.coins))
	if reward.snacks then
		for snackId, count in pairs(reward.snacks) do
			text ..= string.format(", %dx %s", count, Config.Snacks[snackId].name)
		end
	end
	if reward.boostSeconds then
		text ..= ", 2x COINS 10 min"
	end
	Sync.toast(session, text, "achievement")
	LabService.processAchievements(session)
	Sync.push(session, true)
end

-- Lock -----------------------------------------------------------------------

function LabService.lock(session: any)
	local now = State.now()
	local profile = session.profile
	if (session.lockUntil or 0) > now then
		Sync.toast(session, "Your lab is already locked!", "info")
		return
	end
	if now < (session.lockCooldownUntil or 0) then
		Sync.toast(session, string.format("Lock recharging: %ds", math.ceil(session.lockCooldownUntil - now)), "bad")
		return
	end
	local duration = Economy.lockDuration(profile, session.pass)
	local cooldown = Economy.lockCooldown(session.pass)
	session.lockUntil = now + duration
	session.lockCooldownUntil = now + cooldown
	profile.stats.locks = (profile.stats.locks or 0) + 1
	if profile.tutorialStep == 3 then
		profile.tutorialStep = 4
	end
	if session.plot then
		WorldService.setShield(session.plotIndex, true, session.plot.color)
	end
	Sync.toast(session, string.format("Lab locked for %ds - thieves cannot snatch!", duration), "good")
	LabService.processAchievements(session)
	Sync.push(session)
end

-- Mutation Beam helper -------------------------------------------------------

function LabService.forceEvolve(session: any): (string?, string?)
	local profile = session.profile
	local owned = Economy.pedestalsOwned(profile, session.pass.vip)
	local candidates = {}
	for i = 1, owned do
		local z = profile.slots[i]
		if type(z) == "table" and Economy.nextFeed(z) ~= nil then
			table.insert(candidates, i)
		end
	end
	if #candidates == 0 then
		return nil, nil
	end
	local index = candidates[rng:NextInteger(1, #candidates)]
	local z = profile.slots[index]
	local oldName = Economy.displayName(z.species, z.stage or 1)
	local snackId, resultSpecies, resultStage = Economy.nextFeed(z)
	if not resultSpecies or not resultStage then
		return nil, nil
	end
	z.species = resultSpecies
	z.stage = resultStage
	LabService.placeZibbleModel(session, index, z, false)
	local ped = session.plot and session.plot.pedestals[index]
	if ped then
		WorldService.flashBeam(ped.topPos + Vector3.new(0, 16, 0), ped.topPos, Color3.fromRGB(190, 110, 255), 0.9)
	end
	local newName = Economy.displayName(z.species, z.stage)
	Sync.toast(session, string.format("MUTATION BEAM! %s evolved into %s!", oldName, newName), "achievement")
	LabService.recordDiscovery(session, z.species, z.stage)
	LabService.processAchievements(session)
	LabService.updateLabels(session)
	Sync.push(session, true)
	return oldName, newName
end

-- Per-second tick -------------------------------------------------------------

function LabService.tickSession(session: any, now: number, dt: number)
	if not session.active then
		return
	end
	local profile = session.profile
	local pass = session.pass
	profile.stats.timePlayed = (profile.stats.timePlayed or 0) + dt
	local ctx = Economy.context(profile, pass, State.rushUntil > now, (profile.buffs and profile.buffs.boostUntil or 0) > now)
	local owned = Economy.pedestalsOwned(profile, pass.vip)
	local cap = Economy.tankCapacity(profile)
	local total = 0
	for i = 1, owned do
		local z = profile.slots[i]
		if type(z) == "table" then
			local ps = session.ped[i]
			local inc = Economy.incomeFor(z.species, z.stage or 1, z.gold == true, ctx)
			total += inc
			ps.tank += inc * dt
			if ps.tank > cap then
				ps.tank = cap
			end
			if pass.autocollect and ps.tank >= 1 then
				local given = math.floor(ps.tank)
				ps.tank -= given
				profile.coins += given
				profile.stats.coinsEarned += given
			end
		end
	end
	if total > (profile.stats.bestIncome or 0) then
		profile.stats.bestIncome = math.floor(total)
	end
	-- Snack Club free snack
	if pass.snackclub and now - (session.lastSnackClub or 0) >= Config.SnackClubBerryInterval then
		if (profile.snacks.berry or 0) < Config.SnackClubBerryCap then
			profile.snacks.berry = (profile.snacks.berry or 0) + 1
			session.lastSnackClub = now
			Sync.toast(session, "+1 Berry Snack from Snack Club!", "good")
		end
	end
	if session.plot then
		local lockedOrShielded = ((session.lockUntil or 0) > now) or ((session.shieldUntil or 0) > now)
		local lockOnly = (session.lockUntil or 0) > now
		if session.plot.lockedVisual ~= lockedOrShielded then
			WorldService.setShield(session.plotIndex, lockedOrShielded, lockOnly and session.plot.color or Color3.fromRGB(120, 200, 255))
		elseif session.plot.lockedVisual then
			local wantColor = lockOnly and session.plot.color or Color3.fromRGB(120, 200, 255)
			if session.plot.shieldPart.Color ~= wantColor then
				WorldService.setShield(session.plotIndex, true, wantColor)
			end
		end
		if now - (session.lastLabel or 0) >= 1 then
			session.lastLabel = now
			LabService.updateLabels(session, ctx, owned, cap, now)
		end
	end
end

function LabService.tick(now: number, dt: number)
	for _, session in pairs(State.sessions) do
		if session.active then
			LabService.tickSession(session, now, dt)
		end
	end
end

return LabService
