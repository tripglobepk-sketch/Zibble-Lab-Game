--!strict
-- SnatchService: stealing Zibbles (carry, place, swat, sentry, alarms, insurance).

local Workspace = workspace
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("ZibbleShared")
local Config = require(Shared:WaitForChild("Config"))
local Economy = require(Shared:WaitForChild("Economy"))
local Util = require(Shared:WaitForChild("Util"))

local State = require(script.Parent.State)
local WorldService = require(script.Parent.WorldService)
local Sync = require(script.Parent.Sync)
local LabService = require(script.Parent.LabService)

local SnatchService = {}

local function getHRP(player: Player): BasePart?
	local char = player.Character
	if not char then
		return nil
	end
	local hrp = char:FindFirstChild("HumanoidRootPart")
	if hrp and hrp:IsA("BasePart") then
		return hrp
	end
	return nil
end
SnatchService.getHRP = getHRP

local function getHumanoid(player: Player): Humanoid?
	local char = player.Character
	if not char then
		return nil
	end
	local hum = char:FindFirstChildOfClass("Humanoid")
	return hum
end

function SnatchService.updateSpeed(session: any, now: number)
	local hum = getHumanoid(session.player)
	if not hum or hum.Health <= 0 then
		return
	end
	local speed = 16
	if (session.stunUntil or 0) > now then
		speed = 0
	elseif session.carried then
		speed = 16 * Economy.carrySlowFactor(session.pass)
	end
	if math.abs(hum.WalkSpeed - speed) > 0.05 then
		hum.WalkSpeed = speed
	end
end

function SnatchService.canSnatch(thief: any, owner: any, pedIndex: number, now: number): (boolean, string?)
	if not owner or not owner.active or not owner.plotIndex then
		return false, "That lab is empty"
	end
	if owner.userId == thief.userId then
		return false, "That is your own Zibble"
	end
	if thief.carried then
		return false, "Your hands are full!"
	end
	if (thief.stunUntil or 0) > now then
		return false, "You are stunned!"
	end
	if (thief.snatchCdUntil or 0) > now then
		return false, "Slow down!"
	end
	if (owner.shieldUntil or 0) > now then
		return false, "Newbie shield is active"
	end
	if (owner.lockUntil or 0) > now then
		return false, string.format("Lab locked for %ds", math.ceil(owner.lockUntil - now))
	end
	local owned = Economy.pedestalsOwned(owner.profile, owner.pass.vip)
	if pedIndex < 1 or pedIndex > owned then
		return false, "Empty pedestal"
	end
	local z = owner.profile.slots[pedIndex]
	if type(z) ~= "table" then
		return false, "Empty pedestal"
	end
	local ps = owner.ped[pedIndex]
	if (ps.protectedUntil or 0) > now then
		return false, string.format("Protected for %ds", math.ceil(ps.protectedUntil - now))
	end
	if not LabService.findEmptyPedestal(thief) then
		return false, "You need a free pedestal at home"
	end
	return true, nil
end

function SnatchService.snatch(session: any, ownerUserId: number, pedIndex: number)
	pedIndex = math.floor(pedIndex)
	local now = State.now()
	local owner = State.getSessionByUserId(ownerUserId)
	if not owner or owner == session then
		return
	end
	local ok, reason = SnatchService.canSnatch(session, owner, pedIndex, now)
	if not ok then
		Sync.toast(session, reason or "You cannot snatch that Zibble", "bad")
		return
	end
	local hrp = getHRP(session.player)
	if not hrp then
		return
	end
	local ped = owner.plot and owner.plot.pedestals[pedIndex]
	if not ped then
		return
	end
	if (hrp.Position - ped.topPos).Magnitude > Config.SnatchRange then
		Sync.toast(session, "Walk closer to that pedestal to snatch it!", "bad")
		return
	end
	local ops = owner.ped[pedIndex]
	local tank = math.floor(ops.tank or 0)
	ops.tank = 0
	if tank > 0 then
		owner.profile.coins += tank
		owner.profile.stats.coinsEarned = (owner.profile.stats.coinsEarned or 0) + tank
	end
	local z = owner.profile.slots[pedIndex]
	owner.profile.slots[pedIndex] = nil
	ops.protectedUntil = 0
	local model = WorldService.takePedestalModel(owner.plotIndex, pedIndex)
	if not model then
		model = WorldService.buildZibbleModel(z.species, z.stage or 1, z.gold == true)
	end
	model.Parent = Workspace
	session.carried = {
		zibble = z,
		fromUserId = owner.userId,
		fromIndex = pedIndex,
		fromName = owner.name,
		model = model,
	}
	session.snatchCdUntil = now + 1
	-- insurance for the owner (anti-frustration)
	local insurance = Economy.insuranceValue(z)
	if insurance > 0 then
		owner.profile.coins += insurance
		owner.profile.stats.coinsEarned = (owner.profile.stats.coinsEarned or 0) + insurance
		if tank > 0 then
			Sync.toast(owner, string.format("%s snatched %s! Insurance +%s coins, tank +%s coins.", session.name, Economy.displayName(z.species, z.stage or 1), Util.formatNumber(insurance), Util.formatNumber(tank)), "bad")
		else
			Sync.toast(owner, string.format("%s snatched your %s! Insurance +%s coins.", session.name, Economy.displayName(z.species, z.stage or 1), Util.formatNumber(insurance)), "bad")
		end
	else
		Sync.toast(owner, string.format("%s snatched your %s!", session.name, Economy.displayName(z.species, z.stage or 1)), "bad")
	end
	Sync.send(owner.player, "Alert", { text = session.name .. " is snatching your " .. Economy.displayName(z.species, z.stage or 1) .. "!", kind = "bad" })
	Sync.toast(session, string.format("Snatched %s! Run home before you get swatted!", Economy.displayName(z.species, z.stage or 1)), "good")
	local ohrp = getHRP(owner.player)
	WorldService.flashBeam(ped.topPos + Vector3.new(0, 1, 0), (ohrp and ohrp.Position or ped.topPos) + Vector3.new(0, 4, 0), Color3.fromRGB(255, 90, 90), 0.35)
	SnatchService.updateSpeed(session, now)
	LabService.updateLabels(owner)
	Sync.push(owner, true)
	Sync.push(session, true)
end

function SnatchService.startCarry(session: any, zibble: any, fromUserId: number, fromIndex: number, fromName: string): boolean
	if session.carried then
		return false
	end
	local model = WorldService.buildZibbleModel(zibble.species, zibble.stage or 1, zibble.gold == true)
	model.Parent = Workspace
	session.carried = {
		zibble = zibble,
		fromUserId = fromUserId,
		fromIndex = fromIndex,
		fromName = fromName,
		model = model,
	}
	SnatchService.updateSpeed(session, State.now())
	return true
end

function SnatchService.giveZibbleToOwner(owner: any, z: any, preferredIndex: number?, announce: boolean?)
	local owned = Economy.pedestalsOwned(owner.profile, owner.pass.vip)
	local index = nil
	if preferredIndex and preferredIndex >= 1 and preferredIndex <= owned and owner.profile.slots[preferredIndex] == nil and not owner.reserved[preferredIndex] then
		index = preferredIndex
	end
	if not index then
		index = LabService.findEmptyPedestal(owner)
	end
	local name = Economy.displayName(z.species, z.stage or 1)
	if index then
		owner.profile.slots[index] = z
		LabService.placeZibbleModel(owner, index, z, true)
		if announce then
			Sync.toast(owner, string.format("%s is back on your pedestal!", name), "good")
		end
		LabService.updateLabels(owner)
		Sync.push(owner, true)
		return true
	end
	local refund = Economy.sellValue(z)
	owner.profile.coins += refund
	owner.profile.stats.coinsEarned = (owner.profile.stats.coinsEarned or 0) + refund
	Sync.toast(owner, string.format("No room for %s - auto-sold for %s coins", name, Util.formatNumber(refund)), "coins")
	Sync.push(owner, true)
	return false
end

function SnatchService.returnZibble(carried: any, fallback: any?)
	local owner = State.getSessionByUserId(carried.fromUserId)
	if carried.fromUserId == 0 or not owner then
		-- plaza event Zibble (or owner gone): give it to the fallback (the swatter) if any
		if fallback and fallback.active then
			local index = LabService.findEmptyPedestal(fallback)
			if index then
				fallback.profile.slots[index] = carried.zibble
				LabService.placeZibbleModel(fallback, index, carried.zibble, true)
				Sync.toast(fallback, string.format("You grabbed %s!", Economy.displayName(carried.zibble.species, carried.zibble.stage or 1)), "good")
				LabService.updateLabels(fallback)
			else
				local refund = Economy.sellValue(carried.zibble)
				fallback.profile.coins += refund
				fallback.profile.stats.coinsEarned = (fallback.profile.stats.coinsEarned or 0) + refund
				Sync.toast(fallback, string.format("No room - auto-sold for %s coins", Util.formatNumber(refund)), "coins")
			end
			Sync.push(fallback, true)
		end
		return
	end
	if owner.active and owner.plotIndex then
		SnatchService.giveZibbleToOwner(owner, carried.zibble, carried.fromIndex, true)
	end
end

-- Drops the carried Zibble (swatted, died, left). fallbackSelf: try to keep it for the carrier.
function SnatchService.drop(session: any, fallbackSelf: boolean?, reason: string?)
	local carried = session.carried
	if not carried then
		return
	end
	session.carried = nil
	if carried.model then
		carried.model:Destroy()
	end
	if fallbackSelf then
		local index = LabService.findEmptyPedestal(session)
		if index then
			session.profile.slots[index] = carried.zibble
			LabService.placeZibbleModel(session, index, carried.zibble, true)
			LabService.updateLabels(session)
			Sync.push(session, true)
			return
		end
		local refund = Economy.sellValue(carried.zibble)
		session.profile.coins += refund
		session.profile.stats.coinsEarned = (session.profile.stats.coinsEarned or 0) + refund
		Sync.toast(session, string.format("No room - auto-sold for %s coins", Util.formatNumber(refund)), "coins")
		Sync.push(session, true)
		return
	end
	SnatchService.returnZibble(carried, nil)
	if reason then
		Sync.toast(session, reason, "info")
	end
	SnatchService.updateSpeed(session, State.now())
	Sync.push(session, true)
end

function SnatchService.place(session: any, forced: boolean?): boolean
	local now = State.now()
	local carried = session.carried
	if not carried then
		return false
	end
	if not session.plot or not session.plotIndex then
		return false
	end
	local hrp = getHRP(session.player)
	local center = WorldService.plotCenter(session.plotIndex)
	if hrp and not forced then
		local dx = hrp.Position.X - center.X
		local dz = hrp.Position.Z - center.Z
		local limit = Config.World.PlotSize * 0.5 + 2
		if dx * dx + dz * dz > limit * limit then
			Sync.toast(session, "Bring it to your own lab to place it!", "info")
			return false
		end
	end
	local index = LabService.findEmptyPedestal(session)
	if not index then
		if forced then
			local refund = Economy.sellValue(carried.zibble)
			session.profile.coins += refund
			session.profile.stats.coinsEarned = (session.profile.stats.coinsEarned or 0) + refund
			if carried.model then
				carried.model:Destroy()
			end
			session.carried = nil
			Sync.toast(session, string.format("No free pedestal - auto-sold for %s coins", Util.formatNumber(refund)), "coins")
			SnatchService.updateSpeed(session, now)
			Sync.push(session, true)
			return true
		end
		Sync.toast(session, "You need a free pedestal to place it!", "bad")
		return false
	end
	local z = carried.zibble
	session.profile.slots[index] = z
	if carried.model then
		carried.model:Destroy()
	end
	session.carried = nil
	LabService.placeZibbleModel(session, index, z, true)
	session.ped[index].tank = 0
	session.ped[index].protectedUntil = now + Config.PlaceProtectSeconds
	local profile = session.profile
	if carried.fromUserId > 0 then
		profile.stats.snatches = (profile.stats.snatches or 0) + 1
		if profile.tutorialStep == 4 then
			profile.tutorialStep = 5
		end
	end
	local name = Economy.displayName(z.species, z.stage or 1)
	if carried.fromName == "the plaza" then
		Sync.announce(string.format("%s stole the GOLDEN ZIBBLE (%s)!", session.name, name), "event")
	else
		Sync.toast(session, string.format("%s is now yours on pedestal %d!", name, index), "good")
	end
	LabService.processAchievements(session)
	LabService.updateLabels(session)
	SnatchService.updateSpeed(session, now)
	Sync.push(session, true)
	return true
end

function SnatchService.swat(session: any)
	local now = State.now()
	if (session.swatCdUntil or 0) > now then
		return
	end
	if session.carried then
		Sync.toast(session, "Your hands are full - place the Zibble first!", "info")
		return
	end
	local hrp = getHRP(session.player)
	if not hrp then
		return
	end
	session.swatCdUntil = now + Config.SwatCooldown
	local best = nil
	local bestDist = Config.SwatRange + 0.01
	for _, other in pairs(State.sessions) do
		if other ~= session and other.active and other.carried then
			local ohrp = getHRP(other.player)
			if ohrp then
				local d = (ohrp.Position - hrp.Position).Magnitude
				if d <= bestDist then
					best = other
					bestDist = d
				end
			end
		end
	end
	local swingEnd = hrp.Position + hrp.CFrame.LookVector * 7 + Vector3.new(0, 2, 0)
	WorldService.flashBeam(hrp.Position + Vector3.new(0, 2, 0), swingEnd, Color3.fromRGB(0, 230, 180), 0.15)
	if not best then
		return
	end
	local carried = best.carried
	best.carried = nil
	if carried.model then
		carried.model:Destroy()
	end
	local bhrp = getHRP(best.player)
	WorldService.flashBeam(hrp.Position + Vector3.new(0, 3, 0), (bhrp and bhrp.Position or hrp.Position) + Vector3.new(0, 4, 0), Color3.fromRGB(255, 230, 120), 0.25)
	local zname = Economy.displayName(carried.zibble.species, carried.zibble.stage or 1)
	Sync.toast(best, string.format("SWATTED! You dropped %s!", zname), "bad")
	Sync.send(best.player, "Alert", { text = "You were swatted by " .. session.name .. "!", kind = "bad" })
	if carried.fromUserId == session.userId then
		session.profile.stats.defends = (session.profile.stats.defends or 0) + 1
		Sync.toast(session, "Got your " .. zname .. " back! Nice swat!", "good")
	end
	SnatchService.updateSpeed(best, now)
	SnatchService.returnZibble(carried, session)
	LabService.processAchievements(session)
	Sync.push(session, true)
	Sync.push(best, true)
end

function SnatchService.updateCarriers(now: number)
	for _, session in pairs(State.sessions) do
		if session.active then
			local carried = session.carried
			if carried then
				local hrp = getHRP(session.player)
				local hum = getHumanoid(session.player)
				if not hrp or not hum or hum.Health <= 0 then
					SnatchService.drop(session, false, "You dropped what you were carrying.")
				else
					if carried.model then
						carried.model:PivotTo(CFrame.new(hrp.Position + Vector3.new(0, 5.2, 0)))
					end
					if session.plotIndex and LabService.findEmptyPedestal(session) then
						local center = WorldService.plotCenter(session.plotIndex)
						local dx = hrp.Position.X - center.X
						local dz = hrp.Position.Z - center.Z
						local half = Config.World.PlotSize * 0.5
						if dx * dx + dz * dz <= half * half then
							SnatchService.place(session, false)
						end
					end
				end
			end
			SnatchService.updateSpeed(session, now)
		end
	end
end

function SnatchService.sentryTick(now: number)
	for _, owner in pairs(State.sessions) do
		if owner.active and owner.plotIndex then
			local interval = Economy.sentryInterval(owner.profile)
			if interval and now - (owner.lastZap or 0) >= interval then
				local center = WorldService.plotCenter(owner.plotIndex)
				local radius = Config.World.PlotSize * 0.5 + 2
				for _, thief in pairs(State.sessions) do
					if thief ~= owner and thief.active and thief.carried and (thief.stunUntil or 0) <= now then
						local hrp = getHRP(thief.player)
						if hrp then
							local dx = hrp.Position.X - center.X
							local dz = hrp.Position.Z - center.Z
							if dx * dx + dz * dz <= radius * radius then
								owner.lastZap = now
								thief.stunUntil = now + Config.SentryStunSeconds
								SnatchService.updateSpeed(thief, now)
								local ball = owner.plot.sentryBall
								WorldService.flashBeam(ball.Position, hrp.Position + Vector3.new(0, 3, 0), Color3.fromRGB(255, 90, 90), 0.3)
								Sync.toast(thief, "ZAPPED by the lab Sentry!", "bad")
								Sync.send(thief.player, "Alert", { text = "ZAPPED by the Sentry!", kind = "bad" })
								break
							end
						end
					end
				end
			end
		end
	end
end

function SnatchService.onLeave(session: any)
	local carried = session.carried
	if not carried then
		return
	end
	session.carried = nil
	if carried.model then
		carried.model:Destroy()
	end
	local owner = State.getSessionByUserId(carried.fromUserId)
	if owner and owner.active and owner.plotIndex then
		SnatchService.giveZibbleToOwner(owner, carried.zibble, carried.fromIndex, true)
	elseif carried.fromUserId > 0 then
		-- owner is gone: keep it in the leaver's saved lab if there is room, otherwise sell it
		local index = LabService.findEmptyPedestal(session)
		if index then
			session.profile.slots[index] = carried.zibble
		else
			local refund = Economy.sellValue(carried.zibble)
			session.profile.coins += refund
			session.profile.stats.coinsEarned = (session.profile.stats.coinsEarned or 0) + refund
		end
	end
end

return SnatchService
