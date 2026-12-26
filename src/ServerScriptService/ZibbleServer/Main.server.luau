--!strict
-- Zibble Lab - server entry point. Wires services, persistence, marketplace
-- receipts, player lifecycle, the remote action dispatcher and the main loop.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MarketplaceService = game:GetService("MarketplaceService")

local Shared = ReplicatedStorage:WaitForChild("ZibbleShared")
local Config = require(Shared:WaitForChild("Config"))
local Economy = require(Shared:WaitForChild("Economy"))
local Util = require(Shared:WaitForChild("Util"))
local Net = require(Shared:WaitForChild("Net"))

local State = require(script.Parent.State)
local Sync = require(script.Parent.Sync)
local DataService = require(script.Parent.DataService)
local WorldService = require(script.Parent.WorldService)
local LabService = require(script.Parent.LabService)
local SnatchService = require(script.Parent.SnatchService)
local EventService = require(script.Parent.EventService)
local TradeService = require(script.Parent.TradeService)
local LeaderboardService = require(script.Parent.LeaderboardService)

local actionRemote, signalRemote = Net.serverInit()
State.signal = signalRemote

WorldService.build()
EventService.init(State.now())
LeaderboardService.init()

-- Collect pads: walking over your own pad collects all tanks.
for plotIndex, plot in pairs(WorldService.plots) do
	plot.collectPad.Touched:Connect(function(hit: BasePart)
		local character = hit:FindFirstAncestorOfClass("Model")
		local player = character and Players:GetPlayerFromCharacter(character)
		local session = player and State.sessions[player]
		if session and session.active and session.plotIndex == plotIndex then
			local clock = os.clock()
			if clock - (session.lastPadCollect or 0) >= 1 then
				session.lastPadCollect = clock
				LabService.collect(session)
			end
		end
	end)
end

-- Game passes ----------------------------------------------------------------

local function refreshPasses(session: any)
	local pass = { vip = false, autocollect = false, snackclub = false, steadyhands = false, labguard = false }
	for key, _ in pairs(pass) do
		local id = Config.PassIds[key]
		if type(id) == "number" and id > 0 then
			local ok, owns = pcall(function()
				return MarketplaceService:UserOwnsGamePassAsync(session.userId, id)
			end)
			if ok and owns == true then
				pass[key] = true
			end
		end
	end
	session.pass = pass
end

-- Developer products -----------------------------------------------------------

local function applyGrant(profile: any, grant: any)
	if grant.coins then
		profile.coins += grant.coins
		profile.stats.coinsEarned = (profile.stats.coinsEarned or 0) + grant.coins
	end
	if grant.snacks then
		for snackId, count in pairs(grant.snacks) do
			profile.snacks[snackId] = (profile.snacks[snackId] or 0) + count
		end
	end
	if grant.boostSeconds then
		profile.buffs.boostUntil = math.max(profile.buffs.boostUntil or 0, os.time()) + grant.boostSeconds
	end
end

local function productByRobloxId(id: number): any?
	for _, product in ipairs(Config.Products) do
		if id > 0 and Config.ProductIds[product.key] == id then
			return product
		end
	end
	return nil
end

MarketplaceService.ProcessReceipt = function(receipt: any)
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	local session = player and State.sessions[player]
	if not session or not session.active then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local profile = session.profile
	local purchaseId = tostring(receipt.PurchaseId)
	for _, id in ipairs(profile.purchases) do
		if id == purchaseId then
			return Enum.ProductPurchaseDecision.PurchaseGranted
		end
	end
	local product = productByRobloxId(receipt.ProductId)
	if not product then
		warn("[ZibbleLab] Unknown product id in receipt: " .. tostring(receipt.ProductId))
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	table.insert(profile.purchases, purchaseId)
	if #profile.purchases > 30 then
		table.remove(profile.purchases, 1)
	end
	applyGrant(profile, product.grant)
	if not session.ephemeral then
		local saved = DataService.saveProfile(player.UserId, profile, false)
		if not saved then
			-- roll back so the receipt can be retried safely
			for i, id in ipairs(profile.purchases) do
				if id == purchaseId then
					table.remove(profile.purchases, i)
					break
				end
			end
			if product.grant.coins then
				profile.coins -= product.grant.coins
				profile.stats.coinsEarned = math.max(0, (profile.stats.coinsEarned or 0) - product.grant.coins)
			end
			if product.grant.snacks then
				for snackId, count in pairs(product.grant.snacks) do
					profile.snacks[snackId] = math.max(0, (profile.snacks[snackId] or 0) - count)
				end
			end
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
	end
	Sync.toast(session, "Purchase received: " .. product.name .. "!", "achievement")
	LabService.processAchievements(session)
	Sync.push(session, true)
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player: Player, _passId: number, wasPurchased: boolean)
	if not wasPurchased then
		return
	end
	local session = State.sessions[player]
	if not session then
		return
	end
	refreshPasses(session)
	LabService.activateOwned(session)
	if session.plotIndex then
		WorldService.setSentryLevel(session.plotIndex, session.profile.upgrades.sentry or 0)
	end
	Sync.toast(session, "Thanks for supporting Zibble Lab! Your pass is active.", "achievement")
	Sync.push(session, true)
end)

-- Character setup -----------------------------------------------------------------

local function setupCharacter(session: any, char: Model)
	local hrp = char:WaitForChild("HumanoidRootPart", 10)
	local hum = char:WaitForChild("Humanoid", 10)
	if not session.active or not session.plotIndex then
		return
	end
	task.wait(0.15)
	if not char.Parent or not session.active or not session.plotIndex then
		return
	end
	char:PivotTo(WorldService.getPlotSpawn(session.plotIndex))
	if hum and hum:IsA("Humanoid") then
		hum.WalkSpeed = 16
	end
	local backpack = session.player:FindFirstChildOfClass("Backpack")
	if backpack and not backpack:FindFirstChild("Slime Swatter") then
		local tool = Instance.new("Tool")
		tool.Name = "Slime Swatter"
		tool.RequiresHandle = true
		tool.CanBeDropped = false
		tool.ToolTip = "Equip and tap to swat anyone carrying a Zibble"
		local handle = Instance.new("Part")
		handle.Name = "Handle"
		handle.Size = Vector3.new(0.6, 0.6, 3.6)
		handle.Color = Color3.fromRGB(0, 230, 180)
		handle.Material = Enum.Material.Neon
		handle.CanCollide = false
		handle.Parent = tool
		tool.Activated:Connect(function()
			SnatchService.swat(session)
		end)
		tool.Parent = backpack
	end
	if hrp then
		SnatchService.updateSpeed(session, State.now())
	end
end

-- Player lifecycle ----------------------------------------------------------------

local function onPlayerAdded(player: Player)
	local now = State.now()
	local profile, err = DataService.loadProfile(player.UserId)
	local ephemeral = false
	if not profile then
		if DataService.isStudio then
			ephemeral = true
			profile = Economy.sanitizeProfile(nil, os.time())
		else
			player:Kick("Could not load your lab data. Please rejoin in a moment. (" .. tostring(err) .. ")")
			return
		end
	end
	local session = LabService.newSession(player, profile, ephemeral)
	State.sessions[player] = session
	State.byUserId[player.UserId] = session
	refreshPasses(session)
	LabService.onJoin(session, now)
	if ephemeral then
		Sync.toast(session, "Studio test mode: data is not being saved.", "info")
	end
	player.CharacterAdded:Connect(function(char: Model)
		setupCharacter(session, char)
	end)
	if player.Character then
		task.spawn(function()
			setupCharacter(session, player.Character)
		end)
	end
	Sync.push(session, true)
end

local function onPlayerRemoving(player: Player)
	local session = State.sessions[player]
	if not session then
		return
	end
	session.active = false
	TradeService.onLeave(session)
	SnatchService.onLeave(session)
	-- let in-flight pod hatches finish before saving
	local waited = 0
	while session.pending > 0 and waited < 6 do
		task.wait(0.25)
		waited += 0.25
	end
	if session.plotIndex then
		LabService.releasePlot(session)
	end
	if not session.ephemeral then
		session.profile.lastSeen = os.time()
		DataService.saveProfile(player.UserId, session.profile, true)
		DataService.updateTopCoins(player.UserId, session.profile.coins)
	end
	State.sessions[player] = nil
	State.byUserId[player.UserId] = nil
end

Players.PlayerAdded:Connect(onPlayerAdded)
Players.PlayerRemoving:Connect(onPlayerRemoving)
for _, player in ipairs(Players:GetPlayers()) do
	task.spawn(onPlayerAdded, player)
end

game:BindToClose(function()
	local pending = 0
	for player, session in pairs(State.sessions) do
		if not session.ephemeral then
			pending += 1
			task.spawn(function()
				session.profile.lastSeen = os.time()
				DataService.saveProfile(player.UserId, session.profile, true)
				DataService.updateTopCoins(player.UserId, session.profile.coins)
				pending -= 1
			end)
		end
	end
	local waited = 0
	while pending > 0 and waited < 20 do
		task.wait(0.25)
		waited += 0.25
	end
end)

-- Remote actions --------------------------------------------------------------------

local handlers: { [string]: (any, number, any, any, any) -> () } = {}
handlers.Collect = function(session)
	LabService.collect(session)
end
handlers.BuyPod = function(session, _now, podId)
	if type(podId) == "string" and #podId <= 24 then
		LabService.buyPod(session, podId)
	end
end
handlers.BuySnack = function(session, _now, snackId, amount)
	if type(snackId) == "string" and #snackId <= 24 then
		LabService.buySnack(session, snackId, amount)
	end
end
handlers.Feed = function(session, _now, pedIndex)
	if type(pedIndex) == "number" then
		LabService.feed(session, pedIndex)
	end
end
handlers.Sell = function(session, _now, pedIndex)
	if type(pedIndex) == "number" then
		LabService.sell(session, pedIndex)
	end
end
handlers.BuyUpgrade = function(session, _now, upgradeId)
	if type(upgradeId) == "string" and #upgradeId <= 24 then
		LabService.buyUpgrade(session, upgradeId)
	end
end
handlers.TierUp = function(session)
	LabService.tierUp(session)
end
handlers.ClaimDaily = function(session)
	LabService.claimDaily(session)
end
handlers.Lock = function(session)
	LabService.lock(session)
end
handlers.Snatch = function(session, _now, ownerUserId, pedIndex)
	if type(ownerUserId) == "number" and type(pedIndex) == "number" then
		SnatchService.snatch(session, ownerUserId, pedIndex)
	end
end
handlers.Place = function(session)
	SnatchService.place(session, false)
end
handlers.Swat = function(session)
	SnatchService.swat(session)
end
handlers.SkipTutorial = function(session)
	local profile = session.profile
	if (profile.tutorialStep or 0) < Config.TutorialMax then
		profile.tutorialStep = Config.TutorialMax
		Sync.push(session)
	end
end
handlers.RequestTrade = function(session, _now, targetUserId)
	if type(targetUserId) == "number" then
		TradeService.request(session, targetUserId)
	end
end
handlers.TradeRespond = function(session, _now, accept)
	TradeService.respond(session, accept == true)
end
handlers.TradeOffer = function(session, _now, indices)
	if type(indices) == "table" then
		TradeService.offer(session, indices)
	end
end
handlers.TradeConfirm = function(session)
	TradeService.confirm(session)
end
handlers.TradeCancel = function(session)
	TradeService.cancelMine(session)
end
handlers.GetRanks = function(session, now)
	Sync.send(session.player, "Ranks", LeaderboardService.buildRanks(now))
end

actionRemote.OnServerEvent:Connect(function(player: Player, action: any, a: any, b: any, c: any)
	local session = State.sessions[player]
	if not session or not session.active then
		return
	end
	if type(action) ~= "string" then
		return
	end
	if not Util.takeToken(session.bucket) then
		return
	end
	local handler = handlers[action]
	if handler then
		local ok, err = pcall(handler, session, State.now(), a, b, c)
		if not ok then
			warn("[ZibbleLab] action failed: " .. action .. " - " .. tostring(err))
		end
	end
end)

-- Main loop -------------------------------------------------------------------------

task.spawn(function()
	local lastIncome = os.clock()
	local lastSnapshot = 0
	local lastAutosave = os.clock()
	local fullFlip = false
	while true do
		task.wait(0.25)
		local now = State.now()
		local clock = os.clock()
		local dt = math.min(clock - lastIncome, 3)
		local ok, err = pcall(function()
			LabService.tickWaiting(now)
			SnatchService.updateCarriers(now)
			SnatchService.sentryTick(now)
			EventService.tick(now, 0.25)
			TradeService.tick(now)
			if clock - lastIncome >= 1 then
				lastIncome = clock
				LabService.tick(now, dt)
			end
			LeaderboardService.tick(now)
			if clock - lastSnapshot >= 0.5 then
				lastSnapshot = clock
				fullFlip = not fullFlip
				Sync.pushAll(fullFlip)
			end
			if clock - lastAutosave >= 60 then
				lastAutosave = clock
				for player, session in pairs(State.sessions) do
					if session.active and not session.ephemeral then
						task.spawn(function()
							session.profile.lastSeen = os.time()
							DataService.saveProfile(player.UserId, session.profile, false)
						end)
					end
				end
			end
		end)
		if not ok then
			warn("[ZibbleLab] main loop error: " .. tostring(err))
		end
	end
end)
