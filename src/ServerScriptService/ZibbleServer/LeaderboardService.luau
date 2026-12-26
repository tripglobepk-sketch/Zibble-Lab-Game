--!strict
-- Leaderboards: live in-world boards (top income / index / coins) plus a
-- global OrderedDataStore top-10 richest labs shown in the Ranks panel.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("ZibbleShared")
local Economy = require(Shared:WaitForChild("Economy"))
local Util = require(Shared:WaitForChild("Util"))

local State = require(script.Parent.State)
local WorldService = require(script.Parent.WorldService)
local DataService = require(script.Parent.DataService)
local LabService = require(script.Parent.LabService)

local LeaderboardService = {}
local lastBoard = 0
local lastGlobal = -1000

local function refreshGlobal()
	local ok, top = pcall(function()
		return DataService.getTopCoins(10)
	end)
	if not ok or type(top) ~= "table" then
		return
	end
	local out = {}
	for _, entry in ipairs(top) do
		local name = "Player " .. tostring(entry.userId)
		local okName, resolved = pcall(function()
			return Players:GetNameFromUserIdAsync(entry.userId)
		end)
		if okName and type(resolved) == "string" then
			name = resolved
		end
		table.insert(out, { name = name, coins = entry.coins })
	end
	State.globalTop = out
end

function LeaderboardService.init()
	task.spawn(function()
		refreshGlobal()
	end)
end

local function sortedLists(now: number): any
	local byIncome, byIndex, byCoins = {}, {}, {}
	for _, session in pairs(State.sessions) do
		if session.active then
			local ctx = LabService.getCtx(session, now)
			table.insert(byIncome, { name = session.name, value = math.floor(Economy.totalIncome(session.profile, ctx)) })
			table.insert(byIndex, { name = session.name, value = Economy.indexCount(session.profile) })
			table.insert(byCoins, { name = session.name, value = math.floor(session.profile.coins) })
		end
	end
	local function sortDesc(list: { any })
		table.sort(list, function(x, y)
			return x.value > y.value
		end)
		return list
	end
	return { income = sortDesc(byIncome), index = sortDesc(byIndex), coins = sortDesc(byCoins) }
end

local function boardText(list: { any }, suffix: string, limit: number): string
	local lines = {}
	for i = 1, math.min(limit, #list) do
		table.insert(lines, string.format("%d. %s - %s%s", i, list[i].name, Util.formatNumber(list[i].value), suffix))
	end
	if #lines == 0 then
		return "No labs yet"
	end
	return table.concat(lines, "\n")
end

function LeaderboardService.tick(now: number)
	if now - lastGlobal > 600 then
		lastGlobal = now
		task.spawn(function()
			refreshGlobal()
		end)
	end
	if now - lastBoard < 5 then
		return
	end
	lastBoard = now
	local lists = sortedLists(now)
	if WorldService.boards.income then
		WorldService.boards.income.Text = boardText(lists.income, "/s", 8)
	end
	if WorldService.boards.index then
		WorldService.boards.index.Text = boardText(lists.index, "", 8)
	end
	if WorldService.boards.coins then
		WorldService.boards.coins.Text = boardText(lists.coins, "", 8)
	end
end

function LeaderboardService.buildRanks(now: number): any
	local lists = sortedLists(now)
	local function top10(list: { any }): { any }
		local out = {}
		for i = 1, math.min(10, #list) do
			table.insert(out, { name = list[i].name, value = list[i].value })
		end
		return out
	end
	return {
		income = top10(lists.income),
		index = top10(lists.index),
		coins = top10(lists.coins),
		global = State.globalTop,
		now = now,
	}
end

return LeaderboardService
