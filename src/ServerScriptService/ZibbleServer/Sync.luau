--!strict
-- Builds per-player state snapshots and pushes them to clients.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("ZibbleShared")
local Config = require(Shared:WaitForChild("Config"))
local Economy = require(Shared:WaitForChild("Economy"))

local State = require(script.Parent.State)

local Sync = {}

function Sync.send(player: Player, kind: string, payload: any)
	local signal = State.signal
	if signal then
		signal:FireClient(player, kind, payload)
	end
end

function Sync.toast(session: any, text: string, kind: string?)
	if not session or not session.active then
		return
	end
	Sync.send(session.player, "Toast", { text = text, kind = kind or "info" })
end

function Sync.announce(text: string, kind: string?)
	local signal = State.signal
	if signal then
		signal:FireAllClients("Announce", { text = text, kind = kind or "info" })
	end
end

local function copyTable(source: any): any
	local out = {}
	for k, v in pairs(source or {}) do
		out[k] = v
	end
	return out
end

function Sync.buildState(session: any, full: boolean, now: number): any
	local profile = session.profile
	local pass = session.pass or {}
	local boostActive = (profile.buffs and profile.buffs.boostUntil or 0) > now
	local ctx = Economy.context(profile, pass, State.rushUntil > now, boostActive)
	local owned = Economy.pedestalsOwned(profile, pass.vip)
	local tankCap = Economy.tankCapacity(profile)
	local pedestals: any = {}
	local totalIncome = 0
	for i = 1, owned do
		local z = profile.slots[i]
		if z then
			local ps = session.ped[i]
			local income = Economy.incomeFor(z.species, z.stage or 1, z.gold == true, ctx)
			totalIncome += income
			pedestals[i] = {
				s = z.species,
				st = z.stage or 1,
				gold = z.gold == true,
				tank = math.floor(((ps and ps.tank) or 0) + 0.5),
				cap = tankCap,
				income = income,
				needs = Economy.nextFeed(z),
				prot = math.max(0, ((ps and ps.protectedUntil) or 0) - now),
			}
		else
			pedestals[i] = false
		end
	end
	local indexCopy = {}
	local indexCount = 0
	for k, v in pairs(profile.index or {}) do
		if v then
			indexCopy[k] = true
			indexCount += 1
		end
	end
	local daily = Economy.dailyState(profile, os.time())
	local snap: any = {
		now = now,
		coins = math.floor(profile.coins),
		tier = profile.tier,
		tierMult = Economy.tierMultiplier(profile.tier),
		income = totalIncome,
		slots = owned,
		maxSlots = Config.StartPedestals + Economy.pedestalLevelMax(pass.vip == true),
		upgrades = copyTable(profile.upgrades),
		snacks = copyTable(profile.snacks),
		pedestals = pedestals,
		index = indexCopy,
		indexCount = indexCount,
		indexBonus = ctx.indexMult - 1,
		daily = { canClaim = daily.canClaim, nextDay = daily.nextDay, streak = daily.streak, claimedToday = daily.claimedToday },
		pass = copyTable(pass),
		buffs = {
			boostLeft = math.max(0, (profile.buffs and profile.buffs.boostUntil or 0) - now),
			lockLeft = math.max(0, (session.lockUntil or 0) - now),
			lockCdLeft = math.max(0, (session.lockCooldownUntil or 0) - now),
			shieldLeft = math.max(0, (session.shieldUntil or 0) - now),
			rushLeft = math.max(0, State.rushUntil - now),
			stunLeft = math.max(0, (session.stunUntil or 0) - now),
		},
		plotIndex = session.plotIndex,
		carried = nil,
		tutorialStep = profile.tutorialStep or 0,
		tutorialMax = Config.TutorialMax,
		achievements = copyTable(profile.achievements),
		stats = copyTable(profile.stats),
		event = nil,
		tierUpCost = Economy.tierUpCost(profile.tier),
		sentry = Economy.sentryInterval(profile) ~= nil,
		trade = session.tradeId ~= nil,
		tradeRequest = session.tradeRequest and { from = session.tradeRequest.fromName, expires = session.tradeRequest.expires } or nil,
	}
	if session.carried then
		local cz = session.carried.zibble
		snap.carried = {
			name = Economy.displayName(cz.species, cz.stage),
			species = cz.species,
			stage = cz.stage,
			gold = cz.gold == true,
			fromName = session.carried.fromName or "the plaza",
		}
	end
	if State.activeEvent then
		snap.event = { id = State.activeEvent.id, endsAt = State.activeEvent.endsAt }
	end
	if full then
		local plots: any = {}
		for _, s in pairs(State.sessions) do
			if s.active and s.plotIndex then
				local ownedS = Economy.pedestalsOwned(s.profile, s.pass or {})
				local items: any = {}
				for i = 1, ownedS do
					local z = s.profile.slots[i]
					if z then
						local ps = s.ped[i]
						items[i] = {
							s = z.species,
							st = z.stage or 1,
							gold = z.gold == true,
							prot = math.max(0, ((ps and ps.protectedUntil) or 0) - now),
						}
					end
				end
				plots[s.plotIndex] = {
					ownerId = s.userId,
					name = s.name,
					locked = (s.lockUntil or 0) > now,
					lockLeft = math.max(0, (s.lockUntil or 0) - now),
					shield = (s.shieldUntil or 0) > now,
					shieldLeft = math.max(0, (s.shieldUntil or 0) - now),
					items = items,
				}
			end
		end
		snap.plots = plots
	end
	return snap
end

function Sync.push(session: any, full: boolean?)
	if not session or not session.active then
		return
	end
	Sync.send(session.player, "State", Sync.buildState(session, full == true, State.now()))
end

function Sync.pushAll(full: boolean?)
	for _, session in pairs(State.sessions) do
		if session.active then
			Sync.push(session, full)
		end
	end
end

return Sync
