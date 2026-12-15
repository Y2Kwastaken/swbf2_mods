-- BFX for Dark Times: runs every mission of this mod. A mission script only says
--   ScriptCB_DoFile("bfxdt_common")
--   BFXDT_Mission("TIS", "a")       -- a = BFX Clone Wars, b = BFX Civil War
-- The maps, skies and sounds are read straight from the Dark Times II addon, and
-- the sides from BFX's own files, so both have to be installed.

ScriptCB_DoFile("setup_teams")
ScriptCB_DoFile("ObjectiveConquest")
ScriptCB_DoFile("bfxdt_maps")
ScriptCB_DoFile("bfxdt_sides")

-- Paths without "dc:" start at data\_lvl_pc
local BDT = "..\\..\\addon\\BDT\\data\\_LVL_PC\\"
local BFX = "..\\..\\addon\\BFX\\data\\_LVL_PC\\"

-- Read one file: { "path", "class", "class", ... }; "bdt:" means the Dark Times addon
local function Load(t, prefix)
	local args = {}
	for i, v in ipairs(t) do args[i] = v end
	args[1] = (prefix or "") .. args[1]
	if string.sub(args[1], 1, 4) == "bdt:" then
		args[1] = BDT .. string.sub(args[1], 5)
	end
	ReadDataFile(unpack(args))
end

local function Pools(list)
	for _, p in ipairs(list) do SetMemoryPoolSize(p[1], p[2]) end
end

-- The attackers are team 1 and the defenders team 2, as on the Dark Times maps:
-- Republic/Empire attack, CIS/Alliance defend.
local TEAM = { rep = 1, cis = 2, imp = 1, all = 2 }

local function Unit(class, low, high) return { class, low, high } end

local function SetupSide(s, map)
	local team = TEAM[s.side]
	SetupTeams{
		[s.side] = {
			team = team,
			units = map.units or 20,
			reinforcements = map.tickets or 150,
			soldier  = Unit(s.soldier, 9, 25),
			assault  = Unit(s.assault, 1, 4),
			engineer = Unit(s.engineer, 1, 4),
			sniper   = Unit(s.sniper, 1, 4),
			officer  = Unit(s.officer, 1, 4),
			special  = Unit(s.special, 1, 4),
		},
	}
	AddUnitClass(team, s.spy, 1, 2)
	AddUnitClass(team, s.elite, 1, 2)
	AddUnitClass(team, s.commander, 0, 1)
	SetHeroClass(team, s.hero)
end

local function Voices(first, second, music)
	voiceSlow = OpenAudioStream("sound\\global.lvl", first .. "_unit_vo_slow")
	AudioStreamAppendSegments("sound\\global.lvl", second .. "_unit_vo_slow", voiceSlow)
	AudioStreamAppendSegments("sound\\global.lvl", "global_vo_slow", voiceSlow)
	voiceQuick = OpenAudioStream("sound\\global.lvl", first .. "_unit_vo_quick")
	AudioStreamAppendSegments("sound\\global.lvl", second .. "_unit_vo_quick", voiceQuick)
	OpenAudioStream("sound\\global.lvl", music)
end

local function TeamSounds(side, other, planet)
	local team, enemy = TEAM[side], TEAM[other]
	SetBleedingVoiceOver(team, team, side .. "_off_com_report_us_overwhelmed", 1)
	SetBleedingVoiceOver(team, enemy, side .. "_off_com_report_enemy_losing", 1)
	SetLowReinforcementsVoiceOver(team, team, side .. "_off_defeat_im", .1, 1)
	SetLowReinforcementsVoiceOver(team, enemy, side .. "_off_victory_im", .1, 1)
	SetOutOfBoundsVoiceOver(team, side .. "leaving")
	local tune = side .. "_" .. string.sub(planet, 1, 3) .. "_amb_"
	SetAmbientMusic(team, 1.0, tune .. "start", 0, 1)
	SetAmbientMusic(team, 0.8, tune .. "middle", 1, 1)
	SetAmbientMusic(team, 0.2, tune .. "end", 2, 1)
	SetVictoryMusic(team, tune .. "victory")
	SetDefeatMusic(team, tune .. "defeat")
end

-- Scripted extras of two maps, as in the Dark Times missions ------------------

-- (the handles are kept so the events are not garbage collected)
BFXDT_EVENTS = {}
local function OnEnter(name, func)
	ActivateRegion(name)
	table.insert(BFXDT_EVENTS, OnEnterRegion(func, name))
end

local MAP_EVENTS = {
	SJC = function() -- the kolto tanks bubble when a player walks up to them
		for i, anim in ipairs({ "koltotank", "koltotank1", "koltotank2", "koltotank3", "koltotank4" }) do
			local name = anim
			OnEnter("anim" .. i, function(region, character)
				if IsCharacterHuman(character) then
					PauseAnimation(name)
					RewindAnimation(name)
					PlayAnimation(name)
				end
			end)
		end
	end,
	KSC = function() -- teleporters
		for i = 1, 4 do
			local path = "tele" .. i .. "path"
			OnEnter("tele" .. i, function(region, character)
				SetEntityMatrix(GetCharacterUnit(character), GetPathPoint(path, 0))
			end)
		end
	end,
	TIS = function() DisableBarriers("doorbarrier") end,
}

-- The mission ------------------------------------------------------------------

function BFXDT_Mission(id, era)
	local map = BFXDT_MAPS[id]
	local rosters = (era == "a") and BFXDT_CW or BFXDT_GCW
	local first, second = rosters[map[era]][1], rosters[map[era]][2]
	local vehicles = map.vehicles and map.vehicles[era]
	ATT, DEF = 1, 2

	function ScriptPostLoad()
		conquest = ObjectiveConquest:New{
			teamATT = ATT, teamDEF = DEF,
			textATT = "game.modes.con", textDEF = "game.modes.con2",
			multiplayerRules = true,
		}
		for _, name in ipairs(map.cps) do
			conquest:AddCommandPost(CommandPost:New{ name = name })
		end
		conquest:Start()
		EnableSPHeroRules()
		if MAP_EVENTS[id] then MAP_EVENTS[id]() end
		for _, s in ipairs(vehicles and vehicles.spawns or {}) do
			SetProperty(s[1], s[2], s[3])
		end
	end

	function ScriptInit()
		print("bfx_dark_times: " .. id .. " era " .. era .. " (roster " .. map[era] .. ")")
		ReadDataFile(BDT .. "Load\\" .. map.load .. ".lvl")
		-- Names of the maps' command posts, then of BFX's units (this addon has no
		-- core.lvl of its own)
		ReadDataFile(BDT .. "core.lvl")
		ReadDataFile(BFX .. "core.lvl")
		ReadDataFile("ingame.lvl")

		SetMaxFlyHeight(map.fly)
		SetMaxPlayerFlyHeight(map.fly)
		Pools{
			{ "SoldierAnimation", 1800 }, { "ClothData", map.cloth or 20 },
			{ "Combo", 50 }, { "Combo::State", 650 }, { "Combo::Transition", 650 },
			{ "Combo::Condition", 650 }, { "Combo::Attack", 550 },
			{ "Combo::DamageSample", 6000 }, { "Combo::Deflect", 100 },
		}

		-- Sounds: the map's own file, then the stock bank of the planet (it has the
		-- units' sounds and the music for each era)
		local bank = (era == "a") and "cw" or "gcw"
		local planet = string.sub(map.planet, 1, 3)
		if map.own then ReadDataFile(BDT .. "sound\\" .. map.own[1] .. ".lvl;" .. map.own[2]) end
		if map.extra then ReadDataFile(BDT .. "sound\\" .. map.extra[1] .. ".lvl;" .. map.extra[2]) end
		if map.also then ReadDataFile("sound\\" .. string.sub(map.also, 1, 3) .. ".lvl;" .. map.also .. bank) end
		ReadDataFile("sound\\" .. planet .. ".lvl;" .. map.planet .. bank)

		for _, file in ipairs(first.load) do Load(file, "SIDE\\BFX\\") end
		for _, file in ipairs(second.load) do Load(file, "SIDE\\BFX\\") end
		if map.turret then ReadDataFile("SIDE\\tur.lvl", "tur_bldg_tat_barge") end
		for _, file in ipairs(vehicles and vehicles.load or {}) do Load(file) end

		SetupSide(first, map)
		SetupSide(second, map)

		local walkers = vehicles and map.walkers or {}
		ClearWalkers()
		AddWalkerType(0, (era == "a") and 4 or 0) -- droidekas
		for legs = 1, 3 do AddWalkerType(legs, walkers[legs] or 0) end

		Pools{
			{ "Aimer", 75 }, { "AmmoCounter", 1024 }, { "BaseHint", 1024 },
			{ "ConnectivityGraphFollower", 200 }, { "EnergyBar", 1024 },
			{ "EntityCloth", map.cloth or 41 }, { "EntityFlyer", 32 }, { "EntityHover", 32 },
			{ "EntityLight", 200 }, { "EntitySoundStream", 8 }, { "EntitySoundStatic", 45 },
			{ "MountedTurret", 32 }, { "Navigator", 150 }, { "Obstacle", 1024 },
			{ "PathFollower", 200 }, { "PathNode", 1024 }, { "SoundSpaceRegion", 64 },
			{ "TentacleSimulator", 24 }, { "TreeGridStack", 1024 }, { "UnitAgent", 128 },
			{ "UnitController", 128 }, { "Weapon", 1024 },
		}
		if walkers[3] then SetMemoryPoolSize("CommandWalker", walkers[3]) end
		SetSpawnDelay(10, 0.25)

		local lvl = BDT .. map.dir .. "\\"
		ReadDataFile(lvl .. map.dir .. ".lvl", map.mode)
		local dense = "false"
		if map.sky then
			local sky = map.sky[math.random(table.getn(map.sky))]
			ReadDataFile(lvl .. sky[1] .. ".lvl", sky[2])
			dense = sky.dense or dense
			if sky.wind then
				SetClassProperty("leaves", "WindSpeed", 55)
				SetClassProperty("leaves", "WindDirection", "15, 25")
			end
		end
		SetDenseEnvironment(dense)
		if map.birds then
			SetNumBirdTypes(1)
			SetBirdType(0, 1.0, "bird")
			SetNumFishTypes(1)
			SetFishType(0, 0.8, "fish")
		end

		Voices(first.side, second.side, bank .. "_music")
		if map.own and map.own[3] then OpenAudioStream(BDT .. "sound\\" .. map.own[1] .. ".lvl", map.own[3]) end
		-- (twice, as in every stock mission: one for music, one for ambience)
		local stream = (planet == "kas") and "kas" or map.planet
		OpenAudioStream("sound\\" .. planet .. ".lvl", stream)
		OpenAudioStream("sound\\" .. planet .. ".lvl", stream)
		TeamSounds(first.side, second.side, map.planet)
		TeamSounds(second.side, first.side, map.planet)

		SetSoundEffect("ScopeDisplayZoomIn", "binocularzoomin")
		SetSoundEffect("ScopeDisplayZoomOut", "binocularzoomout")
		SetSoundEffect("SpawnDisplayUnitChange", "shell_select_unit")
		SetSoundEffect("SpawnDisplayUnitAccept", "shell_menu_enter")
		SetSoundEffect("SpawnDisplaySpawnPointChange", "shell_select_change")
		SetSoundEffect("SpawnDisplaySpawnPointAccept", "shell_menu_enter")
		SetSoundEffect("SpawnDisplayBack", "shell_menu_exit")

		for _, shot in ipairs(map.shots) do AddCameraShot(unpack(shot)) end
	end
end
