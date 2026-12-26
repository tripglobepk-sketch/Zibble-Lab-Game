--!strict
-- Small shared helpers (pure Lua, no Roblox APIs)

local Util = {}

function Util.clamp(v: number, lo: number, hi: number): number
	if v < lo then
		return lo
	elseif v > hi then
		return hi
	end
	return v
end

function Util.isFinite(v: any): boolean
	return type(v) == "number" and v == v and v ~= math.huge and v ~= -math.huge
end

function Util.safeNumber(v: any, default: number, lo: number?, hi: number?): number
	local n = default
	if Util.isFinite(v) then
		n = v
	end
	if lo and n < lo then
		n = lo end
	if hi and n > hi then
		n = hi end
	return n
end

function Util.safeInt(v: any, default: number, lo: number?, hi: number?): number
	return math.floor(Util.safeNumber(v, default, lo, hi))
end

local SUFFIXES = { "K", "M", "B", "T", "Qa", "Qi", "Sx" }

function Util.formatNumber(n: number): string
	if not Util.isFinite(n) then
		return "0"
	end
	local sign = ""
	if n < 0 then
		sign = "-"
		n = -n
	end
	n = math.floor(n + 0.5)
	if n < 1000 then
		return sign .. tostring(n)
	end
	local value = n
	local idx = 0
	while value >= 1000 and idx < #SUFFIXES do
		value /= 1000
		idx += 1
	end
	local text: string
	if value >= 100 then
		text = string.format("%.0f", value)
	elseif value >= 10 then
		text = string.format("%.1f", value)
	else
		text = string.format("%.2f", value)
	end
	return sign .. text .. SUFFIXES[idx]
end

function Util.formatTime(seconds: number): string
	local s = math.max(0, math.floor(seconds + 0.5))
	if s < 60 then
		return string.format("%ds", s)
	end
	local m = math.floor(s / 60)
	s = s % 60
	if m < 60 then
		return string.format("%dm %02ds", m, s)
	end
	local h = math.floor(m / 60)
	m = m % 60
	return string.format("%dh %02dm", h, m)
end

-- entries: array of { key, weight }. rand() returns [0, 1).
function Util.weightedPick(entries: { { any } }, rand: (() -> number)?): any
	local roll = (rand or math.random)()
	if roll >= 1 then
		roll = 0.999999
	end
	local total = 0
	for _, entry in ipairs(entries) do
		total += entry[2]
	end
	if total <= 0 then
		return entries[1][1]
	end
	local target = roll * total
	local acc = 0
	for _, entry in ipairs(entries) do
		acc += entry[2]
		if target < acc then
			return entry[1]
		end
	end
	return entries[#entries][1]
end

function Util.round(n: number): number
	return math.floor(n + 0.5)
end

-- Token bucket used by the server for per-player remote rate limiting.
function Util.newBucket(capacity: number, refillPerSecond: number)
	return { tokens = capacity, capacity = capacity, refill = refillPerSecond, last = os.clock() }
end

function Util.takeToken(bucket: { [string]: any }): boolean
	local now = os.clock()
	local elapsed = now - bucket.last
	bucket.tokens = math.min(bucket.capacity, bucket.tokens + elapsed * bucket.refill)
	bucket.last = now
	if bucket.tokens >= 1 then
		bucket.tokens -= 1
		return true
	end
	return false
end

return Util
