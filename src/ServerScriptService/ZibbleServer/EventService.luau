--!strict
-- EventService: server-wide timed events (Snack Storm, Golden Zibble,
-- Mutation Beam, Rush Hour) with announcements and pickups.

local Workspace = workspace
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("ZibbleShared")
local Config = require(Shared:WaitForChild("Config"))
local Economy = require(Shared:WaitForChild("Economy"))
local Util = require(Shared:WaitForChild("Util"))

local State = require(script.Parent.State)
local WorldService = require(script.Parent.WorldService)
local Sync = require(script.Parent.Sync)
local LabService = require(script.Parent.LabService)
local SnatchService = require(script.Parent.SnatchService)

local EventService = {}
local rng = Random.new()
local nextEventAt = 0
local channel: { [number]: number } = {}

function EventService.init(now: number)
	nextEventAt = now + Config.FirstEventDelay
end

local function maxPlayerTier(): number
	local maxTier = 1
	for _, session in pairs(State.sessions) do
		if session.active then
			local tier = session.profile.tier or 1
			if tier > maxTier then
				maxTier = tier
			end
		end
	end
	return maxTier
end

local function onPickupTouched(pickup: Part, hit: BasePart)
	if not pickup.Parent or pickup:GetAttribute("Claimed") then
		return
	end
	local character = hit:FindFirstAncestorOfClass("Model")
	local player = character and Players:GetPlayerFromCharacter(character)
	local session = player and State.getSession(player)
	if not session or not session.active then
		return
	end
	local snackId = pickup:GetAttribute("SnackId")
	if type(snackId) ~= "string" or not Config.Snacks[snackId] then
		return
	end
	if (session.profile.snacks[snackId] or 0) >= 999 then
		Sync.toast(session, "Your snack bag is full for " .. Config.Snacks[snackId].name, "bad")
		return
	end
	pickup:SetAttribute("Claimed", true)
	session.profile.snacks[snackId] = (session.profile.snacks[snackId] or 0) + 1
	Sync.toast(session, "+1 " .. Config.Snacks[snackId].name .. " from the Snack Storm!", "good")
	Sync.push(session)
	pickup:Destroy()
end

local function startSnackStorm(now: number, duration: number)
	local tier = maxPlayerTier()
	local pool: { { any } }
	if tier >= 4 then
		pool = { { "thunder", 35 }, { "nebula", 20 }, { "spicy", 25 }, { "bolt", 20 } }
	elseif tier >= 3 then
		pool = { { "thunder", 30 }, { "spicy", 30 }, { "bolt", 25 }, { "crunch", 15 } }
	elseif tier >= 2 then
		pool = { { "spicy", 35 }, { "bolt", 30 }, { "crunch", 20 }, { "berry", 15 } }
	else
		pool = { { "bolt", 25 }, { "crunch", 35 }, { "berry", 40 } }
	end
	local ttl = math.min(duration, Config.SnackStormLife)
	for _ = 1, Config.SnackStormPickups do
		local angle = rng:NextNumber() * 360
		local radius = 12 + rng:NextNumber() * 36
		local pos = WorldService.polar(angle, radius)
		local snackId = Util.weightedPick(pool, function()
			return rng:NextNumber()
		end)
		local pickup = WorldService.spawnPickup(snackId, Vector3.new(pos.X, WorldService.plazaY + 0.3, pos.Z), ttl + 2)
		table.insert(State.eventPickups, pickup)
		pickup.Touched:Connect(function(hit)
			onPickupTouched(pickup, hit)
		end)
	end
end

local function startGoldenZibble(now: number)
	local tier = maxPlayerTier()
	local pool: { { any } } = {}
	local seen: { [string]: boolean } = {}
	for _, podId in ipairs(Config.PodOrder) do
		local pod = Config.Pods[podId]
		if pod.tier <= tier then
			for _, entry in ipairs(pod.odds) do
				if not seen[entry[1]] then
					seen[entry[1]] = true
					table.insert(pool, { entry[1], entry[2] })
				end
			end
		end
	end
	if #pool == 0 then
		table.insert(pool, { "blobbo", 1 })
	end
	local species = Util.weightedPick(pool, function()
		return rng:NextNumber()
	end)
	local sp = Config.Species[species]
	local zibble = {
		id = "event_" .. tostring(os.time()) .. "_" .. tostring(rng:NextInteger(1000, 9999)),
		species = species,
		stage = 2,
		gold = true,
		podCost = Config.Pods[sp.pod].cost,
		snackSpent = 0,
		bornAt = os.time(),
	}
	local model, height = WorldService.buildZibbleModel(species, 2, true)
	model.Parent = Workspace
	WorldService.setEventPedestalZibble(zibble, model, height)
	if WorldService.eventPedestal then
		WorldService.eventPedestal.label.Text = string.format('<font color="#ffd246">GOLDEN %s</font>\n<font color="#ffffff">Hold near the pedestal to claim</font>', string.upper(Economy.displayName(species, 2)))
	end
	State.activeEvent.data.golden = zibble
	State.activeEvent.data.claimedBy = nil
	table.clear(channel)
end

local function doMutationBeam()
	local candidates = {}
	for _, session in pairs(State.sessions) do
		if session.active and session.plotIndex then
			local owned = Economy.pedestalsOwned(session.profile, session.pass.vip)
			for i = 1, owned do
				local z = session.profile.slots[i]
				if type(z) == "table" and Economy.nextFeed(z) ~= nil then
					table.insert(candidates, session)
					break
				end
			end
		end
	end
	if #candidates == 0 then
		Sync.announce("MUTATION BEAM fizzled - no Zibble could evolve!", "event")
		return
	end
	local session = candidates[rng:NextInteger(1, #candidates)]
	local oldName, newName = LabService.forceEvolve(session)
	if oldName and newName then
		Sync.announce(string.format("MUTATION BEAM hit %s's lab: %s evolved into %s!", session.name, oldName, newName), "event")
	end
end

function EventService.startEvent(id: string, now: number)
	local def = Config.Events[id]
	if not def then
		return
	end
	State.activeEvent = { id = id, endsAt = now + def.duration, data = {} }
	if id == "rushHour" then
		State.rushUntil = now + def.duration
	end
	Sync.announce(def.name .. " " .. def.desc, "event")
	if id == "snackStorm" then
		startSnackStorm(now, def.duration)
	elseif id == "goldenZibble" then
		startGoldenZibble(now)
	elseif id == "mutationBeam" then
		doMutationBeam()
	end
	Sync.pushAll(true)
end

local function pickEvent(): string
	local pool = {}
	for _, id in ipairs(Config.EventOrder) do
		local def = Config.Events[id]
		table.insert(pool, { id, def and def.weight or 1 })
	end
	return Util.weightedPick(pool, function()
		return rng:NextNumber()
	end)
end

local function finishEvent(active: any, now: number)
	if active.id == "snackStorm" then
		for _, p in ipairs(State.eventPickups) do
			if p.Parent then
				p:Destroy()
			end
		end
		State.eventPickups = {}
	elseif active.id == "goldenZibble" then
		if not active.data.claimedBy then
			WorldService.setEventPedestalZibble(nil)
			if WorldService.eventPedestal then
				WorldService.eventPedestal.label.Text = "EVENT PEDESTAL"
			end
		end
	elseif active.id == "rushHour" then
		State.rushUntil = 0
	end
	State.activeEvent = nil
	table.clear(channel)
	nextEventAt = now + Config.EventMinGap + rng:NextNumber() * (Config.EventMaxGap - Config.EventMinGap)
	Sync.pushAll(true)
end

local function tickGolden(active: any, now: number, dt: number)
	if active.data.claimedBy then
		return
	end
	local ep = WorldService.eventPedestal
	if not ep then
		return
	end
	local claimPos = ep.topPos
	for _, session in pairs(State.sessions) do
		if session.active and not session.carried then
			local hrp = SnatchService.getHRP(session.player)
			if hrp then
				local d = (hrp.Position - claimPos).Magnitude
				if d <= 9 then
					local current = (channel[session.userId] or 0) + dt
					channel[session.userId] = current
					if current >= Config.GoldenChannelSeconds then
						local zibble = active.data.golden
						active.data.claimedBy = session.userId
						WorldService.setEventPedestalZibble(nil)
						if ep.label then
							ep.label.Text = "EVENT PEDESTAL"
						end
						SnatchService.startCarry(session, zibble, 0, 0, "the plaza")
						Sync.announce(string.format("%s grabbed the GOLDEN ZIBBLE! Stop them before they get home!", session.name), "event")
						Sync.toast(session, "Run home to place the Golden Zibble!", "good")
						Sync.push(session, true)
					end
				else
					channel[session.userId] = math.max(0, (channel[session.userId] or 0) - dt * 2)
				end
			end
		end
	end
end

function EventService.tick(now: number, dt: number)
	local active = State.activeEvent
	if active then
		if active.id == "goldenZibble" then
			tickGolden(active, now, dt)
		end
		if now >= active.endsAt then
			finishEvent(active, now)
		end
	elseif now >= nextEventAt then
		EventService.startEvent(pickEvent(), now)
	end
end

return EventService
