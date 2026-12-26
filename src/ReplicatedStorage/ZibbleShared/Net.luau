--!strict
-- Remote plumbing shared by server and client.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = {}

Net.ACTION_NAME = "ZibbleAction"
Net.SIGNAL_NAME = "ZibbleSignal"

local function ensureRemote(name: string): RemoteEvent
	local existing = ReplicatedStorage:FindFirstChild(name)
	if existing and existing:IsA("RemoteEvent") then
		return existing
	end
	local remote = Instance.new("RemoteEvent")
	remote.Name = name
	remote.Parent = ReplicatedStorage
	return remote
end

-- Server: create the remotes (called once at startup) and return them.
function Net.serverInit(): (RemoteEvent, RemoteEvent)
	local action = ensureRemote(Net.ACTION_NAME)
	local signal = ensureRemote(Net.SIGNAL_NAME)
	return action, signal
end

-- Client: wait for the remotes created by the server.
function Net.clientInit(): (RemoteEvent, RemoteEvent)
	local action = ReplicatedStorage:WaitForChild(Net.ACTION_NAME, 60) :: RemoteEvent
	local signal = ReplicatedStorage:WaitForChild(Net.SIGNAL_NAME, 60) :: RemoteEvent
	return action, signal
end

return Net
