--!strict
-- Server runtime state shared by all ZibbleServer modules.
-- Session shape:
--   player, userId, name, profile, active, ephemeral,
--   plotIndex, plot, pass = {vip, autocollect, snackclub, steadyhands, labguard},
--   ped = {[pedIndex] = {tank, protectedUntil, model, height}},
--   reserved = {[pedIndex] = true},
--   lockUntil, lockCooldownUntil, shieldUntil, lastZap,
--   carried = {zibble, fromUserId, fromIndex, fromName, model, height},
--   stunUntil, snatchCdUntil, swatCdUntil,
--   tradeRequest, tradeId, pending, lastSnackClub, bucket

local Workspace = workspace

local State = {}

State.sessions = {} :: { [Player]: any }
State.byUserId = {} :: { [number]: any }
State.plotOwners = {} :: { [number]: Player }
State.signal = nil :: RemoteEvent?
State.rushUntil = 0
State.activeEvent = nil :: any
State.eventPickups = {} :: { Part }
State.globalTop = {} :: { { name: string, coins: number } }
State.ranks = {} :: { [Player]: any }
State.tradeSeq = 0

function State.now(): number
	return Workspace:GetServerTimeNow()
end

function State.getSession(player: Player): any?
	if not player then
		return nil
	end
	return State.sessions[player]
end

function State.getSessionByUserId(userId: number): any?
	return State.byUserId[userId]
end

return State
