--!strict
-- WorldService: builds the entire Zibble Lab map procedurally at server start
-- (plaza, kiosks, 8 lab plots, pedestals, leaderboards, event pedestal) and
-- owns all visual helpers for Zibbles, shields, pickups and beams.

local Workspace = workspace
local Lighting = game:GetService("Lighting")
local CollectionService = game:GetService("CollectionService")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("ZibbleShared")
local Config = require(Shared:WaitForChild("Config"))
local Util = require(Shared:WaitForChild("Util"))

local WorldService = {}

WorldService.plazaY = 0.6
WorldService.plots = {} :: { [number]: any }
WorldService.boards = {} :: { [string]: TextLabel }
WorldService.eventPedestal = nil :: any

local PLOT_COLORS = {
	Color3.fromRGB(0, 230, 180), Color3.fromRGB(255, 90, 160), Color3.fromRGB(90, 160, 255), Color3.fromRGB(255, 200, 60),
	Color3.fromRGB(160, 110, 255), Color3.fromRGB(90, 235, 120), Color3.fromRGB(255, 130, 50), Color3.fromRGB(70, 200, 255),
}

local DARK = Color3.fromRGB(34, 38, 74)
local METAL = Color3.fromRGB(56, 62, 108)
local GOLD = Color3.fromRGB(255, 210, 70)

-- Part helpers ------------------------------------------------------------

local function part(parent: Instance?, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?, opts: any?): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CanCollide = opts ~= nil and opts.collide == true
	p.CanTouch = opts ~= nil and opts.touch == true
	p.CanQuery = opts ~= nil and opts.query == true
	p.CastShadow = opts ~= nil and opts.shadow == true
	if opts and opts.transparency then
		p.Transparency = opts.transparency
	end
	if opts and opts.shape then
		p.Shape = opts.shape
	end
	if opts and opts.name then
		p.Name = opts.name
	end
	if parent then
		p.Parent = parent
	end
	return p
end

local function addMesh(p: Part, meshType: Enum.MeshType): Part
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = meshType
	mesh.Scale = Vector3.new(1, 1, 1)
	mesh.Parent = p
	return p
end

local function ballPart(parent: Instance?, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?, transparency: number?): Part
	local p = part(parent, size, cf, color, material, { transparency = transparency })
	addMesh(p, Enum.MeshType.Sphere)
	return p
end

-- A vertical cylinder disc: size = (diameter, height, diameter)
local function discPart(parent: Instance?, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?, opts: any?): Part
	local p = part(parent, size, cf, color, material, opts)
	addMesh(p, Enum.MeshType.Cylinder)
	return p
end

local function makeBillboard(anchor: BasePart, size: UDim2, offset: Vector3, text: string, color: Color3, maxDist: number?, rich: boolean?): TextLabel
	local gui = Instance.new("BillboardGui")
	gui.Name = "Billboard"
	gui.Size = size
	gui.StudsOffset = offset
	gui.AlwaysOnTop = false
	gui.MaxDistance = maxDist or 110
	gui.LightInfluence = 0
	gui.Parent = anchor
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.FredokaOne
	label.Text = text
	label.TextColor3 = color
	label.TextStrokeTransparency = 0.35
	label.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
	label.TextScaled = false
	label.TextSize = 20
	label.TextWrapped = true
	label.RichText = rich == true
	label.Parent = gui
	return label
end

local function addSparkles(parent: BasePart, color: Color3, rate: number?)
	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = "Sparkles"
	emitter.Color = ColorSequence.new(color)
	emitter.Size = NumberSequence.new(0.35)
	emitter.Transparency = NumberSequence.new(0.2)
	emitter.Lifetime = NumberRange.new(1, 1.6)
	emitter.Rate = rate or 6
	emitter.Speed = NumberRange.new(0.6, 1.8)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.LightEmission = 1
	emitter.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	emitter.Parent = parent
	return emitter
end

local function addHighlight(model: Model, fill: Color3, outline: Color3)
	local hl = Instance.new("Highlight")
	hl.FillColor = fill
	hl.OutlineColor = outline
	hl.FillTransparency = 0.6
	hl.OutlineTransparency = 0.1
	hl.DepthMode = Enum.HighlightDepthMode.Occluded
	hl.Parent = model
end

-- Coordinates --------------------------------------------------------------

local function polar(angleDeg: number, radius: number): Vector3
	local a = math.rad(angleDeg)
	return Vector3.new(math.sin(a) * radius, WorldService.plazaY, math.cos(a) * radius)
end
WorldService.polar = polar

function WorldService.plotCenter(plotIndex: number): Vector3
	local plot = WorldService.plots[plotIndex]
	if plot then
		return plot.cframe.Position
	end
	return Vector3.new(0, WorldService.plazaY, 0)
end

-- Zibble models --------------------------------------------------------------

local function buildAccessory(model: Model, kind: string, look: any, bodySize: Vector3, scale: number, bodyColor: Color3, accent: Color3, material: Enum.Material)
	local topY = bodySize.Y * 0.5
	if kind == "antenna" then
		part(model, Vector3.new(0.28 * scale, 1.6 * scale, 0.28 * scale), CFrame.new(0, topY + 0.8 * scale, 0), accent, Enum.Material.Neon)
		ballPart(model, Vector3.new(0.8 * scale, 0.8 * scale, 0.8 * scale), CFrame.new(0, topY + 1.7 * scale, 0), accent, Enum.Material.Neon)
	elseif kind == "horns" then
		for _, sx in ipairs({ -1, 1 }) do
			part(model, Vector3.new(0.5 * scale, 1.5 * scale, 0.5 * scale), CFrame.new(sx * bodySize.X * 0.28, topY + 0.6 * scale, 0) * CFrame.Angles(0, 0, math.rad(-sx * 25)), accent, Enum.Material.Neon)
		end
	elseif kind == "ears" then
		for _, sx in ipairs({ -1, 1 }) do
			part(model, Vector3.new(0.9 * scale, 1.1 * scale, 0.4 * scale), CFrame.new(sx * bodySize.X * 0.3, topY + 0.45 * scale, 0) * CFrame.Angles(0, 0, math.rad(-sx * 18)), accent, Enum.Material.SmoothPlastic)
		end
	elseif kind == "spikes" then
		for i = -2, 2 do
			local h = (1.0 + ((i % 2 == 0) and 0.3 or 0)) * scale
			part(model, Vector3.new(0.4 * scale, h, 0.4 * scale), CFrame.new(i * bodySize.X * 0.18, topY + h * 0.5, 0), accent, Enum.Material.Neon)
		end
	elseif kind == "crown" then
		discPart(model, Vector3.new(bodySize.X * 0.52, 0.3 * scale, bodySize.Z * 0.52), CFrame.new(0, topY + 0.15 * scale, 0), GOLD, Enum.Material.Neon)
		for i = -1, 1 do
			part(model, Vector3.new(0.35 * scale, 0.8 * scale, 0.35 * scale), CFrame.new(i * bodySize.X * 0.18, topY + 0.65 * scale, 0), Color3.fromRGB(255, 230, 120), Enum.Material.Neon)
		end
	elseif kind == "halo" then
		discPart(model, Vector3.new(2.4 * scale, 0.16 * scale, 2.4 * scale), CFrame.new(0, topY + 1.4 * scale, 0), Color3.fromRGB(255, 235, 130), Enum.Material.Neon)
	elseif kind == "wings" then
		for _, sx in ipairs({ -1, 1 }) do
			part(model, Vector3.new(0.2 * scale, 1.4 * scale, 2.2 * scale), CFrame.new(sx * (bodySize.X * 0.5 + 0.9 * scale), bodySize.Y * 0.1, 0.3 * scale) * CFrame.Angles(0, math.rad(sx * 25), math.rad(-sx * 15)), accent, Enum.Material.Glass, { transparency = 0.15 })
		end
	elseif kind == "crystal" then
		for i = -1, 1 do
			part(model, Vector3.new(0.6 * scale, 1.8 * scale, 0.6 * scale), CFrame.new(i * bodySize.X * 0.22, topY + 0.6 * scale, 0) * CFrame.Angles(0, 0, math.rad(i * 20)), accent, Enum.Material.Ice, { transparency = 0.2 })
		end
	elseif kind == "flame" then
		local flame = ballPart(model, Vector3.new(1.2 * scale, 1.6 * scale, 1.2 * scale), CFrame.new(0, topY + 0.6 * scale, 0), Color3.fromRGB(255, 170, 60), Enum.Material.Neon, 0.2)
		addSparkles(flame, Color3.fromRGB(255, 150, 60), 10)
	elseif kind == "arms" then
		for _, sx in ipairs({ -1, 1 }) do
			ballPart(model, Vector3.new(1.0 * scale, 1.0 * scale, 1.0 * scale), CFrame.new(sx * (bodySize.X * 0.5 + 0.3 * scale), -bodySize.Y * 0.1, 0), bodyColor, material)
		end
	end
end

-- Builds a Zibble model around the origin facing -Z. Returns (model, bodyHeight).
function WorldService.buildZibbleModel(species: string, stage: number, gold: boolean?): (Model, number)
	local sp = Config.Species[species] or Config.Species.blobbo
	local look = sp.look
	local scale = Config.StageScale[stage] or 1
	local bodySize = look.size * scale
	local model = Instance.new("Model")
	model.Name = "Zibble_" .. species .. "_" .. tostring(stage)
	local bodyColor = gold and GOLD or look.body
	local accent = gold and Color3.fromRGB(255, 245, 180) or look.accent
	local material = look.material or Enum.Material.SmoothPlastic
	local body = part(model, bodySize, CFrame.new(0, 0, 0), bodyColor, material, { name = "Body" })
	if look.mesh == "sphere" then
		addMesh(body, Enum.MeshType.Sphere)
	elseif look.mesh == "cylinder" then
		addMesh(body, Enum.MeshType.Cylinder)
	end
	-- eyes on the -Z face
	local eyeR = math.max(0.3, math.min(bodySize.X, bodySize.Z) * 0.15)
	local frontZ = -bodySize.Z * 0.5 + eyeR * 0.25
	local eyeXs: { number } = {}
	local eyeCount = look.eyes or 2
	if eyeCount <= 1 then
		table.insert(eyeXs, 0)
	else
		for i = 1, eyeCount do
			local t = ((i - 1) / (eyeCount - 1)) - 0.5
			table.insert(eyeXs, t * bodySize.X * 0.52)
		end
	end
	for _, ex in ipairs(eyeXs) do
		ballPart(model, Vector3.new(eyeR * 2, eyeR * 2, eyeR * 2), CFrame.new(ex, bodySize.Y * 0.12, frontZ), Color3.fromRGB(255, 255, 255), Enum.Material.SmoothPlastic)
		ballPart(model, Vector3.new(eyeR, eyeR, eyeR), CFrame.new(ex, bodySize.Y * 0.12, frontZ - eyeR * 0.62), Color3.fromRGB(18, 18, 28), Enum.Material.SmoothPlastic)
	end
	if stage >= 2 and look.s2 then
		buildAccessory(model, look.s2, look, bodySize, scale, bodyColor, accent, material)
	end
	if stage >= 3 and look.s3 then
		buildAccessory(model, look.s3, look, bodySize, scale, bodyColor, accent, material)
	end
	if species == "prime" then
		buildAccessory(model, "crown", look, bodySize, scale, bodyColor, accent, material)
		addHighlight(model, Color3.fromRGB(255, 215, 80), Color3.fromRGB(255, 255, 255))
		addSparkles(body, Color3.fromRGB(255, 220, 120), 14)
	elseif gold then
		addHighlight(model, Color3.fromRGB(255, 210, 70), Color3.fromRGB(255, 240, 180))
		addSparkles(body, Color3.fromRGB(255, 220, 110), 10)
	end
	model.PrimaryPart = body
	model.WorldPivot = CFrame.new(0, 0, 0)
	return model, bodySize.Y
end

-- Pedestals and plots ---------------------------------------------------------

local function buildPedestal(plot: any, pedIndex: number, offset: Vector3)
	local topY = Config.World.PedestalTopY
	local baseCf = plot.cframe * CFrame.new(offset.X, 0, offset.Z)
	local base = part(plot.model, Vector3.new(4.6, 0.5, 4.6), baseCf * CFrame.new(0, 0.25, 0), DARK, Enum.Material.SmoothPlastic)
	local pillar = part(plot.model, Vector3.new(1.4, 2.5, 1.4), baseCf * CFrame.new(0, 1.75, 0), plot.color, Enum.Material.Neon, { transparency = 0.25 })
	local top = part(plot.model, Vector3.new(4.4, 0.3, 4.4), baseCf * CFrame.new(0, topY - 0.15, 0), METAL, Enum.Material.SmoothPlastic)
	top.Name = "Pedestal" .. tostring(pedIndex)
	top:SetAttribute("PlotIndex", plot.index)
	top:SetAttribute("PedIndex", pedIndex)
	top:SetAttribute("OwnerId", 0)
	top:SetAttribute("Active", false)
	CollectionService:AddTag(top, "ZibblePedestal")
	local label = makeBillboard(top, UDim2.new(0, 214, 0, 98), Vector3.new(0, 3.1, 0), "LOCKED", Color3.fromRGB(190, 196, 224), 80, true)
	label.TextSize = 17
	plot.pedestals[pedIndex] = {
		base = base,
		pillar = pillar,
		top = top,
		label = label,
		baseCf = baseCf,
		topPos = baseCf:PointToWorldSpace(Vector3.new(0, topY, 0)),
		rot = baseCf - baseCf.Position,
		active = false,
		model = nil,
		height = 0,
	}
end

local function buildPlot(index: number)
	local angle = ((index - 1) / Config.PlotCount) * math.pi * 2
	local center = Vector3.new(math.sin(angle) * Config.World.PlotDistance, WorldService.plazaY, math.cos(angle) * Config.World.PlotDistance)
	local cframe = CFrame.lookAt(center, Vector3.new(0, WorldService.plazaY, 0))
	local color = PLOT_COLORS[index] or PLOT_COLORS[1]
	local model = Instance.new("Model")
	model.Name = "Plot" .. tostring(index)
	model.Parent = Workspace
	local plot: any = {
		index = index,
		model = model,
		cframe = cframe,
		color = color,
		pedestals = {},
		ownerId = 0,
		lockedVisual = false,
	}
	WorldService.plots[index] = plot

	-- floor
	part(model, Vector3.new(Config.World.PlotSize, 0.5, Config.World.PlotSize), cframe * CFrame.new(0, -0.25, 0), Color3.fromRGB(38, 42, 80), Enum.Material.SmoothPlastic, { collide = true, query = true, name = "Floor" })
	-- neon border strips
	local half = Config.World.PlotSize * 0.5 - 0.4
	for _, edge in ipairs({
		{ Vector3.new(half, 0, 0), Vector3.new(0.5, 0.2, Config.World.PlotSize) },
		{ Vector3.new(-half, 0, 0), Vector3.new(0.5, 0.2, Config.World.PlotSize) },
		{ Vector3.new(0, 0, half), Vector3.new(Config.World.PlotSize, 0.2, 0.5) },
		{ Vector3.new(0, 0, -half), Vector3.new(Config.World.PlotSize, 0.2, 0.5) },
	}) do
		part(model, edge[2], cframe * CFrame.new(edge[1].X, 0.1, edge[1].Z), color, Enum.Material.Neon, { transparency = 0.2 })
	end
	-- corner posts with the plot number
	for _, corner in ipairs({ { 1, 1 }, { 1, -1 }, { -1, 1 }, { -1, -1 } }) do
		local postCf = cframe * CFrame.new(corner[1] * (half - 1), 3, corner[2] * (half - 1))
		part(model, Vector3.new(1.2, 6, 1.2), postCf, DARK, Enum.Material.SmoothPlastic)
		ballPart(model, Vector3.new(1.8, 1.8, 1.8), postCf * CFrame.new(0, 3.6, 0), color, Enum.Material.Neon)
	end
	-- pedestals
	for pedIndex, offset in ipairs(Config.World.PedestalOffsets) do
		buildPedestal(plot, pedIndex, offset)
	end
	-- collect pad
	local collectOffset = Config.World.CollectPadOffset
	local collectPad = part(model, Vector3.new(10, 0.4, 10), cframe * CFrame.new(collectOffset.X, 0.2, collectOffset.Z), color, Enum.Material.Neon, { transparency = 0.3, touch = true })
	collectPad.Name = "CollectPad"
	collectPad:SetAttribute("Kind", "collect")
	collectPad:SetAttribute("PlotIndex", index)
	CollectionService:AddTag(collectPad, "ZibbleInteract")
	plot.collectPad = collectPad
	plot.collectPos = cframe:PointToWorldSpace(Vector3.new(collectOffset.X, 0.8, collectOffset.Z))
	makeBillboard(collectPad, UDim2.new(0, 190, 0, 34), Vector3.new(0, 2.2, 0), "COLLECT COINS", Color3.fromRGB(255, 255, 255), 70)

	-- incubator
	local incOffset = Config.World.IncubatorOffset
	local incubator = part(model, Vector3.new(9, 0.5, 9), cframe * CFrame.new(incOffset.X, 0.25, incOffset.Z), Color3.fromRGB(22, 24, 48), Enum.Material.SmoothPlastic, { collide = true })
	incubator.Name = "Incubator"
	plot.incubatorCf = cframe * CFrame.new(incOffset.X, 0.6, incOffset.Z)
	makeBillboard(incubator, UDim2.new(0, 170, 0, 30), Vector3.new(0, 2.4, 0), "POD INCUBATOR", Color3.fromRGB(180, 220, 255), 60)

	-- lock console
	local lockOffset = Config.World.LockConsoleOffset
	local lockConsole = part(model, Vector3.new(3.4, 3.6, 2.2), cframe * CFrame.new(lockOffset.X, 1.8, lockOffset.Z), DARK, Enum.Material.SmoothPlastic, { collide = true })
	lockConsole.Name = "LockConsole"
	lockConsole:SetAttribute("Kind", "lock")
	lockConsole:SetAttribute("PlotIndex", index)
	CollectionService:AddTag(lockConsole, "ZibbleInteract")
	part(model, Vector3.new(3.0, 0.4, 0.3), cframe * CFrame.new(lockOffset.X, 3.3, lockOffset.Z - 1.15), color, Enum.Material.Neon)
	plot.lockConsole = lockConsole
	makeBillboard(lockConsole, UDim2.new(0, 170, 0, 30), Vector3.new(0, 2.6, 0), "LOCK LAB", Color3.fromRGB(255, 255, 255), 70)

	-- owner sign facing the plaza
	local signOffset = Config.World.SignOffset
	local sign = part(model, Vector3.new(16, 5.5, 0.5), cframe * CFrame.new(signOffset.X, 3.6, signOffset.Z), Color3.fromRGB(22, 24, 50), Enum.Material.SmoothPlastic)
	part(model, Vector3.new(1, 1, 1), cframe * CFrame.new(signOffset.X - 6.5, 1.4, signOffset.Z), DARK, Enum.Material.SmoothPlastic, { collide = true })
	part(model, Vector3.new(1, 1, 1), cframe * CFrame.new(signOffset.X + 6.5, 1.4, signOffset.Z), DARK, Enum.Material.SmoothPlastic, { collide = true })
	-- two thin posts holding the sign
	part(model, Vector3.new(0.6, 1.6, 0.6), cframe * CFrame.new(signOffset.X - 6.5, 1.0, signOffset.Z), METAL, Enum.Material.SmoothPlastic)
	part(model, Vector3.new(0.6, 1.6, 0.6), cframe * CFrame.new(signOffset.X + 6.5, 1.0, signOffset.Z), METAL, Enum.Material.SmoothPlastic)
	local sg = Instance.new("SurfaceGui")
	sg.Face = Enum.NormalId.Front
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.PixelsPerStud = 40
	sg.Parent = sign
	local signLabel = Instance.new("TextLabel")
	signLabel.BackgroundTransparency = 1
	signLabel.Size = UDim2.fromScale(1, 1)
	signLabel.Font = Enum.Font.FredokaOne
	signLabel.TextScaled = true
	signLabel.TextColor3 = color
	signLabel.Text = "LAB " .. tostring(index) .. "\nFREE PLOT"
	signLabel.Parent = sg
	plot.signLabel = signLabel

	-- lock/shield dome (hidden unless locked)
	local shield = ballPart(model, Vector3.new(62, 22, 62), cframe * CFrame.new(0, 8, 0), color, Enum.Material.ForceField, 1)
	shield.Name = "Shield"
	plot.shieldPart = shield

	-- sentry mount
	local sentry = part(model, Vector3.new(1, 6, 1), cframe * CFrame.new(21, 3, -14), DARK, Enum.Material.SmoothPlastic)
	local sentryBall = ballPart(model, Vector3.new(1.8, 1.8, 1.8), cframe * CFrame.new(21, 6.4, -14), Color3.fromRGB(120, 130, 160), Enum.Material.Neon)
	part(model, Vector3.new(1, 1, 1), cframe * CFrame.new(0, 0, 0), DARK, Enum.Material.SmoothPlastic, { transparency = 1 })
	plot.sentry = sentry
	plot.sentryBall = sentryBall

	-- owner spawn
	plot.spawnCf = cframe * CFrame.new(Config.World.OwnerSpawnOffset.X, 3.2, Config.World.OwnerSpawnOffset.Z)

	-- path from plaza to the plot entrance
	local dir = Vector3.new(center.X, 0, center.Z).Unit
	local startPos = dir * 50
	local endPos = dir * (Config.World.PlotDistance - Config.World.PlotSize * 0.5 + 1)
	local mid = (startPos + endPos) * 0.5
	local length = (endPos - startPos).Magnitude
	part(nil, Vector3.new(9, 0.3, length), CFrame.lookAt(Vector3.new(mid.X, 0.25, mid.Z), Vector3.new(endPos.X, 0.25, endPos.Z)), Color3.fromRGB(46, 52, 96), Enum.Material.SmoothPlastic, { collide = true }).Parent = Workspace
	return plot
end

-- Kiosks and plaza ---------------------------------------------------------

local function buildKiosk(opts: any)
	local pos = polar(opts.angle, opts.radius)
	local cf = CFrame.lookAt(pos, Vector3.new(0, WorldService.plazaY, 0))
	local model = Instance.new("Model")
	model.Name = opts.name
	model.Parent = Workspace
	part(model, Vector3.new(14, 3, 6), cf * CFrame.new(0, 1.5, 0), DARK, Enum.Material.SmoothPlastic, { collide = true })
	part(model, Vector3.new(14, 7.5, 1), cf * CFrame.new(0, 3.75, 2.6), opts.color, Enum.Material.SmoothPlastic, { collide = true, transparency = 0.15 })
	ballPart(model, Vector3.new(6, 6, 6), cf * CFrame.new(0, 8.8, 0), opts.color, Enum.Material.Neon, 0.1)
	local anchor = part(model, Vector3.new(1, 1, 1), cf * CFrame.new(0, 6.2, 1.6), opts.color, Enum.Material.Neon, { transparency = 1 })
	makeBillboard(anchor, UDim2.new(0, 300, 0, 76), Vector3.new(0, 0, 0), opts.title, Color3.fromRGB(255, 255, 255), 220)
	local pad = part(model, Vector3.new(10, 0.3, 4), cf * CFrame.new(0, 0.2, -4.3), opts.color, Enum.Material.Neon, { transparency = 0.35 })
	pad.Name = opts.name .. "Pad"
	pad:SetAttribute("Kind", opts.kind)
	if opts.tab then
		pad:SetAttribute("Tab", opts.tab)
	end
	CollectionService:AddTag(pad, "ZibbleInteract")
	return model
end

local function buildLeaderboardWall()
	local pos = polar(0, 44)
	local cf = CFrame.lookAt(Vector3.new(pos.X, 6.5, pos.Z), Vector3.new(0, 6.5, 0))
	local model = Instance.new("Model")
	model.Name = "LeaderboardWall"
	model.Parent = Workspace
	part(model, Vector3.new(46, 13, 1.2), cf, DARK, Enum.Material.SmoothPlastic, { collide = true })
	local definitions = {
		{ key = "income", title = "TOP INCOME /s", offset = -14.5, color = Color3.fromRGB(0, 230, 180) },
		{ key = "index", title = "TOP INDEX", offset = 0, color = Color3.fromRGB(190, 110, 255) },
		{ key = "coins", title = "TOP COINS", offset = 14.5, color = Color3.fromRGB(255, 210, 70) },
	}
	for _, def in ipairs(definitions) do
		local boardPart = part(model, Vector3.new(13, 10, 0.4), cf * CFrame.new(def.offset, 0.5, -0.8), Color3.fromRGB(14, 16, 36), Enum.Material.SmoothPlastic)
		local sg = Instance.new("SurfaceGui")
		sg.Face = Enum.NormalId.Front
		sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		sg.PixelsPerStud = 32
		sg.Parent = boardPart
		local title = Instance.new("TextLabel")
		title.BackgroundTransparency = 1
		title.Size = UDim2.new(1, 0, 0, 0.2)
		title.Font = Enum.Font.FredokaOne
		title.TextScaled = true
		title.TextColor3 = def.color
		title.Text = def.title
		title.Parent = sg
		local body = Instance.new("TextLabel")
		body.BackgroundTransparency = 1
		body.Position = UDim2.new(0, 0, 0.22, 0)
		body.Size = UDim2.new(1, 0, 0.76, 0)
		body.Font = Enum.Font.FredokaOne
		body.TextScaled = true
		body.TextXAlignment = Enum.TextXAlignment.Left
		body.TextYAlignment = Enum.TextYAlignment.Top
		body.TextColor3 = Color3.fromRGB(240, 245, 255)
		body.Text = "No data yet"
		body.Parent = sg
		WorldService.boards[def.key] = body
	end
	-- ranks podium
	local podPos = polar(0, 36)
	local podCf = CFrame.lookAt(podPos, Vector3.new(0, WorldService.plazaY, 0))
	local podium = part(nil, Vector3.new(8, 1.2, 4), podCf * CFrame.new(0, 0.6, 0), Color3.fromRGB(255, 210, 70), Enum.Material.Neon, { transparency = 0.25 })
	podium.Name = "RanksPodium"
	podium.Parent = Workspace
	podium:SetAttribute("Kind", "ranks")
	CollectionService:AddTag(podium, "ZibbleInteract")
	makeBillboard(podium, UDim2.new(0, 210, 0, 34), Vector3.new(0, 2.2, 0), "RANKS & AWARDS", Color3.fromRGB(255, 225, 120), 140)
end

local function buildEventPedestal()
	local pos = polar(180, 17)
	local cf = CFrame.lookAt(pos, Vector3.new(0, WorldService.plazaY, 0))
	local model = Instance.new("Model")
	model.Name = "EventPedestal"
	model.Parent = Workspace
	local base = part(model, Vector3.new(5, 0.6, 5), cf * CFrame.new(0, 0.3, 0), DARK, Enum.Material.SmoothPlastic)
	part(model, Vector3.new(1.6, 2.6, 1.6), cf * CFrame.new(0, 1.9, 0), GOLD, Enum.Material.Neon, { transparency = 0.2 })
	local top = part(model, Vector3.new(5, 0.4, 5), cf * CFrame.new(0, 3.4, 0), METAL, Enum.Material.SmoothPlastic)
	local label = makeBillboard(top, UDim2.new(0, 220, 0, 84), Vector3.new(0, 3.4, 0), "EVENT PEDESTAL", GOLD, 140, true)
	label.TextSize = 19
	local rot = cf - cf.Position
	WorldService.eventPedestal = {
		model = model,
		topPos = cf:PointToWorldSpace(Vector3.new(0, 3.6, 0)),
		rot = rot,
		cf = cf,
		label = label,
		zibbleModel = nil,
		zibbleHeight = 0,
		zibbleData = nil,
	}
end

function WorldService.setEventPedestalZibble(zibble: any?, model: Model?, height: number?)
	local ep = WorldService.eventPedestal
	if not ep then
		return
	end
	if ep.zibbleModel then
		ep.zibbleModel:Destroy()
		ep.zibbleModel = nil
	end
	ep.zibbleData = zibble
	ep.zibbleModel = model
	ep.zibbleHeight = height or 0
	if model and height then
		model:PivotTo(CFrame.new(ep.topPos + Vector3.new(0, height * 0.5, 0)) * ep.rot)
	end
end

-- World build entry point ---------------------------------------------------

function WorldService.build()
	-- Lighting mood
	Lighting.Brightness = 2.4
	Lighting.ClockTime = 14.5
	Lighting.Ambient = Color3.fromRGB(92, 102, 130)
	Lighting.OutdoorAmbient = Color3.fromRGB(120, 130, 165)
	Lighting.EnvironmentDiffuseScale = 0.6
	Lighting.EnvironmentSpecularScale = 0.6
	local function ensureLighting(class: string, name: string): Instance
		local existing = Lighting:FindFirstChild(name)
		if existing then
			return existing
		end
		local inst = Instance.new(class)
		inst.Name = name
		inst.Parent = Lighting
		return inst
	end
	local atmosphere = ensureLighting("Atmosphere", "ZibbleAtmosphere") :: Atmosphere
	atmosphere.Density = 0.28
	atmosphere.Offset = 0.15
	atmosphere.Color = Color3.fromRGB(200, 215, 255)
	atmosphere.Decay = Color3.fromRGB(70, 60, 140)
	atmosphere.Glare = 0.1
	atmosphere.Haze = 1.6
	local bloom = ensureLighting("BloomEffect", "ZibbleBloom") :: BloomEffect
	bloom.Intensity = 0.55
	bloom.Size = 22
	bloom.Threshold = 0.95
	local cc = ensureLighting("ColorCorrectionEffect", "ZibbleColor") :: ColorCorrectionEffect
	cc.Saturation = 0.15
	cc.Contrast = 0.05
	cc.Brightness = 0.02

	Workspace.FallenPartsDestroyHeight = -160

	-- ground
	part(Workspace, Vector3.new(Config.World.GroundSize, 4, Config.World.GroundSize), CFrame.new(0, -2, 0), Color3.fromRGB(26, 30, 58), Enum.Material.SmoothPlastic, { collide = true, query = true, name = "Ground" })

	-- plaza disc (cylinder axis rotated to vertical)
	local plaza = part(Workspace, Vector3.new(1.4, 116, 116), CFrame.new(0, WorldService.plazaY - 0.7, 0) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(44, 48, 98), Enum.Material.SmoothPlastic, { collide = true, query = true, name = "PlazaFloor", shape = Enum.PartType.Cylinder })
	plaza.CanTouch = true
	-- decorative plaza ring
	local ring = part(Workspace, Vector3.new(0.25, 98, 98), CFrame.new(0, WorldService.plazaY + 0.08, 0) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(0, 230, 180), Enum.Material.Neon, { shape = Enum.PartType.Cylinder, transparency = 0.35 })
	ring.CanCollide = false

	-- centre vat
	local vat = discPart(Workspace, Vector3.new(17, 6.5, 17), CFrame.new(0, WorldService.plazaY + 3.25, 0), Color3.fromRGB(90, 235, 150), Enum.Material.Neon, { transparency = 0.15, collide = true })
	vat.Name = "SlimeVat"
	addSparkles(vat, Color3.fromRGB(150, 255, 190), 18)
	discPart(Workspace, Vector3.new(19, 1.2, 19), CFrame.new(0, WorldService.plazaY + 0.6, 0), METAL, Enum.Material.SmoothPlastic, { collide = true })
	local titleAnchor = part(Workspace, Vector3.new(1, 1, 1), CFrame.new(0, 26, 0), GOLD, Enum.Material.Neon, { transparency = 1 })
	local title = makeBillboard(titleAnchor, UDim2.new(0, 620, 0, 150), Vector3.new(0, 0, 0), "ZIBBLE LAB", GOLD, 900)
	title.TextSize = 120
	title.TextStrokeTransparency = 0.1
	local sub = makeBillboard(titleAnchor, UDim2.new(0, 420, 0, 50), Vector3.new(0, -5.5, 0), "FEED  -  MUTATE  -  SNATCH", Color3.fromRGB(0, 230, 180), 900)
	sub.TextSize = 42

	-- plaza pillars
	for i = 1, 12 do
		local angle = i * 30
		local pos = polar(angle, 51)
		part(Workspace, Vector3.new(2, 15, 2), CFrame.new(pos.X, WorldService.plazaY + 7.5, pos.Z), DARK, Enum.Material.SmoothPlastic, { collide = true })
		local ball = ballPart(Workspace, Vector3.new(2.6, 2.6, 2.6), CFrame.new(pos.X, WorldService.plazaY + 15.6, pos.Z), (i % 2 == 0) and Color3.fromRGB(0, 230, 180) or Color3.fromRGB(255, 90, 160), Enum.Material.Neon)
		ball.CanCollide = false
	end

	-- kiosks
	buildKiosk({ name = "PodShop", angle = 40, radius = 34, color = Color3.fromRGB(120, 220, 90), kind = "shop", tab = "pods", title = "POD SHOP" })
	buildKiosk({ name = "SnackStand", angle = 140, radius = 34, color = Color3.fromRGB(255, 140, 60), kind = "shop", tab = "snacks", title = "SNACK STAND" })
	buildKiosk({ name = "TierChamber", angle = 220, radius = 34, color = Color3.fromRGB(190, 110, 255), kind = "tier", title = "TIER UP" })
	buildKiosk({ name = "TradeHub", angle = 320, radius = 34, color = Color3.fromRGB(0, 230, 180), kind = "trade", title = "TRADE HUB" })
	buildKiosk({ name = "HelpKiosk", angle = 95, radius = 24, color = Color3.fromRGB(90, 160, 255), kind = "help", title = "HOW TO PLAY" })

	-- leaderboard wall and event pedestal
	buildLeaderboardWall()
	buildEventPedestal()

	-- lab plots
	for i = 1, Config.PlotCount do
		buildPlot(i)
	end
end

-- Live visual update API ------------------------------------------------------

function WorldService.setPedestalActive(plotIndex: number, pedIndex: number, active: boolean)
	local plot = WorldService.plots[plotIndex]
	if not plot then
		return
	end
	local ped = plot.pedestals[pedIndex]
	if not ped then
		return
	end
	ped.active = active
	ped.top:SetAttribute("Active", active)
	ped.pillar.Transparency = active and 0.25 or 0.75
	ped.pillar.Color = active and plot.color or Color3.fromRGB(80, 86, 120)
	if not active then
		ped.label.Text = '<font color="#aab0cc">LOCKED</font>\n<font color="#7f86a8">Buy in the Shop</font>'
	end
end

function WorldService.setPedestalLabel(plotIndex: number, pedIndex: number, text: string)
	local plot = WorldService.plots[plotIndex]
	if not plot then
		return
	end
	local ped = plot.pedestals[pedIndex]
	if ped then
		ped.label.Text = text
	end
end

function WorldService.clearPedestalModel(plotIndex: number, pedIndex: number)
	local plot = WorldService.plots[plotIndex]
	if not plot then
		return
	end
	local ped = plot.pedestals[pedIndex]
	if ped and ped.model then
		ped.model:Destroy()
		ped.model = nil
		ped.height = 0
	end
end

-- Removes the model from the pedestal and returns it (used when snatching).
function WorldService.takePedestalModel(plotIndex: number, pedIndex: number): Model?
	local plot = WorldService.plots[plotIndex]
	if not plot then
		return nil
	end
	local ped = plot.pedestals[pedIndex]
	if not ped then
		return nil
	end
	local model = ped.model
	ped.model = nil
	ped.height = 0
	return model
end

function WorldService.setPedestalModel(plotIndex: number, pedIndex: number, model: Model, height: number)
	local plot = WorldService.plots[plotIndex]
	if not plot then
		return
	end
	local ped = plot.pedestals[pedIndex]
	if not ped then
		return
	end
	if ped.model then
		ped.model:Destroy()
	end
	ped.model = model
	ped.height = height
	model:PivotTo(CFrame.new(ped.topPos + Vector3.new(0, height * 0.5, 0)) * ped.rot)
end

function WorldService.setPedestalOwner(plotIndex: number, ownerId: number)
	local plot = WorldService.plots[plotIndex]
	if not plot then
		return
	end
	plot.ownerId = ownerId
	for _, ped in pairs(plot.pedestals) do
		ped.top:SetAttribute("OwnerId", ownerId)
	end
	local ownerText = ownerId > 0 and ("LAB " .. tostring(plotIndex) .. "\nOwner: " .. tostring(plot.ownerName or "?")) or ("LAB " .. tostring(plotIndex) .. "\nFREE PLOT")
	plot.signLabel.Text = ownerText
end

function WorldService.setSign(plotIndex: number, text: string)
	local plot = WorldService.plots[plotIndex]
	if plot then
		plot.signLabel.Text = text
	end
end

function WorldService.setShield(plotIndex: number, visible: boolean, color: Color3?)
	local plot = WorldService.plots[plotIndex]
	if not plot then
		return
	end
	plot.lockedVisual = visible
	if color then
		plot.shieldPart.Color = color
	end
	plot.shieldPart.Transparency = visible and 0.78 or 1
end

function WorldService.setSentryLevel(plotIndex: number, level: number)
	local plot = WorldService.plots[plotIndex]
	if not plot then
		return
	end
	plot.sentryBall.Color = level > 0 and Color3.fromRGB(255, 90, 90) or Color3.fromRGB(120, 130, 160)
	plot.sentryBall.Material = level > 0 and Enum.Material.Neon or Enum.Material.SmoothPlastic
end

function WorldService.flashBeam(a: Vector3, b: Vector3, color: Color3, duration: number?)
	local dist = (b - a).Magnitude
	if dist < 0.5 then
		return
	end
	local mid = (a + b) * 0.5
	local beam = Instance.new("Part")
	beam.Anchored = true
	beam.CanCollide = false
	beam.CanQuery = false
	beam.CanTouch = false
	beam.Material = Enum.Material.Neon
	beam.Color = color
	beam.Size = Vector3.new(0.5, 0.5, dist)
	beam.CFrame = CFrame.lookAt(mid, b)
	beam.Parent = Workspace
	task.delay(duration or 0.25, function()
		if beam.Parent then
			beam:Destroy()
		end
	end)
end

function WorldService.spawnPickup(snackId: string, position: Vector3, ttl: number): Part
	local snack = Config.Snacks[snackId] or Config.Snacks.berry
	local p = ballPart(Workspace, Vector3.new(2.6, 2.6, 2.6), CFrame.new(position + Vector3.new(0, 1.6, 0)), snack.color, Enum.Material.Neon, 0.05)
	p.Name = "SnackPickup"
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = true
	p.CanQuery = false
	p:SetAttribute("SnackId", snackId)
	CollectionService:AddTag(p, "ZibblePickup")
	local label = makeBillboard(p, UDim2.new(0, 160, 0, 26), Vector3.new(0, 1.6, 0), snack.name, Color3.fromRGB(255, 255, 255), 90)
	label.TextSize = 22
	addSparkles(p, snack.color, 8)
	task.delay(ttl, function()
		if p.Parent then
			p:Destroy()
		end
	end)
	return p
end

-- Spawn point inside a plot for its owner
function WorldService.getPlotSpawn(plotIndex: number): CFrame
	local plot = WorldService.plots[plotIndex]
	if plot then
		return plot.spawnCf
	end
	return CFrame.new(0, 5, 0)
end

return WorldService
