--!strict
-- Zibble Lab - shared configuration (single source of truth for all balance data)
-- Shared by server and client. Keep this file free of game logic.

local Config = {}

Config.Version = 1
Config.ServerSize = 8
Config.PlotCount = 8

-- Starting kit
Config.StartCoins = 100
Config.StartSnacks = { berry = 1 }
Config.StartTier = 1
Config.StartPedestals = 2

-- Income / tanks
Config.BaseTankSeconds = 120
Config.TankStepSeconds = 30
Config.OfflineRate = 0.2
Config.OfflineMaxSeconds = 4 * 60 * 60

-- Lock / shield / snatch tuning
Config.BaseLockSeconds = 60
Config.LockStepSeconds = 15
Config.LockCooldownSeconds = 90
Config.NewbieShieldSeconds = 90
Config.GuardNewbieShieldSeconds = 180
Config.PlaceProtectSeconds = 8
Config.CarrySlowFactor = 0.6
Config.SteadyHandsSlowFactor = 0.8
Config.SwatRange = 12
Config.SwatCooldown = 2
Config.SnatchRange = 14
Config.FeedRange = 18
Config.TradeRange = 34
Config.TradeTimeout = 90
Config.TradeMaxItems = 3
Config.SellPodRefund = 0.5
Config.SellSnackRefund = 0.4
Config.InsuranceRate = 0.25
Config.GoldIncomeMult = 2
Config.RushHourMult = 2
Config.BoostMult = 2

-- Pass tuning
Config.VIPIncomeMult = 1.25
Config.VIPExtraPedestals = 2
Config.SnackClubDiscount = 0.25
Config.SnackClubBerryInterval = 300
Config.SnackClubBerryCap = 20
Config.GuardLockBonus = 30
Config.GuardLockCooldownCut = 30

-- Index / achievements
Config.IndexBonusPerMilestone = 0.03
Config.IndexMilestones = { 9, 18, 28, 37 }
Config.IndexTotal = 37

-- World geometry
Config.World = {
	PlazaRadius = 54,
	PlotDistance = 132,
	PlotSize = 54,
	GroundSize = 620,
	PedestalOffsets = {
		Vector3.new(-18, 0, 17),
		Vector3.new(-9, 0, 17),
		Vector3.new(0, 0, 17),
		Vector3.new(9, 0, 17),
		Vector3.new(18, 0, 17),
		Vector3.new(-18, 0, 6),
		Vector3.new(-9, 0, 6),
		Vector3.new(0, 0, 6),
		Vector3.new(9, 0, 6),
		Vector3.new(18, 0, 6),
	},
	CollectPadOffset = Vector3.new(0, 0, -6),
	IncubatorOffset = Vector3.new(14, 0, -6),
	LockConsoleOffset = Vector3.new(-14, 0, -6),
	SignOffset = Vector3.new(0, 0, -22),
	OwnerSpawnOffset = Vector3.new(0, 0, -15),
	PedestalTopY = 3.2,
}

-- Palette
Config.Colors = {
	Background = Color3.fromRGB(16, 18, 38),
	Panel = Color3.fromRGB(28, 32, 64),
	PanelLight = Color3.fromRGB(42, 48, 92),
	Accent = Color3.fromRGB(0, 230, 180),
	Accent2 = Color3.fromRGB(255, 90, 160),
	Gold = Color3.fromRGB(255, 210, 70),
	Text = Color3.fromRGB(245, 248, 255),
	TextDim = Color3.fromRGB(160, 170, 200),
	Good = Color3.fromRGB(90, 235, 120),
	Bad = Color3.fromRGB(255, 90, 90),
	Locked = Color3.fromRGB(130, 140, 170),
}

-- Rarities (UI colour + ordering)
Config.Rarities = {
	Common = Color3.fromRGB(170, 180, 200),
	Uncommon = Color3.fromRGB(90, 220, 120),
	Rare = Color3.fromRGB(80, 160, 255),
	Epic = Color3.fromRGB(190, 110, 255),
	Legendary = Color3.fromRGB(255, 160, 60),
	Mythic = Color3.fromRGB(255, 70, 110),
	Secret = Color3.fromRGB(255, 110, 230),
}

-- Snacks
Config.SnackOrder = { "berry", "crunch", "bolt", "spicy", "thunder", "nebula", "rainbow" }
Config.Snacks = {
	berry = { name = "Berry Snack", price = 40, unlockTier = 1, color = Color3.fromRGB(255, 90, 130), glyph = "B", desc = "Sweet starter chow." },
	crunch = { name = "Crunch Snack", price = 180, unlockTier = 1, color = Color3.fromRGB(240, 180, 90), glyph = "C", desc = "Crunchy and loud." },
	bolt = { name = "Bolt Snack", price = 900, unlockTier = 1, color = Color3.fromRGB(255, 230, 70), glyph = "Z", desc = "Tastes like a battery." },
	spicy = { name = "Spicy Snack", price = 4500, unlockTier = 1, color = Color3.fromRGB(255, 110, 50), glyph = "S", desc = "Extremely hot." },
	thunder = { name = "Thunder Snack", price = 25000, unlockTier = 2, color = Color3.fromRGB(120, 170, 255), glyph = "T", desc = "Bottled lightning." },
	nebula = { name = "Nebula Snack", price = 150000, unlockTier = 3, color = Color3.fromRGB(170, 100, 255), glyph = "N", desc = "Space candy." },
	rainbow = { name = "Rainbow Snack", price = 1500000, unlockTier = 4, color = Color3.fromRGB(255, 120, 220), glyph = "R", desc = "Evolves Galacto into Zibble Prime." },
}

-- Species (13). stages[1..3] are the display names for stage I..III; prime uses stage 4.
Config.SpeciesOrder = { "blobbo", "wubbo", "spudsy", "chompo", "zappi", "wingy", "gloopy", "crysta", "robbo", "ghosto", "flamo", "cosmo", "prime" }
Config.Species = {
	blobbo = {
		rarity = "Common", baseIncome = 2, pod = "basic",
		stages = { "Blobbo", "Gloopz", "Blobzilla" },
		needs = { "berry", "crunch" },
		look = { mesh = "sphere", size = Vector3.new(4, 4, 4), body = Color3.fromRGB(120, 220, 90), accent = Color3.fromRGB(0, 200, 220), eyes = 2, s2 = "antenna", s3 = "crown" },
		hint = "The friendliest goo in the lab.",
	},
	wubbo = {
		rarity = "Common", baseIncome = 4, pod = "basic",
		stages = { "Wubbo", "Wubblor", "Wubbolord" },
		needs = { "berry", "crunch" },
		look = { mesh = "sphere", size = Vector3.new(4, 4.6, 4), body = Color3.fromRGB(90, 180, 255), accent = Color3.fromRGB(255, 140, 220), eyes = 2, s2 = "ears", s3 = "horns" },
		hint = "Wobbles when happy.",
	},
	spudsy = {
		rarity = "Common", baseIncome = 7, pod = "basic",
		stages = { "Spudsy", "Spudster", "Spud Titan" },
		needs = { "crunch", "bolt" },
		look = { mesh = "block", size = Vector3.new(4.6, 3.6, 3.6), body = Color3.fromRGB(215, 180, 120), accent = Color3.fromRGB(140, 100, 60), eyes = 2, s2 = "horns", s3 = "crown" },
		hint = "Part potato, part trouble.",
	},
	chompo = {
		rarity = "Uncommon", baseIncome = 15, pod = "wild",
		stages = { "Chompo", "Chomper", "Chompzilla" },
		needs = { "crunch", "spicy" },
		look = { mesh = "sphere", size = Vector3.new(4.6, 4, 4.6), body = Color3.fromRGB(255, 90, 140), accent = Color3.fromRGB(255, 230, 220), eyes = 2, s2 = "spikes", s3 = "horns" },
		hint = "Bites first, asks later.",
	},
	zappi = {
		rarity = "Uncommon", baseIncome = 25, pod = "wild",
		stages = { "Zappi", "Zapptric", "Zapptron" },
		needs = { "bolt", "thunder" },
		look = { mesh = "sphere", size = Vector3.new(3.8, 4.2, 3.8), body = Color3.fromRGB(255, 230, 70), accent = Color3.fromRGB(90, 140, 255), eyes = 2, s2 = "antenna", s3 = "spikes" },
		hint = "Do not lick.",
	},
	wingy = {
		rarity = "Rare", baseIncome = 60, pod = "rare",
		stages = { "Wingy", "Wingston", "Wingaroth" },
		needs = { "bolt", "thunder" },
		look = { mesh = "sphere", size = Vector3.new(4, 4, 4), body = Color3.fromRGB(150, 110, 255), accent = Color3.fromRGB(255, 230, 140), eyes = 2, s2 = "wings", s3 = "halo" },
		hint = "Flies for about four seconds.",
	},
	gloopy = {
		rarity = "Rare", baseIncome = 100, pod = "rare",
		stages = { "Gloopy", "Gloopra", "Gloopthulhu" },
		needs = { "spicy", "nebula" },
		look = { mesh = "sphere", size = Vector3.new(4.6, 3.8, 4.6), body = Color3.fromRGB(40, 200, 170), accent = Color3.fromRGB(10, 90, 110), eyes = 3, s2 = "arms", s3 = "spikes" },
		hint = "Several arms, no manners.",
	},
	crysta = {
		rarity = "Epic", baseIncome = 350, pod = "epic",
		stages = { "Crysta", "Crystalis", "Crystara" },
		needs = { "spicy", "thunder" },
		look = { mesh = "block", size = Vector3.new(4, 4.6, 4), body = Color3.fromRGB(140, 230, 255), accent = Color3.fromRGB(90, 140, 255), eyes = 2, s2 = "crystal", s3 = "crown", material = Enum.Material.Ice },
		hint = "Shiny and slightly judgemental.",
	},
	robbo = {
		rarity = "Epic", baseIncome = 600, pod = "epic",
		stages = { "Robbo", "Robbot", "Robbox" },
		needs = { "bolt", "nebula" },
		look = { mesh = "block", size = Vector3.new(4.2, 4.2, 4.2), body = Color3.fromRGB(185, 195, 210), accent = Color3.fromRGB(0, 230, 180), eyes = 2, s2 = "antenna", s3 = "arms", material = Enum.Material.Metal },
		hint = "Beep boop, feed me.",
	},
	ghosto = {
		rarity = "Legendary", baseIncome = 2200, pod = "legend",
		stages = { "Ghosto", "Ghostini", "Ghostor" },
		needs = { "thunder", "nebula" },
		look = { mesh = "sphere", size = Vector3.new(4.2, 4.8, 4.2), body = Color3.fromRGB(225, 225, 255), accent = Color3.fromRGB(150, 140, 255), eyes = 2, s2 = "halo", s3 = "crown", material = Enum.Material.Neon },
		hint = "Says boo. Means it.",
	},
	flamo = {
		rarity = "Legendary", baseIncome = 3500, pod = "legend",
		stages = { "Flamo", "Flamio", "Infernix" },
		needs = { "thunder", "nebula" },
		look = { mesh = "sphere", size = Vector3.new(4.2, 4.8, 4.2), body = Color3.fromRGB(255, 130, 50), accent = Color3.fromRGB(255, 220, 90), eyes = 2, s2 = "flame", s3 = "horns", material = Enum.Material.Neon },
		hint = "Warm to the touch. Too warm.",
	},
	cosmo = {
		rarity = "Mythic", baseIncome = 12000, pod = "mythic",
		stages = { "Cosmo", "Cosmix", "Galacto" },
		needs = { "nebula", "nebula" },
		look = { mesh = "sphere", size = Vector3.new(4.6, 4.6, 4.6), body = Color3.fromRGB(90, 60, 200), accent = Color3.fromRGB(255, 210, 70), eyes = 3, s2 = "halo", s3 = "crystal" },
		hint = "Contains an entire galaxy. Probably.",
	},
	prime = {
		rarity = "Secret", baseIncome = 10000, pod = "mythic",
		stages = { "Zibble Prime", "Zibble Prime", "Zibble Prime", "Zibble Prime" },
		needs = { "rainbow", "rainbow" },
		look = { mesh = "sphere", size = Vector3.new(6, 6, 6), body = Color3.fromRGB(255, 215, 80), accent = Color3.fromRGB(255, 120, 220), eyes = 3, s2 = "wings", s3 = "halo", material = Enum.Material.Neon },
		hint = "Secret final evolution. Feed a Rainbow Snack to Galacto.",
	},
}

-- Stage multipliers: 1, 3, 9, and 25 for Zibble Prime (stage 4)
Config.StageMult = { 1, 3, 9, 25 }
Config.StageScale = { 1, 1.32, 1.68, 2.4 }

-- Pods (coins only)
Config.PodOrder = { "basic", "wild", "rare", "epic", "legend", "mythic" }
Config.Pods = {
	basic = { name = "Basic Pod", cost = 150, tier = 1, color = Color3.fromRGB(120, 220, 90), odds = { { "blobbo", 60 }, { "wubbo", 30 }, { "spudsy", 10 } } },
	wild = { name = "Wild Pod", cost = 1200, tier = 1, color = Color3.fromRGB(255, 140, 60), odds = { { "spudsy", 35 }, { "chompo", 40 }, { "zappi", 25 } } },
	rare = { name = "Rare Pod", cost = 8000, tier = 2, color = Color3.fromRGB(80, 160, 255), odds = { { "zappi", 40 }, { "wingy", 40 }, { "gloopy", 20 } } },
	epic = { name = "Epic Pod", cost = 60000, tier = 3, color = Color3.fromRGB(190, 110, 255), odds = { { "gloopy", 30 }, { "crysta", 45 }, { "robbo", 25 } } },
	legend = { name = "Legend Pod", cost = 400000, tier = 4, color = Color3.fromRGB(255, 160, 60), odds = { { "robbo", 40 }, { "ghosto", 35 }, { "flamo", 25 } } },
	mythic = { name = "Mythic Pod", cost = 3000000, tier = 5, color = Color3.fromRGB(255, 70, 110), odds = { { "ghosto", 25 }, { "flamo", 30 }, { "cosmo", 45 } } },
}
Config.HatchSeconds = 2.5
Config.PodLook = {
	basic = Color3.fromRGB(120, 220, 90),
	wild = Color3.fromRGB(255, 140, 60),
	rare = Color3.fromRGB(80, 160, 255),
	epic = Color3.fromRGB(190, 110, 255),
	legend = Color3.fromRGB(255, 160, 60),
	mythic = Color3.fromRGB(255, 70, 110),
}

-- Upgrades. Cost of next level = floor(base * growth ^ currentLevel).
Config.UpgradeOrder = { "pedestal", "income", "tank", "discount", "lock", "sentry" }
Config.Upgrades = {
	pedestal = { name = "New Pedestal", desc = "+1 pedestal slot for an extra Zibble", max = 6, base = 500, growth = 4.6, glyph = "P" },
	income = { name = "Fast Feeders", desc = "+10% coins from every Zibble", max = 20, base = 600, growth = 1.55, glyph = "F" },
	tank = { name = "Bigger Tank", desc = "+30s before a pedestal tank fills up", max = 10, base = 500, growth = 1.5, glyph = "T" },
	discount = { name = "Snack Saver", desc = "-5% off all snacks", max = 5, base = 1000, growth = 2.2, glyph = "S" },
	lock = { name = "Lock Timer", desc = "+15s lab lock duration", max = 3, base = 2500, growth = 2.5, glyph = "L" },
	sentry = { name = "Sentry", desc = "Zaps thieves inside your lab (faster each level)", max = 3, base = 3000, growth = 3, glyph = "Z" },
}
Config.SentryIntervals = { 5, 3.5, 2.5 }
Config.SentryStunSeconds = 1.5

-- Tier-Up (rebirth)
Config.TierBaseCosts = { 15000, 150000, 1500000, 15000000 }
Config.TierStepAfterFive = 10
Config.TierMultGrowth = 1.5
Config.TierGifts = {
	[2] = { snacks = { bolt = 1, spicy = 1 } },
	[3] = { snacks = { thunder = 1, spicy = 2 } },
	[4] = { snacks = { nebula = 1, rainbow = 1 } },
	[5] = { snacks = { nebula = 2, rainbow = 1 } },
}
Config.TierDefaultGift = { snacks = { rainbow = 1 } }

-- Daily rewards (index 1..7)
Config.DailyRewards = {
	{ coins = 500, snacks = { berry = 1 } },
	{ coins = 1500, snacks = { crunch = 1 } },
	{ coins = 4000, snacks = { bolt = 1 } },
	{ coins = 10000, snacks = { spicy = 2 } },
	{ coins = 30000, snacks = { thunder = 1 } },
	{ coins = 90000, snacks = { nebula = 1 } },
	{ coins = 250000, snacks = { rainbow = 1 }, boostSeconds = 600 },
}

-- Achievements. cond type: "stat" | "index" | "prime" | "bestIncome" | "streak" | "tier"
Config.AchievementOrder = {
	"first_feed", "feeder_50", "feeder_500", "first_hatch", "hatch_25", "hatch_100",
	"first_snatch", "snatch_10", "snatch_50", "first_defend", "lock_10",
	"tier_2", "tier_3", "tier_4", "tier_5",
	"index_10", "index_20", "index_30", "first_prime",
	"income_1k", "income_10k", "coins_100k", "coins_10m", "trader", "streak_7",
}
Config.Achievements = {
	first_feed = { name = "First Bite", desc = "Feed a Zibble for the first time", cond = { type = "stat", key = "feeds", target = 1 }, coins = 100 },
	feeder_50 = { name = "Chef in Training", desc = "Feed Zibbles 50 times", cond = { type = "stat", key = "feeds", target = 50 }, coins = 2500 },
	feeder_500 = { name = "Master Chef", desc = "Feed Zibbles 500 times", cond = { type = "stat", key = "feeds", target = 500 }, coins = 50000 },
	first_hatch = { name = "Pod Popper", desc = "Hatch your first Pod", cond = { type = "stat", key = "hatches", target = 1 }, coins = 150 },
	hatch_25 = { name = "Pod Pro", desc = "Hatch 25 Pods", cond = { type = "stat", key = "hatches", target = 25 }, coins = 10000 },
	hatch_100 = { name = "Pod Fanatic", desc = "Hatch 100 Pods", cond = { type = "stat", key = "hatches", target = 100 }, coins = 100000 },
	first_snatch = { name = "Gotcha!", desc = "Snatch a Zibble from another lab", cond = { type = "stat", key = "snatches", target = 1 }, coins = 500 },
	snatch_10 = { name = "Slippery Scientist", desc = "Snatch 10 Zibbles", cond = { type = "stat", key = "snatches", target = 10 }, coins = 5000, income = 0.02 },
	snatch_50 = { name = "Lab Bandit", desc = "Snatch 50 Zibbles", cond = { type = "stat", key = "snatches", target = 50 }, coins = 50000, income = 0.03 },
	first_defend = { name = "Swat Team", desc = "Swat a thief carrying a Zibble", cond = { type = "stat", key = "defends", target = 1 }, coins = 1000 },
	lock_10 = { name = "Safety First", desc = "Lock your lab 10 times", cond = { type = "stat", key = "locks", target = 10 }, coins = 2000 },
	tier_2 = { name = "Tier 2 Lab", desc = "Reach Lab Tier 2", cond = { type = "tier", target = 2 }, coins = 5000 },
	tier_3 = { name = "Tier 3 Lab", desc = "Reach Lab Tier 3", cond = { type = "tier", target = 3 }, coins = 50000 },
	tier_4 = { name = "Tier 4 Lab", desc = "Reach Lab Tier 4", cond = { type = "tier", target = 4 }, coins = 500000 },
	tier_5 = { name = "Tier 5 Lab", desc = "Reach Lab Tier 5", cond = { type = "tier", target = 5 }, coins = 5000000, income = 0.05 },
	index_10 = { name = "Collector", desc = "Discover 10 Zibble forms", cond = { type = "index", target = 10 }, coins = 10000 },
	index_20 = { name = "Curator", desc = "Discover 20 Zibble forms", cond = { type = "index", target = 20 }, coins = 100000 },
	index_30 = { name = "Professor", desc = "Discover 30 Zibble forms", cond = { type = "index", target = 30 }, coins = 1000000 },
	first_prime = { name = "ZIBBLE PRIME!", desc = "Discover the secret Zibble Prime", cond = { type = "prime", target = 1 }, coins = 250000, income = 0.05 },
	income_1k = { name = "Rising Star", desc = "Reach 1,000 coins per second", cond = { type = "bestIncome", target = 1000 }, coins = 25000 },
	income_10k = { name = "Lab Tycoon", desc = "Reach 10,000 coins per second", cond = { type = "bestIncome", target = 10000 }, coins = 500000 },
	coins_100k = { name = "Coin Saver", desc = "Earn 100,000 coins in total", cond = { type = "stat", key = "coinsEarned", target = 100000 }, coins = 10000 },
	coins_10m = { name = "Coin Ocean", desc = "Earn 10,000,000 coins in total", cond = { type = "stat", key = "coinsEarned", target = 10000000 }, coins = 500000 },
	trader = { name = "Deal Maker", desc = "Complete a trade", cond = { type = "stat", key = "trades", target = 1 }, coins = 5000 },
	streak_7 = { name = "Seven Day Scientist", desc = "Reach a 7 day login streak", cond = { type = "streak", target = 7 }, coins = 100000 },
}

-- World events
Config.EventOrder = { "snackStorm", "goldenZibble", "mutationBeam", "rushHour" }
Config.Events = {
	snackStorm = { name = "SNACK STORM!", desc = "Snacks are raining in the plaza!", duration = 75, weight = 30, color = Color3.fromRGB(90, 235, 120) },
	goldenZibble = { name = "GOLDEN ZIBBLE!", desc = "A wild golden Zibble appeared in the plaza - carry it home!", duration = 90, weight = 25, color = Color3.fromRGB(255, 210, 70) },
	mutationBeam = { name = "MUTATION BEAM!", desc = "A random Zibble is evolving for free!", duration = 12, weight = 25, color = Color3.fromRGB(190, 110, 255) },
	rushHour = { name = "RUSH HOUR!", desc = "All Zibbles earn 2x coins!", duration = 120, weight = 20, color = Color3.fromRGB(255, 90, 160) },
}
Config.EventMinGap = 210
Config.EventMaxGap = 330
Config.FirstEventDelay = 90
Config.SnackStormPickups = 10
Config.SnackStormLife = 60
Config.GoldenChannelSeconds = 3

-- Game passes (prices in Robux are suggestions; the publisher configures real products)
Config.PassOrder = { "vip", "autocollect", "snackclub", "steadyhands", "labguard" }
Config.Passes = {
	vip = { name = "VIP Lab", robux = 399, desc = "+25% coins, +2 pedestal slots, gold name tag, golden Zibbles", glyph = "V" },
	autocollect = { name = "Auto Collector", robux = 249, desc = "Pedestal tanks bank coins automatically", glyph = "A" },
	snackclub = { name = "Snack Club", robux = 199, desc = "25% off pods and snacks + a free Berry Snack every 5 minutes", glyph = "C" },
	steadyhands = { name = "Steady Hands", robux = 149, desc = "Carry snatched Zibbles 20% faster", glyph = "H" },
	labguard = { name = "Lab Guard", robux = 299, desc = "+30s lock, -30s lock cooldown, 3 minute newbie shield", glyph = "G" },
}
Config.PassIds = { vip = 0, autocollect = 0, snackclub = 0, steadyhands = 0, labguard = 0 }

-- Developer products (fixed contents, never random)
Config.Products = {
	{ key = "coins_10k", name = "Pocket of Coins", desc = "10,000 Coins", robux = 25, grant = { coins = 10000 }, glyph = "$" },
	{ key = "coins_60k", name = "Jar of Coins", desc = "60,000 Coins", robux = 99, grant = { coins = 60000 }, glyph = "$" },
	{ key = "coins_400k", name = "Tank of Coins", desc = "400,000 Coins", robux = 299, grant = { coins = 400000 }, glyph = "$" },
	{ key = "coins_2500k", name = "Vat of Coins", desc = "2,500,000 Coins", robux = 799, grant = { coins = 2500000 }, glyph = "$" },
	{ key = "crate_spicy", name = "Spicy Crate", desc = "Spicy Snack x3 + Thunder Snack x2", robux = 49, grant = { snacks = { spicy = 3, thunder = 2 } }, glyph = "!" },
	{ key = "crate_nebula", name = "Nebula Crate", desc = "Thunder Snack x3 + Nebula Snack x2", robux = 149, grant = { snacks = { thunder = 3, nebula = 2 } }, glyph = "!" },
	{ key = "boost_2x", name = "2x Coin Boost", desc = "Double coins for 15 minutes", robux = 39, grant = { boostSeconds = 900 }, glyph = "x2" },
	{ key = "rainbow_snack", name = "Rainbow Snack", desc = "1 Rainbow Snack (turns Galacto into Zibble Prime)", robux = 149, grant = { snacks = { rainbow = 1 } }, glyph = "R" },
}
Config.ProductIds = {
	coins_10k = 0, coins_60k = 0, coins_400k = 0, coins_2500k = 0,
	crate_spicy = 0, crate_nebula = 0, boost_2x = 0, rainbow_snack = 0,
}

-- Tutorial steps (client displays text for tutorialStep)
Config.Tutorial = {
	[0] = "Tap your Zibble and press FEED to mutate it!",
	[1] = "Collect your coins at the glowing COLLECT PAD.",
	[2] = "Open the SHOP and hatch a new Pod.",
	[3] = "Press LOCK so thieves cannot snatch your Zibbles!",
	[4] = "SNATCH a Zibble from a neighbour's unlocked lab!",
	[5] = "You are a real scientist now. Feed, mutate and Tier Up!",
}
Config.TutorialMax = 5

-- Client UI copy for Help panel
Config.HelpSteps = {
	"1. Feed Zibbles snacks to mutate them (stage I > II > III).",
	"2. Zibbles fill their tank with coins. Collect at your Collect Pad.",
	"3. Buy Pods in the Shop for new Zibbles. Duplicates are fine - feed them!",
	"4. Press LOCK to block thieves for a while. Sentry zaps them.",
	"5. Snatch from unlocked labs: walk in, grab, run home. Carrying slows you!",
	"6. Equip the Slime Swatter to make thieves drop what they carry.",
	"7. Tier Up at the Promotion Chamber to reset for a permanent multiplier and new Pods.",
	"8. Complete the Index, claim the daily streak, and hunt the secret Zibble Prime!",
}

return Config
