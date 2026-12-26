--!strict
-- TradeService: secure, server-validated Zibble trading with offers, double
-- confirmation, capacity checks and automatic timeout.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("ZibbleShared")
local Config = require(Shared:WaitForChild("Config"))
local Economy = require(Shared:WaitForChild("Economy"))
local Util = require(Shared:WaitForChild("Util"))

local State = require(script.Parent.State)
local Sync = require(script.Parent.Sync)
local LabService = require(script.Parent.LabService)
local WorldService = require(script.Parent.WorldService)

local TradeService = {}
local trades: { [string]: any } = {}

local function otherSide(side: string): string
	return side == "a" and "b" or "a"
end

local function sideOf(trade: any, session: any): string?
	if trade.a == session then
		return "a"
	elseif trade.b == session then
		return "b"
	end
	return nil
end

local function offerDetails(session: any, indices: { number }): { any }
	local out = {}
	for _, idx in ipairs(indices) do
		local z = session.profile.slots[idx]
		if type(z) == "table" then
			table.insert(out, { s = z.species, st = z.stage or 1, gold = z.gold == true })
		end
	end
	return out
end

local function viewFor(trade: any, side: string): any
	local me = trade[side]
	local other = trade[otherSide(side)]
	local myItems = {}
	local owned = Economy.pedestalsOwned(me.profile, me.pass.vip)
	for i = 1, owned do
		local z = me.profile.slots[i]
		if type(z) == "table" then
			table.insert(myItems, { index = i, s = z.species, st = z.stage or 1, gold = z.gold == true })
		end
	end
	return {
		id = trade.id,
		side = side,
		myItems = myItems,
		myOffer = trade.offers[side],
		theirOffer = offerDetails(other, trade.offers[otherSide(side)]),
		myConfirmed = trade.confirmed[side],
		theirConfirmed = trade.confirmed[otherSide(side)],
		theirName = other.name,
		expiresAt = trade.expiresAt,
	}
end

local function pushTrade(trade: any)
	Sync.send(trade.a.player, "Trade", viewFor(trade, "a"))
	Sync.send(trade.b.player, "Trade", viewFor(trade, "b"))
end

local function closeTrade(trade: any, reason: string?)
	trades[trade.id] = nil
	for _, side in ipairs({ "a", "b" }) do
		local session = trade[side]
		if session and session.tradeId == trade.id then
			session.tradeId = nil
			Sync.send(session.player, "TradeClosed", { reason = reason or "Trade closed" })
			Sync.push(session, true)
		end
	end
end

function TradeService.request(session: any, targetUserId: number)
	local now = State.now()
	local target = State.getSessionByUserId(targetUserId)
	if not target or target == session or not target.active then
		Sync.toast(session, "That scientist is not available.", "bad")
		return
	end
	if session.tradeId or target.tradeId then
		Sync.toast(session, "One of you is already trading.", "bad")
		return
	end
	if target.tradeRequest and target.tradeRequest.expires > now then
		Sync.toast(session, target.name .. " already has a trade request.", "bad")
		return
	end
	target.tradeRequest = { fromUserId = session.userId, fromName = session.name, expires = now + 30 }
	Sync.send(target.player, "TradeRequest", { fromName = session.name })
	Sync.toast(session, "Trade request sent to " .. target.name .. ".", "info")
	Sync.push(target)
end

function TradeService.respond(session: any, accept: boolean)
	local now = State.now()
	local req = session.tradeRequest
	session.tradeRequest = nil
	if not req or req.expires < now then
		Sync.toast(session, "That trade request expired.", "bad")
		return
	end
	local other = State.getSessionByUserId(req.fromUserId)
	if not accept then
		if other then
			Sync.toast(other, session.name .. " declined the trade.", "info")
		end
		Sync.push(session)
		return
	end
	if not other or not other.active then
		Sync.toast(session, "They left the server.", "bad")
		return
	end
	if session.tradeId or other.tradeId then
		Sync.toast(session, "One of you is already trading.", "bad")
		return
	end
	State.tradeSeq += 1
	local id = "trade_" .. tostring(State.tradeSeq)
	local trade = {
		id = id,
		a = other,
		b = session,
		offers = { a = {}, b = {} },
		confirmed = { a = false, b = false },
		expiresAt = now + Config.TradeTimeout,
	}
	trades[id] = trade
	other.tradeId = id
	session.tradeId = id
	pushTrade(trade)
	Sync.push(session)
	Sync.push(other)
end

function TradeService.offer(session: any, indices: any)
	local trade = trades[session.tradeId or ""]
	if not trade then
		return
	end
	local side = sideOf(trade, session)
	if not side then
		return
	end
	if trade.confirmed[side] then
		Sync.toast(session, "You already confirmed - cancel to change your offer.", "bad")
		return
	end
	if type(indices) ~= "table" then
		return
	end
	local owned = Economy.pedestalsOwned(session.profile, session.pass.vip)
	local clean: { number } = {}
	local seen: { [number]: boolean } = {}
	for _, raw in ipairs(indices) do
		if type(raw) == "number" and #clean < Config.TradeMaxItems then
			local idx = math.floor(raw)
			if idx >= 1 and idx <= owned and not seen[idx] and type(session.profile.slots[idx]) == "table" then
				seen[idx] = true
				table.insert(clean, idx)
			end
		end
	end
	trade.offers[side] = clean
	trade.confirmed = { a = false, b = false }
	pushTrade(trade)
end

local function getPos(session: any): Vector3?
	local char = session.player.Character
	if not char then
		return nil
	end
	local hrp = char:FindFirstChild("HumanoidRootPart")
	if hrp and hrp:IsA("BasePart") then
		return hrp.Position
	end
	return nil
end

function TradeService.confirm(session: any)
	local now = State.now()
	local trade = trades[session.tradeId or ""]
	if not trade then
		return
	end
	local side = sideOf(trade, session)
	if not side then
		return
	end
	local other = trade[otherSide(side)]
	local myOffer = trade.offers[side]
	local theirOffer = trade.offers[otherSide(side)]
	if #myOffer == 0 then
		Sync.toast(session, "Offer at least one Zibble first.", "bad")
		return
	end
	if #theirOffer == 0 then
		Sync.toast(session, "Waiting for " .. other.name .. " to offer a Zibble.", "bad")
		return
	end
	local a = getPos(trade.a)
	local b = getPos(trade.b)
	if not a or not b or (a - b).Magnitude > Config.TradeRange then
		Sync.toast(session, "Both traders must stand close together (Trade Hub).", "bad")
		return
	end
	if trade.confirmed[side] then
		return
	end
	trade.confirmed[side] = true
	if trade.confirmed.a and trade.confirmed.b then
		TradeService.execute(trade)
	else
		pushTrade(trade)
		Sync.toast(session, "Offer locked in - waiting for " .. other.name .. ".", "info")
	end
end

function TradeService.execute(trade: any)
	local a = trade.a
	local b = trade.b
	local offersA = trade.offers.a
	local offersB = trade.offers.b
	-- Validate all offered items still exist
	local itemsA, itemsB = {}, {}
	for _, idx in ipairs(offersA) do
		local z = a.profile.slots[idx]
		if type(z) ~= "table" then
			closeTrade(trade, "Trade cancelled - an offered Zibble moved.")
			return
		end
		table.insert(itemsA, { index = idx, zibble = z })
	end
	for _, idx in ipairs(offersB) do
		local z = b.profile.slots[idx]
		if type(z) ~= "table" then
			closeTrade(trade, "Trade cancelled - an offered Zibble moved.")
			return
		end
		table.insert(itemsB, { index = idx, zibble = z })
	end
	-- Count free pedestals after removing offered items
	local ownedA = Economy.pedestalsOwned(a.profile, a.pass.vip)
	local ownedB = Economy.pedestalsOwned(b.profile, b.pass.vip)
	local offeredA: { [number]: boolean } = {}
	for _, item in ipairs(itemsA) do
		offeredA[item.index] = true
	end
	local offeredB: { [number]: boolean } = {}
	for _, item in ipairs(itemsB) do
		offeredB[item.index] = true
	end
	local freeA, freeB = 0, 0
	for i = 1, ownedA do
		if type(a.profile.slots[i]) ~= "table" or offeredA[i] then
			freeA += 1
		end
	end
	for i = 1, ownedB do
		if type(b.profile.slots[i]) ~= "table" or offeredB[i] then
			freeB += 1
		end
	end
	if freeA < #itemsB or freeB < #itemsA then
		closeTrade(trade, "Trade cancelled - not enough free pedestals on one side.")
		return
	end
	-- Remove offered items (bank their tanks to their owners first)
	for _, item in ipairs(itemsA) do
		local ps = a.ped[item.index]
		local tank = math.floor((ps and ps.tank) or 0)
		if tank > 0 then
			a.profile.coins += tank
			a.profile.stats.coinsEarned = (a.profile.stats.coinsEarned or 0) + tank
		end
		if ps then
			ps.tank = 0
			ps.protectedUntil = 0
		end
		a.profile.slots[item.index] = nil
		WorldService.clearPedestalModel(a.plotIndex, item.index)
	end
	for _, item in ipairs(itemsB) do
		local ps = b.ped[item.index]
		local tank = math.floor((ps and ps.tank) or 0)
		if tank > 0 then
			b.profile.coins += tank
			b.profile.stats.coinsEarned = (b.profile.stats.coinsEarned or 0) + tank
		end
		if ps then
			ps.tank = 0
			ps.protectedUntil = 0
		end
		b.profile.slots[item.index] = nil
		WorldService.clearPedestalModel(b.plotIndex, item.index)
	end
	-- Give the incoming Zibbles to free pedestals
	for _, item in ipairs(itemsB) do
		local idx = LabService.findEmptyPedestal(a)
		if idx then
			a.profile.slots[idx] = item.zibble
			LabService.placeZibbleModel(a, idx, item.zibble, true)
		else
			a.profile.coins += Economy.sellValue(item.zibble)
		end
	end
	for _, item in ipairs(itemsA) do
		local idx = LabService.findEmptyPedestal(b)
		if idx then
			b.profile.slots[idx] = item.zibble
			LabService.placeZibbleModel(b, idx, item.zibble, true)
		else
			b.profile.coins += Economy.sellValue(item.zibble)
		end
	end
	a.profile.stats.trades = (a.profile.stats.trades or 0) + 1
	b.profile.stats.trades = (b.profile.stats.trades or 0) + 1
	trades[trade.id] = nil
	for _, side in ipairs({ "a", "b" }) do
		local session = trade[side]
		session.tradeId = nil
		Sync.send(session.player, "TradeClosed", { reason = "Trade complete!" })
		Sync.toast(session, "Trade complete!", "achievement")
		LabService.processAchievements(session)
		LabService.updateLabels(session)
		Sync.push(session, true)
	end
end

function TradeService.cancelMine(session: any)
	local trade = trades[session.tradeId or ""]
	if trade then
		closeTrade(trade, "Trade cancelled.")
	end
end

function TradeService.tick(now: number)
	for _, session in pairs(State.sessions) do
		local req = session.tradeRequest
		if req and req.expires < now then
			session.tradeRequest = nil
			Sync.push(session)
		end
	end
	for _, trade in pairs(trades) do
		if now >= trade.expiresAt then
			closeTrade(trade, "Trade timed out.")
		elseif not trade.a.active or not trade.b.active then
			closeTrade(trade, "Trade cancelled - a trader left.")
		end
	end
end

function TradeService.onLeave(session: any)
	session.tradeRequest = nil
	local trade = trades[session.tradeId or ""]
	if trade then
		closeTrade(trade, "Trade cancelled - a trader left.")
	end
end

return TradeService
