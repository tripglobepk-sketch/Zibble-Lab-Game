--!strict
-- UIController: builds the entire Zibble Lab interface in code (HUD, shop,
-- index, daily, ranks, awards, help, tier-up, pedestal and trade panels).
-- All economy rules live on the server; this file only displays snapshots.

local MarketplaceService = game:GetService("MarketplaceService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("ZibbleShared")
local Config = require(Shared:WaitForChild("Config"))
local Economy = require(Shared:WaitForChild("Economy"))
local Util = require(Shared:WaitForChild("Util"))

local C = Config.Colors
local UI = {}

UI.state = nil
UI.plots = nil
UI.stateClock = 0
UI.activePanel = nil
UI.activeTab = nil
UI.pedestalRef = nil
UI.tradeView = nil
UI.tradeSelection = {}
UI.ranks = nil
UI.player = nil
UI.action = nil
UI.lastRanksRequest = 0

local gui: ScreenGui
local modal: Frame
local modalTitle: TextLabel
local tabBar: Frame
local scroll: ScrollingFrame
local pedModal: Frame
local pedTitle: TextLabel
local pedBody: Frame
local toastHolder: Frame
local announceLabel: TextLabel
local announceToken = 0
local refreshPending = false
local lastRender = 0

local coinLabel: TextLabel
local incomeLabel: TextLabel
local tierLabel: TextLabel
local indexLabel: TextLabel
local buffsLabel: TextLabel
local eventBanner: Frame
local eventLabel: TextLabel
local tutorialCard: Frame
local tutorialLabel: TextLabel
local carriedBanner: Frame
local carriedLabel: TextLabel
local tradeReqCard: Frame
local tradeReqLabel: TextLabel
local bottomButtons: { [string]: { button: TextButton, main: TextLabel, sub: TextLabel } } = {}
local dailyButtonRef: TextButton? = nil

-- Basic helpers --------------------------------------------------------------

local function mk(class: string, props: any, parent: Instance?): any
	local inst = Instance.new(class)
	for k, v in pairs(props or {}) do
		inst[k] = v
	end
	if parent then
		inst.Parent = parent
	end
	return inst
end

local function corner(inst: Instance, radius: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = inst
	return c
end

local function stroke(inst: Instance, color: Color3, thickness: number?, transparency: number?)
	local s = Instance.new("UIStroke")
	s.Color = color
	s.Thickness = thickness or 2
	s.Transparency = transparency or 0
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = inst
	return s
end

local function pad(inst: Instance, all: number)
	local p = Instance.new("UIPadding")
	p.PaddingTop = UDim.new(0, all)
	p.PaddingBottom = UDim.new(0, all)
	p.PaddingLeft = UDim.new(0, all)
	p.PaddingRight = UDim.new(0, all)
	p.Parent = inst
	return p
end

local function makeLabel(parent: Instance, text: string, pos: UDim2, size: UDim2, color: Color3?, textSize: number?, xAlign: Enum.TextXAlignment?): TextLabel
	return mk("TextLabel", {
		BackgroundTransparency = 1,
		Text = text,
		Position = pos,
		Size = size,
		TextColor3 = color or C.Text,
		Font = Enum.Font.FredokaOne,
		TextSize = textSize or 14,
		TextXAlignment = xAlign or Enum.TextXAlignment.Left,
		TextWrapped = true,
		RichText = true,
	}, parent)
end

local function makeButton(parent: Instance, text: string, pos: UDim2, size: UDim2, bg: Color3?, cb: (() -> ())?, textSize: number?): TextButton
	local b = mk("TextButton", {
		Text = text,
		Position = pos,
		Size = size,
		BackgroundColor3 = bg or C.PanelLight,
		TextColor3 = C.Text,
		Font = Enum.Font.FredokaOne,
		TextSize = textSize or 13,
		TextWrapped = true,
		AutoButtonColor = true,
		BorderSizePixel = 0,
		RichText = true,
	}, parent)
	corner(b, 10)
	stroke(b, Color3.fromRGB(255, 255, 255), 1.5, 0.75)
	if cb then
		b.Activated:Connect(function()
			UI.playClick()
			cb()
		end)
	end
	return b
end

local function hex(c: Color3): string
	return string.format("#%02x%02x%02x", math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5))
end

function UI.playClick()
	local s = Instance.new("Sound")
	s.SoundId = "rbxasset://sounds/electronicpingshort.wav"
	s.Volume = 0.25
	s.Parent = SoundService
	s:Play()
	task.delay(1, function()
		if s then
			s:Destroy()
		end
	end)
end

function UI.fire(action: string, a: any?, b: any?)
	if UI.action then
		UI.action(action, a, b)
	end
end

local function rarityColor(species: string): Color3
	local sp = Config.Species[species]
	return (sp and Config.Rarities[sp.rarity]) or C.Text
end

local function nameOf(species: string, stage: number, gold: boolean?): string
	if species == "prime" then
		return "Zibble Prime"
	end
	local sp = Config.Species[species]
	local n = Economy.displayName(species, stage)
	if gold then
		n = "Gold " .. n
	end
	return n
end

-- Modal panels ----------------------------------------------------------------

local rowSeq = 0

local function clearChildren(inst: Instance)
	for _, child in ipairs(inst:GetChildren()) do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
end

local function clearAll(inst: Instance)
	for _, child in ipairs(inst:GetChildren()) do
		child:Destroy()
	end
end

local function openModal(titleText: string)
	modal.Visible = true
	modalTitle.Text = titleText
end

function UI.closePanel()
	UI.activePanel = nil
	UI.pedestalRef = nil
	modal.Visible = false
	pedModal.Visible = false
end

local function closeTradeUI()
	UI.tradeView = nil
	UI.tradeSelection = {}
	UI.scheduleRefresh()
end

local function addRow(height: number): Frame
	local row = mk("Frame", {
		Size = UDim2.new(1, -10, 0, height),
		BackgroundColor3 = C.PanelLight,
		BackgroundTransparency = 0.1,
		BorderSizePixel = 0,
	}, scroll)
	corner(row, 12)
	rowSeq += 1
	row.LayoutOrder = rowSeq
	return row
end

local function addTab(name: string, label: string, current: string, onPick: (string) -> (), widthScale: number?)
	local w = widthScale or 0.3
	if current == name then
		local b = makeButton(tabBar, label, UDim2.new(0, 0, 0, 0), UDim2.new(w, -4, 1, -4), C.Accent, function()
			onPick(name)
		end, 12)
		b.TextColor3 = Color3.fromRGB(10, 20, 30)
		b.LayoutOrder = #tabBar:GetChildren()
	else
		local b = makeButton(tabBar, label, UDim2.new(0, 0, 0, 0), UDim2.new(w, -4, 1, -4), C.PanelLight, function()
			onPick(name)
		end, 12)
		b.LayoutOrder = #tabBar:GetChildren()
	end
end

-- Shop --------------------------------------------------------------------------

local function buildShop()
	local tab = UI.activeTab or "pods"
	local defs = { { "pods", "Pods" }, { "snacks", "Snacks" }, { "upgrades", "Upgrades" }, { "passes", "Passes" }, { "coins", "Coins" } }
	local layout = mk("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 4), VerticalAlignment = Enum.VerticalAlignment.Center }, tabBar)
	layout.Name = "TabLayout"
	for _, def in ipairs(defs) do
		addTab(def[1], def[2], tab, function(picked)
			UI.activeTab = picked
			UI.renderPanel()
		end, 1 / #defs)
	end
	local st = UI.state
	if not st then
		return
	end
	if tab == "pods" then
		for _, podId in ipairs(Config.PodOrder) do
			local pod = Config.Pods[podId]
			local row = addRow(88)
			mk("Frame", { Position = UDim2.new(0, 10, 0, 14), Size = UDim2.new(0, 40, 0, 40), BackgroundColor3 = pod.color, BorderSizePixel = 0 }, row).Name = "Dot"
			corner(row:FindFirstChild("Dot"), 20)
			local unlocked = st.tier >= pod.tier
			local price = Economy.podPrice(podId, st.pass)
			makeLabel(row, string.format('<font color="%s">%s</font>', hex(pod.color), pod.name), UDim2.new(0, 58, 0, 6), UDim2.new(0.62, 0, 0, 22), C.Text, 16)
			makeLabel(row, unlocked and string.format('<font color="#a8b0d0">Lab Tier %d</font>', pod.tier) or string.format('<font color="#ff8a8a">Unlocks at Lab Tier %d</font>', pod.tier), UDim2.new(0, 58, 0, 28), UDim2.new(0.6, 0, 0, 16), C.TextDim, 11)
			local oddsText = {}
			for _, entry in ipairs(pod.odds) do
				table.insert(oddsText, string.format("%s %d%%", Economy.displayName(entry[1], 1), entry[2]))
			end
			makeLabel(row, table.concat(oddsText, "  -  "), UDim2.new(0, 58, 0, 50), UDim2.new(0.62, 0, 0, 30), C.TextDim, 11)
			makeLabel(row, Util.formatNumber(price), UDim2.new(1, -178, 0, 14), UDim2.new(0, 90, 0, 26), st.coins >= price and C.Gold or C.Bad, 16, Enum.TextXAlignment.Right)
			makeLabel(row, "coins", UDim2.new(1, -178, 0, 40), UDim2.new(0, 90, 0, 16), C.TextDim, 11, Enum.TextXAlignment.Right)
			local buy = makeButton(row, unlocked and "BUY" or "LOCKED", UDim2.new(1, -82, 0.5, -17), UDim2.new(0, 74, 0, 34), unlocked and Color3.fromRGB(40, 150, 110) or Color3.fromRGB(70, 74, 100), function()
				UI.fire("BuyPod", podId)
				UI.scheduleRefresh()
			end, 14)
			if not unlocked then
				buy.TextColor3 = C.Locked
			end
		end
		local info = addRow(64)
		makeLabel(info, "Pods hatch a Zibble on a free pedestal. Duplicates can be fed to mutate. Pods cost coins only - no Robux randomness.", UDim2.new(0, 10, 0, 8), UDim2.new(1, -20, 0, 48), C.TextDim, 12)
	elseif tab == "snacks" then
		for _, snackId in ipairs(Config.SnackOrder) do
			local snack = Config.Snacks[snackId]
			local row = addRow(80)
			local dot = mk("Frame", { Position = UDim2.new(0, 10, 0, 18), Size = UDim2.new(0, 36, 0, 36), BackgroundColor3 = snack.color, BorderSizePixel = 0 }, row)
			corner(dot, 18)
			local unlocked = st.tier >= (snack.unlockTier or 1)
			local price = Economy.snackPrice(snackId, st, st.pass)
			makeLabel(row, snack.name, UDim2.new(0, 54, 0, 6), UDim2.new(0.56, 0, 0, 20), C.Text, 15)
			makeLabel(row, string.format("%s  <font color=\"#ffd45e\">Owned: %d</font>", snack.desc, st.snacks[snackId] or 0), UDim2.new(0, 54, 0, 27), UDim2.new(0.58, 0, 0, 42), C.TextDim, 11)
			makeLabel(row, unlocked and Util.formatNumber(price) or ("Tier " .. tostring(snack.unlockTier)), UDim2.new(1, -182, 0, 12), UDim2.new(0, 86, 0, 24), (unlocked and st.coins >= price) and C.Gold or C.Bad, 15, Enum.TextXAlignment.Right)
			makeButton(row, "x10", UDim2.new(1, -184, 0.5, 4), UDim2.new(0, 46, 0, 28), C.Panel, function()
				UI.fire("BuySnack", snackId, 10)
				UI.scheduleRefresh()
			end, 12)
			makeButton(row, unlocked and "BUY" or "LOCK", UDim2.new(1, -84, 0.5, -17), UDim2.new(0, 76, 0, 34), unlocked and Color3.fromRGB(40, 150, 110) or Color3.fromRGB(70, 74, 100), function()
				UI.fire("BuySnack", snackId, 1)
				UI.scheduleRefresh()
			end, 14)
		end
	elseif tab == "upgrades" then
		for _, upgradeId in ipairs(Config.UpgradeOrder) do
			local up = Config.Upgrades[upgradeId]
			local level = (st.upgrades and st.upgrades[upgradeId]) or 0
			local maxLevel = up.max
			if upgradeId == "pedestal" then
				maxLevel = Config.Upgrades.pedestal.max + ((st.pass and st.pass.vip) and Config.VIPExtraPedestals or 0)
			end
			local maxed = level >= maxLevel
			local cost = Economy.upgradeCost(upgradeId, level, st.pass and st.pass.vip == true)
			local row = addRow(86)
			local dot = mk("Frame", { Position = UDim2.new(0, 10, 0, 18), Size = UDim2.new(0, 38, 0, 38), BackgroundColor3 = upgradeId == "pedestal" and st.layoutColor or C.Panel, BorderSizePixel = 0 }, row)
			dot.BackgroundColor3 = Color3.fromRGB(0, 180, 150)
			corner(dot, 12)
			makeLabel(dot, up.glyph or "U", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), C.Text, 18, Enum.TextXAlignment.Center)
			makeLabel(row, string.format('%s  <font color="#a8b0d0">Lv %d/%d</font>', up.name, level, maxLevel), UDim2.new(0, 58, 0, 8), UDim2.new(0.64, 0, 0, 22), C.Text, 15)
			makeLabel(row, up.desc, UDim2.new(0, 58, 0, 32), UDim2.new(0.64, 0, 0, 44), C.TextDim, 12)
			if maxed then
				makeLabel(row, "MAX", UDim2.new(1, -96, 0.5, -14), UDim2.new(0, 86, 0, 28), C.Accent, 16, Enum.TextXAlignment.Center)
			else
				makeLabel(row, Util.formatNumber(cost or 0), UDim2.new(1, -196, 0, 14), UDim2.new(0, 100, 0, 24), st.coins >= (cost or 0) and C.Gold or C.Bad, 15, Enum.TextXAlignment.Right)
				makeLabel(row, "coins", UDim2.new(1, -196, 0, 38), UDim2.new(0, 100, 0, 16), C.TextDim, 11, Enum.TextXAlignment.Right)
				makeButton(row, "BUY", UDim2.new(1, -86, 0.5, -17), UDim2.new(0, 78, 0, 34), Color3.fromRGB(40, 150, 110), function()
					UI.fire("BuyUpgrade", upgradeId)
					UI.scheduleRefresh()
				end, 14)
			end
		end
	elseif tab == "passes" then
		local head = addRow(54)
		makeLabel(head, "Passes are permanent, optional and never random. Everything in Zibble Lab can be earned free.", UDim2.new(0, 10, 0, 6), UDim2.new(1, -20, 0, 42), C.TextDim, 12)
		for _, passKey in ipairs(Config.PassOrder) do
			local def = Config.Passes[passKey]
			local owned = st.pass and st.pass[passKey] == true
			local id = Config.PassIds[passKey] or 0
			local row = addRow(94)
			local dot = mk("Frame", { Position = UDim2.new(0, 10, 0, 24), Size = UDim2.new(0, 42, 0, 42), BackgroundColor3 = owned and C.Good or C.Gold, BorderSizePixel = 0 }, row)
			corner(dot, 21)
			makeLabel(dot, def.glyph or "P", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), Color3.fromRGB(20, 20, 30), 20, Enum.TextXAlignment.Center)
			makeLabel(row, def.name, UDim2.new(0, 60, 0, 8), UDim2.new(0.6, 0, 0, 22), C.Text, 16)
			makeLabel(row, def.desc, UDim2.new(0, 60, 0, 32), UDim2.new(0.6, 0, 0, 54), C.TextDim, 12)
			if owned then
				makeLabel(row, "OWNED", UDim2.new(1, -100, 0.5, -12), UDim2.new(0, 90, 0, 24), C.Good, 15, Enum.TextXAlignment.Center)
			else
				makeLabel(row, "R$ " .. tostring(def.robux), UDim2.new(1, -200, 0, 22), UDim2.new(0, 104, 0, 24), C.Gold, 15, Enum.TextXAlignment.Right)
				local b = makeButton(row, id > 0 and "BUY" or "SOON", UDim2.new(1, -86, 0.5, -17), UDim2.new(0, 78, 0, 34), id > 0 and Color3.fromRGB(40, 150, 110) or Color3.fromRGB(70, 74, 100), function()
					if id > 0 then
						pcall(function()
							MarketplaceService:PromptGamePassPurchase(UI.player, id)
						end)
					else
						UI.toast("Pass IDs are configured by the publisher in Config.PassIds.", "info")
					end
				end, 13)
				if id == 0 then
					b.TextColor3 = C.Locked
				end
			end
		end
	elseif tab == "coins" then
		local head = addRow(50)
		makeLabel(head, "Fixed contents, no random items. Coins are also earned free by playing.", UDim2.new(0, 10, 0, 6), UDim2.new(1, -20, 0, 38), C.TextDim, 12)
		for _, product in ipairs(Config.Products) do
			local id = Config.ProductIds[product.key] or 0
			local row = addRow(76)
			local dot = mk("Frame", { Position = UDim2.new(0, 10, 0, 16), Size = UDim2.new(0, 42, 0, 42), BackgroundColor3 = C.Gold, BorderSizePixel = 0 }, row)
			corner(dot, 12)
			makeLabel(dot, product.glyph or "$", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), Color3.fromRGB(20, 20, 30), 18, Enum.TextXAlignment.Center)
			makeLabel(row, product.name, UDim2.new(0, 60, 0, 8), UDim2.new(0.58, 0, 0, 22), C.Text, 15)
			makeLabel(row, product.desc, UDim2.new(0, 60, 0, 32), UDim2.new(0.6, 0, 0, 36), C.TextDim, 12)
			makeLabel(row, "R$ " .. tostring(product.robux), UDim2.new(1, -178, 0, 22), UDim2.new(0, 92, 0, 24), C.Gold, 15, Enum.TextXAlignment.Right)
			local b = makeButton(row, id > 0 and "BUY" or "SOON", UDim2.new(1, -78, 0.5, -17), UDim2.new(0, 70, 0, 34), id > 0 and Color3.fromRGB(40, 150, 110) or Color3.fromRGB(70, 74, 100), function()
				if id > 0 then
					pcall(function()
						MarketplaceService:PromptProductPurchase(UI.player, id)
					end)
				else
					UI.toast("Product IDs are configured by the publisher in Config.ProductIds.", "info")
				end
			end, 13)
			if id == 0 then
				b.TextColor3 = C.Locked
			end
		end
		local serverRow = addRow(84)
		makeLabel(serverRow, "Private Server", UDim2.new(0, 12, 0, 8), UDim2.new(0.55, 0, 0, 22), C.Text, 15)
		makeLabel(serverRow, "Play with friends only in your own 8-lab server (enabled in Creator Dashboard).", UDim2.new(0, 12, 0, 30), UDim2.new(0.62, 0, 0, 48), C.TextDim, 12)
		makeButton(serverRow, "SET UP", UDim2.new(1, -94, 0.5, -17), UDim2.new(0, 84, 0, 34), C.Panel, function()
			local ok = pcall(function()
				MarketplaceService:PromptVIPServerPurchase(UI.player)
			end)
			if not ok then
				pcall(function()
					MarketplaceService:PromptVIPServerPurchase()
				end)
			end
		end, 13)
	end
end

-- Index ----------------------------------------------------------------------------

local function buildIndex()
	local st = UI.state
	if not st then
		return
	end
	local head = addRow(56)
	makeLabel(head, string.format("Discovered <font color=\"%s\">%d / 37</font> Zibble forms - Index bonus <font color=\"#7dffb0\">+%d%%</font> coins", hex(C.Accent2), st.indexCount, math.floor((st.indexBonus or 0) * 100 + 0.5)), UDim2.new(0, 10, 0, 6), UDim2.new(1, -20, 0, 44), C.Text, 13)
	for _, species in ipairs(Config.SpeciesOrder) do
		local sp = Config.Species[species]
		local row = addRow(84)
		local dot = mk("Frame", { Position = UDim2.new(0, 10, 0, 18), Size = UDim2.new(0, 46, 0, 46), BackgroundColor3 = sp.look.body, BorderSizePixel = 0 }, row)
		corner(dot, 23)
		local stages = {}
		local maxStage = species == "prime" and 4 or 3
		local anyFound = false
		for s = 1, maxStage do
			local key = Economy.indexKey(species, s)
			if st.index[key] then
				anyFound = true
				table.insert(stages, string.format('<font color="%s">%s</font>', hex(sp.look.accent), Economy.displayName(species, s)))
			else
				table.insert(stages, '<font color="#8a90b0">???</font>')
			end
		end
		local title = string.format('<font color="%s">%s</font>  <font color="#9aa2c4">%s</font>', hex(Config.Rarities[sp.rarity]), anyFound and Economy.displayName(species, 1) or "???", sp.rarity)
		makeLabel(row, title, UDim2.new(0, 64, 0, 6), UDim2.new(1, -74, 0, 22), C.Text, 15)
		makeLabel(row, table.concat(stages, '  <font color="#8a90b0">&gt;</font>  '), UDim2.new(0, 64, 0, 30), UDim2.new(1, -74, 0, 22), C.Text, 13)
		makeLabel(row, sp.hint, UDim2.new(0, 64, 0, 54), UDim2.new(1, -74, 0, 24), C.TextDim, 11)
	end
end

-- Daily ----------------------------------------------------------------------------

local function buildDaily()
	local st = UI.state
	if not st then
		return
	end
	local head = addRow(58)
	makeLabel(head, string.format("Login streak: <font color=\"%s\">%d day(s)</font>. Missing a day resets the streak. Rewards scale with your Lab Tier!", hex(C.Gold), st.daily.streak), UDim2.new(0, 10, 0, 6), UDim2.new(1, -20, 0, 46), C.Text, 13)
	for day = 1, 7 do
		local reward = Config.DailyRewards[day]
		local parts = { string.format("+%s coins", Util.formatNumber(reward.coins)) }
		for snackId, count in pairs(reward.snacks or {}) do
			table.insert(parts, string.format("%dx %s", count, Config.Snacks[snackId].name))
		end
		if reward.boostSeconds then
			table.insert(parts, "2x coins 10 min")
		end
		local isNext = day == st.daily.nextDay
		local claimed = (st.daily.claimedToday and day <= st.daily.nextDay) or (not st.daily.claimedToday and day < st.daily.nextDay)
		local row = addRow(38)
		if isNext and not st.daily.claimedToday then
			row.BackgroundColor3 = Color3.fromRGB(34, 110, 90)
		elseif claimed then
			row.BackgroundColor3 = Color3.fromRGB(30, 48, 60)
		end
		makeLabel(row, string.format('Day %d  %s', day, claimed and "<font color=\"#7dffb0\">[claimed]</font>" or (isNext and "<font color=\"#ffd45e\">[next]</font>" or "")), UDim2.new(0, 12, 0, 8), UDim2.new(0, 130, 0, 22), C.Text, 13)
		makeLabel(row, table.concat(parts, ", "), UDim2.new(0, 140, 0, 8), UDim2.new(1, -152, 0, 22), C.TextDim, 12)
	end
	local claimRow = addRow(64)
	if st.daily.canClaim then
		makeButton(claimRow, string.format("CLAIM DAY %d REWARD", st.daily.nextDay), UDim2.new(0.2, 0, 0.15, 0), UDim2.new(0.6, 0, 0.7, 0), Color3.fromRGB(40, 150, 110), function()
			UI.fire("ClaimDaily")
			UI.scheduleRefresh()
		end, 16)
	else
		makeLabel(claimRow, "Already claimed today - come back tomorrow!", UDim2.new(0, 0, 0, 16), UDim2.new(1, 0, 0, 30), C.TextDim, 14, Enum.TextXAlignment.Center)
	end
end

-- Ranks & awards ----------------------------------------------------------------------

local function buildRanks()
	local tab = UI.activeTab or "server"
	mk("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 4), VerticalAlignment = Enum.VerticalAlignment.Center }, tabBar)
	local defs = { { "server", "Server" }, { "global", "Global" }, { "awards", "Awards" } }
	for _, def in ipairs(defs) do
		addTab(def[1], def[2], tab, function(picked)
			UI.activeTab = picked
			if picked == "global" then
				UI.fire("GetRanks")
				UI.lastRanksRequest = os.clock()
			end
			UI.renderPanel()
		end, 1 / #defs)
	end
	local st = UI.state
	if not st then
		return
	end
	if tab == "awards" then
		for _, id in ipairs(Config.AchievementOrder) do
			local def = Config.Achievements[id]
			local done = st.achievements and st.achievements[id]
			local row = addRow(66)
			makeLabel(row, string.format('%s <font color="%s">%s</font>', done and "[DONE]" or "[...]", hex(done and C.Good or C.Locked), def.name), UDim2.new(0, 10, 0, 6), UDim2.new(1, -20, 0, 22), C.Text, 14)
			makeLabel(row, def.desc, UDim2.new(0, 10, 0, 28), UDim2.new(0.6, 0, 0, 30), C.TextDim, 11)
			makeLabel(row, string.format('+%s coins%s', Util.formatNumber(def.coins), def.income and string.format(", +%d%% income", math.floor(def.income * 100 + 0.5)) or ""), UDim2.new(0.62, 0, 0, 28), UDim2.new(0.36, -10, 0, 30), C.Gold, 12, Enum.TextXAlignment.Right)
		end
		return
	end
	local ranks = UI.ranks
	if not ranks then
		local loading = addRow(60)
		makeLabel(loading, "Loading rankings...", UDim2.new(0, 12, 0, 16), UDim2.new(1, -24, 0, 28), C.TextDim, 14)
		if os.clock() - UI.lastRanksRequest > 2 then
			UI.lastRanksRequest = os.clock()
			UI.fire("GetRanks")
		end
		return
	end
	local function listSection(title: string, list: { any }?, suffix: string)
		local head = addRow(34)
		makeLabel(head, title, UDim2.new(0, 12, 0, 6), UDim2.new(1, -24, 0, 22), C.Accent, 14)
		if not list or #list == 0 then
			local empty = addRow(38)
			makeLabel(empty, "No entries yet", UDim2.new(0, 12, 0, 8), UDim2.new(1, -24, 0, 22), C.TextDim, 12)
			return
		end
		for i, entry in ipairs(list) do
			local row = addRow(36)
			makeLabel(row, string.format("%d. %s", i, entry.name), UDim2.new(0, 12, 0, 7), UDim2.new(0.6, 0, 0, 22), C.Text, 13)
			makeLabel(row, Util.formatNumber(entry.value) .. suffix, UDim2.new(0.6, 0, 0, 7), UDim2.new(0.4, -12, 0, 22), C.Gold, 13, Enum.TextXAlignment.Right)
		end
	end
	if tab == "server" then
		listSection("TOP INCOME PER SECOND", ranks.income, "/s")
		listSection("TOP INDEX", ranks.index, "")
		listSection("TOP COINS", ranks.coins, "")
	else
		listSection("GLOBAL TOP 10 RICHEST LABS (all servers)", ranks.global, " coins")
	end
end

-- Help --------------------------------------------------------------------------------

local function buildHelp()
	local head = addRow(56)
	makeLabel(head, "HOW TO PLAY ZIBBLE LAB", UDim2.new(0, 10, 0, 8), UDim2.new(1, -20, 0, 36), C.Accent, 18, Enum.TextXAlignment.Center)
	for _, line in ipairs(Config.HelpSteps) do
		local row = addRow(52)
		makeLabel(row, line, UDim2.new(0, 12, 0, 7), UDim2.new(1, -24, 0, 38), C.Text, 13)
	end
	local tips = addRow(74)
	makeLabel(tips, "TIPS: Feeding is the fastest way to grow rich - a Stage III Zibble earns 9x its Stage I coins. Protect your best Zibbles with LOCK before you go snatching. Zibble Prime is the secret final evolution!", UDim2.new(0, 12, 0, 7), UDim2.new(1, -24, 0, 60), C.TextDim, 12)
end

-- Tier-Up -----------------------------------------------------------------------------

local function buildTier()
	local st = UI.state
	if not st then
		return
	end
	local nextTier = st.tier + 1
	local nextMult = Economy.tierMultiplier(nextTier)
	local cost = st.tierUpCost
	local unlockedPods = {}
	for _, podId in ipairs(Config.PodOrder) do
		local pod = Config.Pods[podId]
		if pod.tier == nextTier then
			table.insert(unlockedPods, pod.name)
		end
	end
	local head = addRow(122)
	makeLabel(head, string.format('CURRENT: LAB TIER %d  <font color="#7dffb0">x%.2f coins</font>', st.tier, st.tierMult), UDim2.new(0, 12, 0, 8), UDim2.new(1, -24, 0, 26), C.Text, 16)
	makeLabel(head, string.format('NEXT: LAB TIER %d  <font color="#7dffb0">x%.2f coins</font>', nextTier, nextMult), UDim2.new(0, 12, 0, 40), UDim2.new(1, -24, 0, 26), C.Text, 16)
	local unlocks = { "income multiplier", "+1 pedestal slot" }
	if #unlockedPods > 0 then
		table.insert(unlocks, "new Pod: " .. table.concat(unlockedPods, ", "))
	end
	table.insert(unlocks, "snack gift")
	makeLabel(head, "Unlocks: " .. table.concat(unlocks, ", "), UDim2.new(0, 12, 0, 74), UDim2.new(1, -24, 0, 40), C.TextDim, 12)
	local req = addRow(64)
	makeLabel(req, string.format("Requirement: %s / %s coins", Util.formatNumber(st.coins), Util.formatNumber(cost)), UDim2.new(0, 12, 0, 8), UDim2.new(1, -24, 0, 22), st.coins >= cost and C.Good or C.Gold, 14)
	makeLabel(req, "Tier Up sets coins to 0 and clears pedestal Zibbles. Index, upgrades, snacks, achievements and passes stay.", UDim2.new(0, 12, 0, 30), UDim2.new(1, -24, 0, 30), C.TextDim, 11)
	local btnRow = addRow(72)
	if st.coins >= cost then
		makeButton(btnRow, string.format("TIER UP TO TIER %d!", nextTier), UDim2.new(0.18, 0, 0.12, 0), UDim2.new(0.64, 0, 0.76, 0), Color3.fromRGB(150, 80, 220), function()
			UI.fire("TierUp")
			UI.scheduleRefresh()
		end, 18)
	else
		makeLabel(btnRow, string.format("Need %s more coins", Util.formatNumber(cost - st.coins)), UDim2.new(0, 0, 0, 20), UDim2.new(1, 0, 0, 30), C.TextDim, 15, Enum.TextXAlignment.Center)
	end
end

function UI.renderPanel()
	if not UI.activePanel then
		return
	end
	lastRender = os.clock()
	refreshPending = false
	clearAll(tabBar)
	rowSeq = 0
	clearChildren(scroll)
	if UI.activePanel == "shop" then
		openModal("SHOP")
		tabBar.Visible = true
		buildShop()
	elseif UI.activePanel == "index" then
		openModal("ZIBBLE INDEX")
		tabBar.Visible = false
		buildIndex()
	elseif UI.activePanel == "daily" then
		openModal("DAILY REWARDS")
		tabBar.Visible = false
		buildDaily()
	elseif UI.activePanel == "ranks" then
		openModal("RANKS & AWARDS")
		tabBar.Visible = true
		buildRanks()
	elseif UI.activePanel == "help" then
		openModal("HOW TO PLAY")
		tabBar.Visible = false
		buildHelp()
	elseif UI.activePanel == "tier" then
		openModal("PROMOTION CHAMBER")
		tabBar.Visible = false
		buildTier()
	elseif UI.activePanel == "trade" then
		openModal("TRADE HUB")
		tabBar.Visible = false
		UI.renderTrade()
	end
end

function UI.scheduleRefresh()
	refreshPending = true
end

function UI.openPanel(name: string, tab: string?)
	if UI.activePanel == name and (not tab or tab == UI.activeTab) then
		UI.closePanel()
		return
	end
	UI.pedestalRef = nil
	pedModal.Visible = false
	UI.activeTab = tab or UI.activeTab or "pods"
	if name == "ranks" then
		UI.activeTab = tab or "server"
		UI.fire("GetRanks")
		UI.lastRanksRequest = os.clock()
	elseif name == "trade" then
		UI.activeTab = "trade"
	elseif name == "shop" then
		UI.activeTab = tab or "pods"
	end
	UI.activePanel = name
	UI.renderPanel()
end

-- Pedestal panel -----------------------------------------------------------------------

function UI.openPedestal(plotIndex: number, pedIndex: number)
	UI.pedestalRef = { plotIndex = plotIndex, pedIndex = pedIndex }
	modal.Visible = false
	UI.activePanel = nil
	pedModal.Visible = true
	UI.renderPedestal()
end

local function hasFreePedestal(st: any): boolean
	if not st or not st.pedestals then
		return false
	end
	for i = 1, st.slots do
		if st.pedestals[i] == false then
			return true
		end
	end
	return false
end

function UI.renderPedestal()
	local ref = UI.pedestalRef
	local st = UI.state
	if not ref or not st then
		return
	end
	clearChildren(pedBody)
	local plotIndex = ref.plotIndex
	local pedIndex = ref.pedIndex
	if plotIndex == st.plotIndex then
		local z = st.pedestals and st.pedestals[pedIndex]
		if not z then
			pedTitle.Text = "PEDESTAL " .. tostring(pedIndex)
			makeLabel(pedBody, "Empty pedestal. Buy a Pod in the Shop to hatch a Zibble here!", UDim2.new(0, 14, 0, 10), UDim2.new(1, -28, 0, 44), C.TextDim, 13)
			makeButton(pedBody, "OPEN SHOP", UDim2.new(0.25, 0, 0, 62), UDim2.new(0.5, 0, 0, 40), Color3.fromRGB(40, 150, 110), function()
				pedModal.Visible = false
				UI.pedestalRef = nil
				UI.openPanel("shop", "pods")
			end, 14)
			return
		end
		local display = nameOf(z.s, z.st, z.gold)
		pedTitle.Text = string.upper(display)
		pedTitle.TextColor3 = z.gold and C.Gold or rarityColor(z.s)
		makeLabel(pedBody, string.format('Income <font color="#7dffb0">+%s/s</font>   Tank <font color="#ffd45e">%s / %s</font>', Util.formatNumber(z.income), Util.formatNumber(z.tank), Util.formatNumber(z.cap)), UDim2.new(0, 14, 0, 8), UDim2.new(1, -28, 0, 24), C.Text, 13)
		if (z.prot or 0) > 0 then
			makeLabel(pedBody, string.format("Snatch protected for %ds", math.ceil(z.prot)), UDim2.new(0, 14, 0, 34), UDim2.new(1, -28, 0, 20), C.Accent, 12)
		end
		local needs = z.needs
		if needs then
			local snack = Config.Snacks[needs]
			local have = (st.snacks and st.snacks[needs]) or 0
			makeLabel(pedBody, string.format('Next mutation: feed <font color="%s">%s</font> (you have %d)', hex(snack.color), snack.name, have), UDim2.new(0, 14, 0, 60), UDim2.new(1, -28, 0, 40), C.Text, 13)
			local feedBtn = makeButton(pedBody, have > 0 and ("FEED " .. snack.name) or ("NEED " .. snack.name), UDim2.new(0.04, 0, 0, 108), UDim2.new(0.56, 0, 0, 44), have > 0 and Color3.fromRGB(40, 150, 110) or Color3.fromRGB(70, 74, 100), function()
				UI.fire("Feed", pedIndex)
				UI.scheduleRefresh()
			end, 14)
			if have <= 0 then
				feedBtn.TextColor3 = C.Locked
			end
		else
			makeLabel(pedBody, "MAX EVOLUTION - this Zibble cannot be mutated further.", UDim2.new(0, 14, 0, 60), UDim2.new(1, -28, 0, 40), C.Accent2, 13)
		end
		makeButton(pedBody, "SELL", UDim2.new(0.66, 0, 0, 108), UDim2.new(0.3, 0, 0, 44), Color3.fromRGB(150, 70, 70), function()
			UI.fire("Sell", pedIndex)
			UI.scheduleRefresh()
		end, 14)
		makeLabel(pedBody, "Selling refunds 50% of the pod and 40% of the snacks you fed it.", UDim2.new(0, 14, 0, 160), UDim2.new(1, -28, 0, 34), C.TextDim, 11)
	else
		local plots = st.plots or UI.plots
		local plot = plots and plots[plotIndex]
		if not plot then
			pedTitle.Text = "PEDESTAL " .. tostring(pedIndex)
			makeLabel(pedBody, "That lab has no data yet.", UDim2.new(0, 14, 0, 10), UDim2.new(1, -28, 0, 30), C.TextDim, 13)
			return
		end
		pedTitle.Text = (plot.name or "LAB") .. "'S PEDESTAL " .. tostring(pedIndex)
		local item = plot.items and plot.items[pedIndex]
		if not item then
			makeLabel(pedBody, "Empty pedestal.", UDim2.new(0, 14, 0, 10), UDim2.new(1, -28, 0, 30), C.TextDim, 13)
			return
		end
		local display = nameOf(item.s, item.st, item.gold)
		makeLabel(pedBody, string.format('<font color="%s">%s</font>', hex(item.gold and C.Gold or rarityColor(item.s)), display), UDim2.new(0, 14, 0, 8), UDim2.new(1, -28, 0, 26), C.Text, 17)
		local reason = nil
		if plot.ownerId == 0 then
			reason = "This lab is free."
		elseif plot.locked then
			reason = string.format("Lab locked for %ds", math.ceil(plot.lockLeft or 0))
		elseif plot.shield then
			reason = string.format("Newbie shield %ds", math.ceil(plot.shieldLeft or 0))
		elseif (item.prot or 0) > 0 then
			reason = string.format("Protected for %ds", math.ceil(item.prot or 0))
		elseif st.carried then
			reason = "Your hands are full - place what you carry first."
		elseif not hasFreePedestal(st) then
			reason = "You need a free pedestal at home."
		end
		if reason then
			makeLabel(pedBody, reason, UDim2.new(0, 14, 0, 40), UDim2.new(1, -28, 0, 24), C.Gold, 13)
			makeButton(pedBody, "SNATCH (blocked)", UDim2.new(0.12, 0, 0, 92), UDim2.new(0.76, 0, 0, 46), Color3.fromRGB(70, 74, 100), function()
				UI.fire("Snatch", plot.ownerId, pedIndex)
				UI.scheduleRefresh()
			end, 15)
		else
			makeLabel(pedBody, "Unlocked! Grab it and run home. Carrying slows you and anyone can swat you!", UDim2.new(0, 14, 0, 40), UDim2.new(1, -28, 0, 40), C.TextDim, 12)
			makeButton(pedBody, "SNATCH!", UDim2.new(0.12, 0, 0, 92), UDim2.new(0.76, 0, 0, 46), Color3.fromRGB(200, 70, 110), function()
				UI.fire("Snatch", plot.ownerId, pedIndex)
				UI.scheduleRefresh()
			end, 17)
		end
		makeLabel(pedBody, "Tip: carry it into your own lab to place it automatically.", UDim2.new(0, 14, 0, 146), UDim2.new(1, -28, 0, 24), C.TextDim, 11)
	end
end

-- Trade panel ---------------------------------------------------------------------------

function UI.showTrade(view: any)
	UI.tradeView = view
	UI.tradeSelection = {}
	if UI.activePanel == "trade" then
		UI.renderPanel()
	end
end

function UI.closeTrade(reason: string?)
	UI.tradeView = nil
	UI.tradeSelection = {}
	if reason and #reason > 0 then
		UI.toast(reason, reason:find("complete") and "achievement" or "info")
	end
	if UI.activePanel == "trade" then
		UI.renderPanel()
	end
end

function UI.renderTrade()
	local st = UI.state
	if not st then
		return
	end
	local view = UI.tradeView
	if not view then
		local head = addRow(58)
		makeLabel(head, "Trade Zibbles safely with another scientist. Both sides offer, both sides confirm - the server moves the Zibbles atomically. Stand close to each other!", UDim2.new(0, 10, 0, 6), UDim2.new(1, -20, 0, 46), C.TextDim, 12)
		if st.tradeRequest then
			local reqRow = addRow(60)
			makeLabel(reqRow, string.format("<font color=\"%s\">%s</font> wants to trade!", hex(C.Gold), st.tradeRequest.from), UDim2.new(0, 10, 0, 8), UDim2.new(0.5, 0, 0, 40), C.Text, 13)
			makeButton(reqRow, "ACCEPT", UDim2.new(1, -180, 0.5, -16), UDim2.new(0, 82, 0, 32), Color3.fromRGB(40, 150, 110), function()
				UI.fire("TradeRespond", true)
			end, 13)
			makeButton(reqRow, "DECLINE", UDim2.new(1, -92, 0.5, -16), UDim2.new(0, 82, 0, 32), Color3.fromRGB(150, 70, 70), function()
				UI.fire("TradeRespond", false)
			end, 13)
		end
		local players = {}
		local seen = {}
		if st.plots then
			for _, plot in pairs(st.plots) do
				if plot.ownerId and plot.ownerId ~= UI.player.UserId and not seen[plot.ownerId] then
					seen[plot.ownerId] = true
					table.insert(players, plot)
				end
			end
		end
		if #players == 0 then
			local row = addRow(50)
			makeLabel(row, "No other scientists online right now.", UDim2.new(0, 10, 0, 12), UDim2.new(1, -20, 0, 26), C.TextDim, 13)
		end
		for _, plot in ipairs(players) do
			local row = addRow(54)
			makeLabel(row, plot.name or "Scientist", UDim2.new(0, 12, 0, 14), UDim2.new(0.55, 0, 0, 26), C.Text, 14)
			makeButton(row, "TRADE", UDim2.new(1, -104, 0.5, -16), UDim2.new(0, 92, 0, 32), Color3.fromRGB(40, 150, 110), function()
				UI.fire("RequestTrade", plot.ownerId)
				UI.toast("Trade request sent to " .. tostring(plot.name), "info")
			end, 13)
		end
		return
	end
	local head = addRow(40)
	makeLabel(head, string.format("Trading with <font color=\"%s\">%s</font> - select up to %d Zibbles, press OFFER, then both press CONFIRM.", hex(C.Gold), view.theirName, Config.TradeMaxItems), UDim2.new(0, 8, 0, 4), UDim2.new(1, -16, 0, 32), C.Text, 12)
	local head2 = addRow(30)
	makeLabel(head2, "YOUR LAB (tap to select)", UDim2.new(0, 8, 0, 4), UDim2.new(1, -16, 0, 22), C.Accent, 13)
	if #view.myItems == 0 then
		local row = addRow(40)
		makeLabel(row, "You have no Zibbles to offer.", UDim2.new(0, 8, 0, 8), UDim2.new(1, -16, 0, 24), C.TextDim, 12)
	end
	for _, item in ipairs(view.myItems) do
		local selected = UI.tradeSelection[item.index] == true
		local row = addRow(46)
		if selected then
			row.BackgroundColor3 = Color3.fromRGB(34, 110, 90)
		end
		makeLabel(row, string.format('<font color="%s">%s</font>  <font color="#9aa2c4">pedestal %d</font>', hex(item.gold and C.Gold or rarityColor(item.s)), nameOf(item.s, item.st, item.gold), item.index), UDim2.new(0, 10, 0, 11), UDim2.new(0.7, 0, 0, 24), C.Text, 13)
		makeButton(row, selected and "SELECTED" or "SELECT", UDim2.new(1, -110, 0.5, -15), UDim2.new(0, 98, 0, 30), selected and Color3.fromRGB(40, 150, 110) or C.Panel, function()
			if view.myConfirmed then
				UI.toast("You already confirmed.", "info")
				return
			end
			local count = 0
			for _, v in pairs(UI.tradeSelection) do
				if v then
					count += 1
				end
			end
			if UI.tradeSelection[item.index] then
				UI.tradeSelection[item.index] = nil
			elseif count < Config.TradeMaxItems then
				UI.tradeSelection[item.index] = true
			end
			UI.renderPanel()
		end, 12)
	end
	local offerRow = addRow(52)
	makeLabel(offerRow, "YOUR OFFER: " .. (#view.myOffer > 0 and "locked in" or "none yet"), UDim2.new(0, 8, 0, 14), UDim2.new(0.5, 0, 0, 24), C.TextDim, 12)
	makeButton(offerRow, view.myConfirmed and "OFFER LOCKED" or "OFFER SELECTED", UDim2.new(1, -164, 0.5, -17), UDim2.new(0, 150, 0, 34), view.myConfirmed and Color3.fromRGB(70, 74, 100) or Color3.fromRGB(40, 150, 110), function()
		local indices = {}
		for idx, v in pairs(UI.tradeSelection) do
			if v then
				table.insert(indices, idx)
			end
		end
		UI.fire("TradeOffer", indices)
	end, 13)
	local theirHead = addRow(30)
	makeLabel(theirHead, "THEIR OFFER", UDim2.new(0, 8, 0, 4), UDim2.new(1, -16, 0, 22), C.Accent2, 13)
	if #view.theirOffer == 0 then
		local row = addRow(38)
		makeLabel(row, "They have not offered yet.", UDim2.new(0, 8, 0, 8), UDim2.new(1, -16, 0, 22), C.TextDim, 12)
	end
	for _, item in ipairs(view.theirOffer) do
		local row = addRow(38)
		makeLabel(row, string.format('<font color="%s">%s</font>', hex(item.gold and C.Gold or rarityColor(item.s)), nameOf(item.s, item.st, item.gold)), UDim2.new(0, 10, 0, 8), UDim2.new(1, -20, 0, 22), C.Text, 13)
	end
	local statusRow = addRow(34)
	makeLabel(statusRow, string.format("You: %s   |   %s: %s", view.myConfirmed and "CONFIRMED" or "waiting", view.theirName, view.theirConfirmed and "CONFIRMED" or "waiting"), UDim2.new(0, 8, 0, 6), UDim2.new(1, -16, 0, 22), C.TextDim, 12)
	local btnRow = addRow(58)
	makeButton(btnRow, "CANCEL", UDim2.new(0.04, 0, 0.12, 0), UDim2.new(0.3, 0, 0.76, 0), Color3.fromRGB(150, 70, 70), function()
		UI.fire("TradeCancel")
	end, 14)
	makeButton(btnRow, view.myConfirmed and "WAITING..." or "CONFIRM TRADE", UDim2.new(0.38, 0, 0.12, 0), UDim2.new(0.58, 0, 0.76, 0), view.myConfirmed and Color3.fromRGB(70, 74, 100) or Color3.fromRGB(40, 150, 110), function()
		UI.fire("TradeConfirm")
	end, 15)
end

function UI.showTradeRequest(fromName: string)
	UI.toast(fromName .. " wants to trade! Open TRADE to respond.", "info")
	if UI.activePanel == "trade" then
		UI.renderPanel()
	end
end

-- Ranks data -----------------------------------------------------------------------------

function UI.showRanks(ranks: any)
	UI.ranks = ranks
	if UI.activePanel == "ranks" then
		UI.renderPanel()
	end
end

-- State / HUD ------------------------------------------------------------------------------

function UI.applyState(snap: any)
	if type(snap) ~= "table" then
		return
	end
	if snap.plots then
		UI.plots = snap.plots
	else
		snap.plots = UI.plots
	end
	UI.state = snap
	UI.stateClock = os.clock()
	-- HUD
	coinLabel.Text = Util.formatNumber(snap.coins)
	incomeLabel.Text = "+" .. Util.formatNumber(snap.income) .. "/s"
	tierLabel.Text = string.format("TIER %d  x%.2f", snap.tier, snap.tierMult)
	indexLabel.Text = string.format("INDEX %d/37", snap.indexCount)
	local buffParts = {}
	if (snap.buffs.rushLeft or 0) > 0 then
		table.insert(buffParts, string.format("RUSH 2x %s", Util.formatTime(snap.buffs.rushLeft)))
	end
	if (snap.buffs.boostLeft or 0) > 0 then
		table.insert(buffParts, string.format("BOOST 2x %s", Util.formatTime(snap.buffs.boostLeft)))
	end
	if (snap.buffs.shieldLeft or 0) > 0 then
		table.insert(buffParts, string.format("SHIELD %s", Util.formatTime(snap.buffs.shieldLeft)))
	end
	if (snap.buffs.lockLeft or 0) > 0 then
		table.insert(buffParts, string.format("LOCKED %s", Util.formatTime(snap.buffs.lockLeft)))
	end
	if snap.sentry then
		table.insert(buffParts, "SENTRY ON")
	end
	buffsLabel.Text = table.concat(buffParts, "  |  ")
	-- bottom buttons
	local lockBtn = bottomButtons.Lock
	if lockBtn then
		if (snap.buffs.lockLeft or 0) > 0 then
			lockBtn.sub.Text = Util.formatTime(snap.buffs.lockLeft)
			lockBtn.sub.TextColor3 = C.Good
		elseif (snap.buffs.lockCdLeft or 0) > 0 then
			lockBtn.sub.Text = "Recharge " .. Util.formatTime(snap.buffs.lockCdLeft)
			lockBtn.sub.TextColor3 = C.TextDim
		else
			lockBtn.sub.Text = "READY"
			lockBtn.sub.TextColor3 = C.Accent
		end
	end
	local tierBtn = bottomButtons.Tier
	if tierBtn then
		if snap.coins >= snap.tierUpCost then
			tierBtn.sub.Text = "READY!"
			tierBtn.sub.TextColor3 = C.Good
		else
			tierBtn.sub.Text = Util.formatNumber(snap.tierUpCost)
			tierBtn.sub.TextColor3 = C.Gold
		end
	end
	local collectBtn = bottomButtons.Collect
	if collectBtn then
		local total = 0
		for i = 1, snap.slots do
			local z = snap.pedestals[i]
			if z then
				total += z.tank
			end
		end
		collectBtn.sub.Text = total > 0 and ("+" .. Util.formatNumber(total)) or "Empty"
		collectBtn.sub.TextColor3 = total > 0 and C.Gold or C.TextDim
	end
	local swatBtn = bottomButtons.Swat
	if swatBtn then
		swatBtn.sub.Text = snap.carried and "Hands full" or "Swat thief"
	end
	if dailyButtonRef then
		dailyButtonRef.Text = snap.daily.canClaim and "Daily!" or "Daily"
		dailyButtonRef.TextColor3 = snap.daily.canClaim and C.Gold or C.Text
	end
	-- event banner
	if snap.event then
		local def = Config.Events[snap.event.id]
		if def then
			eventBanner.Visible = true
			local left = math.max(0, (snap.event.endsAt or 0) - (snap.now or 0))
			eventLabel.Text = string.format("%s  %s", def.name, Util.formatTime(left))
			eventLabel.TextColor3 = def.color
		end
	else
		eventBanner.Visible = false
	end
	-- tutorial
	if (snap.tutorialStep or 0) < (snap.tutorialMax or Config.TutorialMax) then
		tutorialCard.Visible = true
		tutorialLabel.Text = string.format("<font color=\"#7dffb0\">STEP %d/%d</font>  %s", snap.tutorialStep + 1, snap.tutorialMax, Config.Tutorial[snap.tutorialStep] or "")
	else
		tutorialCard.Visible = false
	end
	-- carried banner
	if snap.carried then
		carriedBanner.Visible = true
		carriedLabel.Text = string.format("CARRYING <font color=\"%s\">%s</font> from %s - RUN HOME!", hex(C.Gold), snap.carried.name, snap.carried.fromName or "?")
	else
		carriedBanner.Visible = false
	end
	-- incoming trade request card
	if snap.tradeRequest and (snap.tradeRequest.expires or 0) > (snap.now or 0) and not snap.trade then
		tradeReqCard.Visible = true
		tradeReqLabel.Text = string.format("<font color=\"%s\">%s</font> wants to trade", hex(C.Gold), snap.tradeRequest.from)
	else
		tradeReqCard.Visible = false
	end
end

function UI.toast(text: string, kind: string?)
	if #text > 220 then
		text = string.sub(text, 1, 217) .. "..."
	end
	local colors = { good = C.Good, bad = C.Bad, coins = C.Gold, achievement = C.Gold, index = C.Accent2, event = C.Accent, info = Color3.fromRGB(170, 190, 255) }
	local col = colors[kind or "info"] or colors.info
	local label = mk("TextLabel", {
		BackgroundTransparency = 0.12,
		BackgroundColor3 = C.Panel,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Text = text,
		TextColor3 = C.Text,
		Font = Enum.Font.FredokaOne,
		TextSize = 14,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		RichText = false,
		BorderSizePixel = 0,
	}, toastHolder)
	corner(label, 10)
	stroke(label, col, 2, 0.2)
	pad(label, 7)
	task.delay(4.5, function()
		if label and label.Parent then
			label:Destroy()
		end
	end)
end

function UI.alert(text: string)
	UI.toast(text, "bad")
end

function UI.banner(text: string, kind: string?)
	announceToken += 1
	local token = announceToken
	announceLabel.Text = text
	announceLabel.Visible = true
	announceLabel.TextTransparency = 0
	local colors = { event = C.Gold, prime = C.Accent2, index = C.Accent, tier = C.Accent, info = C.Text }
	announceLabel.TextColor3 = colors[kind or "info"] or C.Text
	task.delay(4, function()
		if token == announceToken then
			announceLabel.Visible = false
		end
	end)
end

-- UI construction ---------------------------------------------------------------------------

local function buildStatus(hud: ScreenGui)
	local status = mk("Frame", { Name = "Status", Position = UDim2.new(0.012, 0, 0.012, 0), Size = UDim2.new(0.56, 0, 0, 102), BackgroundColor3 = C.Panel, BackgroundTransparency = 0.06, BorderSizePixel = 0 }, hud)
	corner(status, 16)
	stroke(status, C.Accent, 2, 0.3)
	makeLabel(status, "COINS", UDim2.new(0, 14, 0, 5), UDim2.new(0, 80, 0, 14), C.TextDim, 11)
	coinLabel = makeLabel(status, "0", UDim2.new(0, 12, 0, 16), UDim2.new(0.56, 0, 0, 40), C.Gold, 34)
	coinLabel.TextScaled = true
	incomeLabel = makeLabel(status, "+0/s", UDim2.new(0.58, 0, 0, 22), UDim2.new(0.4, -12, 0, 26), C.Good, 18, Enum.TextXAlignment.Right)
	tierLabel = makeLabel(status, "TIER 1  x1.00", UDim2.new(0, 14, 0, 58), UDim2.new(0.55, 0, 0, 20), C.TextDim, 13)
	indexLabel = makeLabel(status, "INDEX 0/37", UDim2.new(0.55, 0, 0, 58), UDim2.new(0.43, -12, 0, 20), C.Accent2, 13, Enum.TextXAlignment.Right)
	buffsLabel = makeLabel(status, "", UDim2.new(0, 14, 0, 80), UDim2.new(1, -26, 0, 18), C.Accent, 11)

	eventBanner = mk("Frame", { Name = "EventBanner", Position = UDim2.new(0.012, 0, 0, 112), Size = UDim2.new(0.56, 0, 0, 34), BackgroundColor3 = C.Panel, BackgroundTransparency = 0.1, BorderSizePixel = 0, Visible = false }, hud)
	corner(eventBanner, 12)
	stroke(eventBanner, C.Gold, 2, 0.2)
	eventLabel = makeLabel(eventBanner, "", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), C.Gold, 14, Enum.TextXAlignment.Center)

	tradeReqCard = mk("Frame", { Name = "TradeReq", Position = UDim2.new(0.012, 0, 0, 152), Size = UDim2.new(0.56, 0, 0, 62), BackgroundColor3 = C.Panel, BackgroundTransparency = 0.06, BorderSizePixel = 0, Visible = false }, hud)
	corner(tradeReqCard, 12)
	stroke(tradeReqCard, C.Gold, 2, 0.2)
	tradeReqLabel = makeLabel(tradeReqCard, "", UDim2.new(0, 8, 0, 4), UDim2.new(1, -16, 0, 22), C.Text, 12, Enum.TextXAlignment.Center)
	makeButton(tradeReqCard, "ACCEPT", UDim2.new(0.06, 0, 0, 28), UDim2.new(0.42, 0, 0, 28), Color3.fromRGB(40, 150, 110), function()
		UI.fire("TradeRespond", true)
	end, 12)
	makeButton(tradeReqCard, "DECLINE", UDim2.new(0.52, 0, 0, 28), UDim2.new(0.42, 0, 0, 28), Color3.fromRGB(150, 70, 70), function()
		UI.fire("TradeRespond", false)
	end, 12)
end

local function buildNav(hud: ScreenGui)
	local nav = mk("Frame", { Name = "Nav", Position = UDim2.new(0.775, 0, 0.012, 0), Size = UDim2.new(0.213, 0, 0, 300), BackgroundTransparency = 1 }, hud)
	mk("UIListLayout", { FillDirection = Enum.FillDirection.Vertical, Padding = UDim.new(0, 5), HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }, nav)
	local defs = { { "shop", "Shop" }, { "index", "Index" }, { "daily", "Daily" }, { "ranks", "Ranks" }, { "help", "Help" } }
	for i, def in ipairs(defs) do
		local b = makeButton(nav, def[2], UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 0, 50), C.PanelLight, function()
			UI.openPanel(def[1])
		end, 16)
		b.LayoutOrder = i
		stroke(b, C.Accent, 2, 0.45)
		if def[1] == "daily" then
			dailyButtonRef = b
		end
	end
end

local function buildBottomBar(hud: ScreenGui)
	local bar = mk("Frame", { Name = "ActionBar", Position = UDim2.new(0.015, 0, 1, -88), Size = UDim2.new(0.97, 0, 0, 78), BackgroundTransparency = 1 }, hud)
	mk("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 4), HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center }, bar)
	local defs = {
		{ key = "Collect", label = "COLLECT", sub = "Empty", cb = function() UI.fire("Collect") end },
		{ key = "Lock", label = "LOCK", sub = "READY", cb = function() UI.fire("Lock") end },
		{ key = "Swat", label = "SWAT", sub = "Swat thief", cb = function() UI.fire("Swat") end },
		{ key = "Tier", label = "TIER UP", sub = "", cb = function() UI.openPanel("tier") end },
		{ key = "Trade", label = "TRADE", sub = "Trade", cb = function() UI.openPanel("trade") end },
	}
	for _, def in ipairs(defs) do
		local b = mk("TextButton", {
			Size = UDim2.new(0.186, 0, 0.88, 0),
			BackgroundColor3 = C.Panel,
			BackgroundTransparency = 0.04,
			Text = "",
			AutoButtonColor = true,
			BorderSizePixel = 0,
		}, bar)
		corner(b, 14)
		stroke(b, C.Accent, 2, 0.35)
		local main = makeLabel(b, def.label, UDim2.new(0, 0, 0, 6), UDim2.new(1, 0, 0, 0.46), C.Text, 14, Enum.TextXAlignment.Center)
		main.TextScaled = false
		local sub = makeLabel(b, def.sub, UDim2.new(0, 2, 0, 0.56), UDim2.new(1, -4, 0, 0.36), C.TextDim, 10, Enum.TextXAlignment.Center)
		sub.TextWrapped = true
		b.Activated:Connect(function()
			UI.playClick()
			def.cb()
		end)
		bottomButtons[def.key] = { button = b, main = main, sub = sub }
	end
end

local function buildTutorialAndBanners(hud: ScreenGui)
	announceLabel = mk("TextLabel", {
		Name = "Announce",
		Position = UDim2.new(0.06, 0, 0.2, 0),
		Size = UDim2.new(0.88, 0, 0, 64),
		BackgroundColor3 = Color3.fromRGB(10, 12, 28),
		BackgroundTransparency = 0.25,
		Text = "",
		TextColor3 = C.Text,
		Font = Enum.Font.FredokaOne,
		TextScaled = true,
		TextWrapped = true,
		TextStrokeTransparency = 0.3,
		Visible = false,
		ZIndex = 20,
	}, hud)
	corner(announceLabel, 16)
	stroke(announceLabel, C.Gold, 3, 0.2)

	carriedBanner = mk("Frame", { Name = "Carried", Position = UDim2.new(0.1, 0, 0, 152), Size = UDim2.new(0.62, 0, 0, 36), BackgroundColor3 = C.Panel, BackgroundTransparency = 0.06, BorderSizePixel = 0, Visible = false, ZIndex = 6 }, hud)
	corner(carriedBanner, 12)
	stroke(carriedBanner, C.Accent2, 2, 0.2)
	carriedLabel = makeLabel(carriedBanner, "", UDim2.new(0, 4, 0, 0), UDim2.new(1, -8, 1, 0), C.Text, 13, Enum.TextXAlignment.Center)

	tutorialCard = mk("Frame", { Name = "Tutorial", Position = UDim2.new(0.03, 0, 1, -158), Size = UDim2.new(0.94, 0, 0, 60), BackgroundColor3 = C.Panel, BackgroundTransparency = 0.04, BorderSizePixel = 0, Visible = false, ZIndex = 6 }, hud)
	corner(tutorialCard, 14)
	stroke(tutorialCard, C.Accent, 2, 0.15)
	tutorialLabel = makeLabel(tutorialCard, "", UDim2.new(0, 12, 0, 4), UDim2.new(1, -84, 1, -8), C.Text, 13)
	makeButton(tutorialCard, "SKIP", UDim2.new(1, -70, 0.5, -16), UDim2.new(0, 62, 0, 32), C.PanelLight, function()
		UI.fire("SkipTutorial")
	end, 12)

	toastHolder = mk("Frame", { Name = "Toasts", Position = UDim2.new(0.02, 0, 0.24, 0), Size = UDim2.new(0.56, 0, 0.42, 0), BackgroundTransparency = 1, ZIndex = 5 }, hud)
	mk("UIListLayout", { FillDirection = Enum.FillDirection.Vertical, Padding = UDim.new(0, 4), VerticalAlignment = Enum.VerticalAlignment.Bottom, SortOrder = Enum.SortOrder.LayoutOrder }, toastHolder)
end

local function buildModals(hud: ScreenGui)
	modal = mk("Frame", { Name = "Modal", Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = Color3.fromRGB(0, 0, 0), BackgroundTransparency = 0.5, Visible = false, ZIndex = 10 }, hud)
	local panel = mk("Frame", { Name = "Panel", Position = UDim2.new(0.5, 0, 0.5, 0), AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.new(0.92, 0, 0.86, 0), BackgroundColor3 = C.Panel, BorderSizePixel = 0, ZIndex = 11 }, modal)
	corner(panel, 18)
	stroke(panel, C.Accent, 2, 0.25)
	local sizeConstraint = mk("UISizeConstraint", { MaxSize = Vector2.new(620, 640) }, panel)
	modalTitle = makeLabel(panel, "SHOP", UDim2.new(0, 18, 0, 8), UDim2.new(1, -80, 0, 34), C.Text, 22)
	local closeBtn = makeButton(panel, "X", UDim2.new(1, -52, 0, 10), UDim2.new(0, 38, 0, 34), Color3.fromRGB(150, 70, 70), function()
		UI.closePanel()
	end, 16)
	closeBtn.ZIndex = 12
	tabBar = mk("Frame", { Name = "Tabs", Position = UDim2.new(0, 14, 0, 46), Size = UDim2.new(1, -28, 0, 40), BackgroundTransparency = 1, ZIndex = 12 }, panel)
	scroll = mk("ScrollingFrame", {
		Name = "Scroll",
		Position = UDim2.new(0, 10, 0, 92),
		Size = UDim2.new(1, -20, 1, -102),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		CanvasSize = UDim2.new(0, 0, 0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 6,
		ScrollBarImageColor3 = C.Accent,
		ZIndex = 12,
	}, panel)
	mk("UIListLayout", { FillDirection = Enum.FillDirection.Vertical, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, scroll)

	pedModal = mk("Frame", { Name = "PedestalModal", Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = Color3.fromRGB(0, 0, 0), BackgroundTransparency = 0.45, Visible = false, ZIndex = 14 }, hud)
	local pedPanel = mk("Frame", { Position = UDim2.new(0.5, 0, 0.5, 0), AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.new(0.86, 0, 0, 232), BackgroundColor3 = C.Panel, BorderSizePixel = 0, ZIndex = 15 }, pedModal)
	corner(pedPanel, 18)
	stroke(pedPanel, C.Accent2, 2, 0.25)
	local pedSize = mk("UISizeConstraint", { MaxSize = Vector2.new(540, 232) }, pedPanel)
	pedTitle = makeLabel(pedPanel, "PEDESTAL", UDim2.new(0, 16, 0, 8), UDim2.new(1, -70, 0, 28), C.Text, 19)
	local pedClose = makeButton(pedPanel, "X", UDim2.new(1, -48, 0, 10), UDim2.new(0, 34, 0, 32), Color3.fromRGB(150, 70, 70), function()
		pedModal.Visible = false
		UI.pedestalRef = nil
	end, 15)
	pedClose.ZIndex = 16
	pedBody = mk("Frame", { Position = UDim2.new(0, 0, 0, 44), Size = UDim2.new(1, 0, 1, -48), BackgroundTransparency = 1, ZIndex = 16 }, pedPanel)
end

function UI.init(player: Player, actionFn: (string, any?, any?) -> ())
	UI.player = player
	UI.action = actionFn
	local playerGui = player:WaitForChild("PlayerGui")
	gui = mk("ScreenGui", { Name = "ZibbleHUD", IgnoreGuiInset = true, ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, playerGui)
	buildStatus(gui)
	buildNav(gui)
	buildBottomBar(gui)
	buildTutorialAndBanners(gui)
	buildModals(gui)
	-- Periodic timer refresh for countdowns (uses the latest snapshot).
	task.spawn(function()
		while true do
			task.wait(0.5)
			local st = UI.state
			if st and st.event then
				local elapsed = os.clock() - UI.stateClock
				local left = math.max(0, (st.event.endsAt or 0) - (st.now or 0) - elapsed)
				local def = Config.Events[st.event.id]
				if def then
					eventLabel.Text = string.format("%s  %s", def.name, Util.formatTime(left))
				end
			end
			if refreshPending and os.clock() - lastRender > 0.7 then
				refreshPending = false
				if UI.activePanel then
					UI.renderPanel()
				end
				if pedModal.Visible and UI.pedestalRef then
					UI.renderPedestal()
				end
			end
		end
	end)
end

return UI
