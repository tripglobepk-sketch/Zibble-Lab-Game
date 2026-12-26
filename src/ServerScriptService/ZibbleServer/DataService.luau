--!strict
-- Persistence: DataStore profiles with session locks, retries and a global
-- OrderedDataStore leaderboard. No client input ever reaches this module.

local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("ZibbleShared")
local Economy = require(Shared:WaitForChild("Economy"))

local DataService = {}

local profileStore = DataStoreService:GetDataStore("ZibbleLab_Profiles_v1")
local coinsStore = DataStoreService:GetOrderedDataStore("ZibbleLab_TopCoins_v1")

DataService.jobId = (game.JobId ~= "" and game.JobId) or ("studio-" .. tostring(math.random(100000, 999999)))
DataService.isStudio = RunService:IsStudio()
local LOCK_STALE = 120

local function profileKey(userId: number): string
	return "u_" .. tostring(userId)
end

-- Loads (or creates) a profile. Returns profile (with __lock set) or nil + error.
function DataService.loadProfile(userId: number): (any?, string?)
	local lastErr = "unknown error"
	for attempt = 1, 6 do
		local captured = nil
		local locked = false
		local ok, err = pcall(function()
			profileStore:UpdateAsync(profileKey(userId), function(old: any)
				local now = os.time()
				if type(old) ~= "table" then
					old = nil
				end
				if old and type(old.__lock) == "table" and old.__lock.job ~= DataService.jobId and (now - (tonumber(old.__lock.ts) or 0)) < LOCK_STALE then
					locked = true
					return nil
				end
				local profile = Economy.sanitizeProfile(old, now)
				profile.__lock = { job = DataService.jobId, ts = now }
				captured = profile
				return profile
			end)
		end)
		if captured then
			return captured, nil
		end
		if not ok then
			lastErr = tostring(err)
		elseif locked then
			lastErr = "profile is locked by another server"
		end
		task.wait(locked and 2 or math.min(attempt, 4))
	end
	return nil, lastErr
end

-- Saves the profile. Pass releaseLock=true for the final save on leave.
function DataService.saveProfile(userId: number, profile: any, releaseLock: boolean?): boolean
	local lastErr = "unknown"
	for attempt = 1, 4 do
		local now = os.time()
		if releaseLock then
			profile.__lock = nil
		else
			profile.__lock = { job = DataService.jobId, ts = now }
		end
		local wrote = false
		local ok, err = pcall(function()
			profileStore:UpdateAsync(profileKey(userId), function(old: any)
				if type(old) == "table" and type(old.__lock) == "table" and old.__lock.job ~= DataService.jobId and (now - (tonumber(old.__lock.ts) or 0)) < LOCK_STALE then
					return nil -- another server owns the profile right now
				end
				wrote = true
				return profile
			end)
		end)
		if ok and wrote then
			return true
		end
		if not ok then
			lastErr = tostring(err)
		elseif not wrote then
			lastErr = "profile locked by another server"
		end
		task.wait(attempt)
	end
	warn(string.format("[ZibbleLab] saveProfile failed for %d: %s", userId, lastErr))
	return false
end

function DataService.updateTopCoins(userId: number, coins: number)
	pcall(function()
		coinsStore:SetAsync(tostring(userId), math.floor(math.max(0, math.min(coins, 9000000000000))))
	end)
end

function DataService.getTopCoins(limit: number): { { userId: number, coins: number } }
	local out: { { userId: number, coins: number } } = {}
	local ok, pages = pcall(function()
		return coinsStore:GetSortedAsync(false, limit)
	end)
	if not ok or not pages then
		return out
	end
	local ok2, page = pcall(function()
		return pages:GetCurrentPage()
	end)
	if not ok2 or type(page) ~= "table" then
		return out
	end
	for _, entry in ipairs(page) do
		local uid = tonumber(entry.key)
		if uid then
			table.insert(out, { userId = uid, coins = tonumber(entry.value) or 0 })
		end
	end
	return out
end

return DataService
