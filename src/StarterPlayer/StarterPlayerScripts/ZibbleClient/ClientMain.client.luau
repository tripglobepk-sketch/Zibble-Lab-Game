--!strict
-- Client entry point: connects remotes, wires the UI, creates local
-- interaction prompts on tagged world objects and handles local effects.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local StarterGui = game:GetService("StarterGui")

local Shared = ReplicatedStorage:WaitForChild("ZibbleShared")
local Config = require(Shared:WaitForChild("Config"))
local Economy = require(Shared:WaitForChild("Economy"))
local Util = require(Shared:WaitForChild("Util"))
local Net = require(Shared:WaitForChild("Net"))

local UI = require(script.Parent:WaitForChild("UIController"))

local player = Players.LocalPlayer
local actionRemote, signalRemote = Net.clientInit()

UI.init(player, function(action: string, a: any?, b: any?)
	actionRemote:FireServer(action, a, b)
end)

-- Server -> client signals ----------------------------------------------------

signalRemote.OnClientEvent:Connect(function(kind: string, payload: any)
	if kind == "State" then
		UI.applyState(payload)
	elseif kind == "Toast" then
		UI.toast(payload.text, payload.kind)
	elseif kind == "Announce" then
		UI.banner(payload.text, payload.kind)
	elseif kind == "Alert" then
		UI.alert(payload.text)
	elseif kind == "Trade" then
		UI.showTrade(payload)
	elseif kind == "TradeRequest" then
		UI.showTradeRequest(payload.fromName)
	elseif kind == "TradeClosed" then
		UI.closeTrade(payload.reason)
	elseif kind == "Ranks" then
		UI.showRanks(payload)
	end
end)

-- Local interaction prompts ------------------------------------------------------

local interactLabels: { [string]: { action: string, object: string } } = {
	shop = { action = "Shop", object = "Shop" },
	tier = { action = "Open", object = "Promotion Chamber" },
	trade = { action = "Open", object = "Trade Hub" },
	help = { action = "Read", object = "How To Play" },
	ranks = { action = "View", object = "Ranks & Awards" },
	lock = { action = "Lock Lab", object = "Lock Console" },
	collect = { action = "Collect Coins", object = "Collect Pad" },
}

local function attachInteract(part: Instance)
	if not part:IsA("BasePart") then
		return
	end
	if part:FindFirstChild("ZibblePrompt") then
		return
	end
	local kind = part:GetAttribute("Kind")
	if type(kind) ~= "string" then
		return
	end
	local info = interactLabels[kind]
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "ZibblePrompt"
	prompt.ObjectText = info and info.object or "Interact"
	prompt.ActionText = info and info.action or "Use"
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonX
	prompt.HoldDuration = 0.1
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.Parent = part
	prompt.Triggered:Connect(function()
		local st = UI.state
		if kind == "shop" then
			UI.openPanel("shop", part:GetAttribute("Tab") or "pods")
		elseif kind == "tier" then
			UI.openPanel("tier")
		elseif kind == "trade" then
			UI.openPanel("trade")
		elseif kind == "help" then
			UI.openPanel("help")
		elseif kind == "ranks" then
			UI.openPanel("ranks")
		elseif kind == "lock" then
			if st and st.plotIndex == part:GetAttribute("PlotIndex") then
				actionRemote:FireServer("Lock")
			else
				UI.toast("That is another scientist's lock console.", "info")
			end
		elseif kind == "collect" then
			if st and st.plotIndex == part:GetAttribute("PlotIndex") then
				actionRemote:FireServer("Collect")
			else
				UI.toast("That is another scientist's Collect Pad.", "info")
			end
		end
	end)
end

local function attachPedestal(part: Instance)
	if not part:IsA("BasePart") then
		return
	end
	if part:FindFirstChild("ZibblePrompt") then
		return
	end
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "ZibblePrompt"
	prompt.ObjectText = "Zibble Pedestal"
	prompt.ActionText = "Inspect"
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonX
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 9
	prompt.RequiresLineOfSight = false
	prompt.Parent = part
	prompt.Triggered:Connect(function()
		local st = UI.state
		if not st then
			return
		end
		local plotIndex = part:GetAttribute("PlotIndex")
		local pedIndex = part:GetAttribute("PedIndex")
		if type(plotIndex) == "number" and type(pedIndex) == "number" then
			UI.openPedestal(plotIndex, pedIndex)
		end
	end)
end

CollectionService:GetInstanceAddedSignal("ZibbleInteract"):Connect(attachInteract)
for _, part in ipairs(CollectionService:GetTagged("ZibbleInteract")) do
	attachInteract(part)
end
CollectionService:GetInstanceAddedSignal("ZibblePedestal"):Connect(attachPedestal)
for _, part in ipairs(CollectionService:GetTagged("ZibblePedestal")) do
	attachPedestal(part)
end

-- Local sounds for alerts ------------------------------------------------------------

local function playLocal(soundId: string, volume: number)
	local s = Instance.new("Sound")
	s.SoundId = soundId
	s.Volume = volume
	s.Parent = SoundService
	s:Play()
	task.delay(2, function()
		if s then
			s:Destroy()
		end
	end)
end

signalRemote.OnClientEvent:Connect(function(kind: string, _payload: any)
	if kind == "Alert" then
		playLocal("rbxasset://sounds/electronicpingshort.wav", 0.6)
	elseif kind == "TradeRequest" then
		playLocal("rbxasset://sounds/electronicpingshort.wav", 0.4)
	end
end)

-- Ask the server for the current state once in case the first push was missed.
task.delay(2, function()
	actionRemote:FireServer("GetRanks")
end)
