-- BFX rosters. Each one copies the class list of one of BFX 2.2's own missions
-- (named after the planet), so only combinations BFX itself uses are loaded.
--   load      files in SIDE\BFX and the classes read from them
--   then the classes by job; spy and elite allow 1-2, the commander 0-1

local CIS = { "cis_inf_rifleman", "cis_inf_rocketeer", "cis_inf_engineer", "cis_inf_officer", "cis_inf_magnaguard", "cis_inf_commander" }
local EP3 = { "rep_inf_ep3_rifleman", "rep_inf_ep3_rocketeer", "rep_inf_ep3_engineer", "rep_inf_ep3_officer", "rep_inf_ep3_jettrooper", "rep_inf_commando" }
local ALL = { "all_inf_rifleman", "all_inf_rocketeer", "all_inf_engineer", "all_inf_sniper", "all_inf_officer", "all_inf_mercenary" }
local IMP = { "imp_inf_rocketeer", "imp_inf_sniper", "imp_inf_officer", "imp_inf_dark_trooper", "imp_inf_commando" }

-- one file's load list: { "file", shared classes, then this roster's extras }
local function F(file, base, more)
	local t = { file }
	for _, class in ipairs(base) do table.insert(t, class) end
	for _, class in ipairs(more or {}) do table.insert(t, class) end
	return t
end

-- a clone regiment's seven classes
local function R(file, tag, more)
	local base = {}
	for _, job in ipairs({ "rifleman", "rocketeer", "engineer", "sniper", "officer", "jettrooper", "commander" }) do
		table.insert(base, "rep_inf_" .. tag .. "_" .. job)
	end
	return F(file, base, more)
end

local function Clones(t)
	local s = t.skin or "ep3"
	return {
		side = "rep", load = t.load,
		soldier = "rep_inf_" .. s .. "_rifleman", assault = "rep_inf_" .. s .. "_rocketeer",
		engineer = t.engineer or "rep_inf_" .. s .. "_engineer", sniper = t.sniper,
		officer = "rep_inf_" .. s .. "_officer", special = t.special or "rep_inf_ep3_jettrooper",
		spy = t.spy, elite = t.elite, commander = t.commander, hero = t.hero,
	}
end

local function Droids(t)
	local load = { F("cis.lvl", CIS, { t.sniper or "cis_inf_sniper", t.special, t.spy or "cis_inf_recon", t.hero }) }
	if t.kas then
		table.insert(load, { "jungle.lvl", "cis_inf_kas_rifleman", "cis_inf_kas_rocketeer", "cis_inf_kas_sniper" })
	end
	return {
		side = "cis", load = load,
		soldier = "cis_inf_rifleman", assault = "cis_inf_rocketeer", engineer = "cis_inf_engineer",
		sniper = t.sniper or "cis_inf_sniper", officer = "cis_inf_officer", special = t.special,
		spy = t.spy or "cis_inf_recon", elite = "cis_inf_magnaguard", commander = "cis_inf_commander", hero = t.hero,
	}
end

local function Rebels(t)
	local load = { F("all.lvl", ALL, { t.spy, t.elite, t.commander, t.hero }) }
	for _, file in ipairs(t.load or {}) do table.insert(load, file) end
	return {
		side = "all", load = load,
		soldier = t.soldier or "all_inf_rifleman", assault = t.assault or "all_inf_rocketeer",
		engineer = "all_inf_engineer", sniper = t.sniper or "all_inf_sniper",
		officer = t.officer or "all_inf_officer", special = "all_inf_mercenary",
		spy = t.spy, elite = t.elite, commander = t.commander, hero = t.hero,
	}
end

local function Empire(t)
	local soldier = t.soldier or "imp_inf_rifleman"
	local engineer = t.engineer or "imp_inf_engineer"
	local load = { F("imp.lvl", IMP, { soldier, engineer, t.spy, t.commander, t.hero }) }
	for _, file in ipairs(t.load or {}) do table.insert(load, file) end
	return {
		side = "imp", load = load,
		soldier = soldier, assault = "imp_inf_rocketeer", engineer = engineer, sniper = "imp_inf_sniper",
		officer = "imp_inf_officer", special = "imp_inf_dark_trooper",
		spy = t.spy, elite = t.elite or "imp_inf_commando", commander = t.commander, hero = t.hero,
	}
end

-- Era a: BFX Clone Wars -----------------------------------------------------

local SHK_COMMANDO = { "shk.lvl", "rep_inf_commando_alt" }

BFXDT_CW = {
	coruscant = { -- 501st
		Clones{
			load = { F("rep.lvl", EP3, { "rep_inf_ep3_sniper", "rep_inf_assassin", "rep_inf_ep3_commander", "rep_hero_drallig" }), R("501.lvl", "501") },
			sniper = "rep_inf_ep3_sniper", spy = "rep_inf_assassin", elite = "rep_inf_commando",
			commander = "rep_inf_ep3_commander", hero = "rep_hero_drallig",
		},
		Droids{ special = "cis_inf_droideka", hero = "cis_hero_countdooku", kas = 1 },
	},
	mustafar = { -- shock troopers
		Clones{
			load = { F("rep.lvl", EP3, { "rep_inf_ep3_sniper", "rep_inf_ep3_recon", "rep_inf_ep3_commander", "rep_hero_anakin" }), R("shk.lvl", "shk", { "rep_inf_commando_alt" }) },
			sniper = "rep_inf_ep3_sniper", spy = "rep_inf_ep3_recon", elite = "rep_inf_commando_alt",
			commander = "rep_inf_ep3_commander", hero = "rep_hero_anakin",
		},
		Droids{ special = "cis_inf_droideka", sniper = "cis_inf_nem_sniper", hero = "cis_hero_darthmaul", kas = 1 },
	},
	dagobah = { -- 41st
		Clones{
			load = { F("rep.lvl", EP3, { "rep_inf_ep2_sniper", "rep_inf_barc", "rep_inf_ep2_commander", "rep_hero_luminara" }), R("jungle.lvl", "41e", { "rep_inf_41e_barc" }), SHK_COMMANDO },
			skin = "41e", sniper = "rep_inf_41e_sniper", spy = "rep_inf_barc", elite = "rep_inf_commando_alt",
			commander = "rep_inf_41e_commander", hero = "rep_hero_luminara",
		},
		Droids{ special = "cis_inf_airdroid", spy = "cis_inf_recon_alt", hero = "cis_hero_zam" },
	},
	kashyyyk = { -- 41st with Yoda
		Clones{
			load = { F("rep.lvl", EP3, { "rep_inf_ep2_sniper", "rep_inf_barc", "rep_inf_ep2_commander", "rep_hero_yoda" }), R("jungle.lvl", "41e", { "rep_inf_41e_barc" }) },
			skin = "41e", sniper = "rep_inf_41e_sniper", spy = "rep_inf_barc", elite = "rep_inf_commando",
			commander = "rep_inf_41e_commander", hero = "rep_hero_yoda",
		},
		Droids{ special = "cis_inf_airdroid", hero = "cis_hero_grievous", kas = 1 },
	},
	tatooine = { -- 212th, Episode II Anakin
		Clones{
			load = { F("rep.lvl", EP3, { "rep_inf_ep2_sniper", "rep_inf_covert_ops", "rep_inf_ep2_commander", "rep_hero_anakin" }), R("212.lvl", "212", { "rep_hero_ep2_anakin" }), SHK_COMMANDO },
			sniper = "rep_inf_212_sniper", spy = "rep_inf_covert_ops", elite = "rep_inf_commando_alt",
			commander = "rep_inf_212_commander", hero = "rep_hero_ep2_anakin",
		},
		Droids{ special = "cis_inf_droideka", spy = "cis_inf_recon_alt", hero = "cis_hero_darthmaul" },
	},
	mospalace = { -- 212th with Mace Windu
		Clones{
			load = { F("rep.lvl", EP3, { "rep_inf_ep2_sniper", "rep_inf_ep3_recon", "rep_inf_ep2_commander", "rep_hero_macewindu" }), R("212.lvl", "212"), SHK_COMMANDO },
			sniper = "rep_inf_212_sniper", spy = "rep_inf_ep3_recon", elite = "rep_inf_commando_alt",
			commander = "rep_inf_212_commander", hero = "rep_hero_macewindu",
		},
		Droids{ special = "cis_inf_droideka", hero = "cis_hero_darthmaul" },
	},
	utapau = { -- 212th with Obi-Wan
		Clones{
			load = { F("rep.lvl", EP3, { "rep_inf_ep2_sniper", "rep_inf_ep3_recon", "rep_inf_ep2_commander", "rep_hero_obiwan" }), R("212.lvl", "212") },
			sniper = "rep_inf_212_sniper", spy = "rep_inf_ep3_recon", elite = "rep_inf_commando",
			commander = "rep_inf_212_commander", hero = "rep_hero_obiwan",
		},
		Droids{ special = "cis_inf_airdroid", hero = "cis_hero_grievous", kas = 1 },
	},
	felucia = { -- 327th
		Clones{
			load = { F("rep.lvl", EP3, { "rep_inf_ep3_sniper", "rep_inf_barc", "rep_inf_ep3_commander", "rep_hero_aalya" }), R("327.lvl", "327"), { "jungle.lvl", "rep_inf_41e_barc" } },
			skin = "327", engineer = "rep_inf_ep3_engineer", sniper = "rep_inf_327_sniper", spy = "rep_inf_barc", elite = "rep_inf_commando",
			commander = "rep_inf_ep3_commander", hero = "rep_hero_aalya",
		},
		Droids{ special = "cis_inf_airdroid", hero = "cis_hero_ventress" },
	},
	hoth = { -- Galactic Marines
		Clones{
			load = { F("rep.lvl", EP3, { "rep_inf_ep3_sniper", "rep_inf_barc", "rep_inf_ep2_commander", "rep_hero_kiyadimundi" }), R("snow.lvl", "mar") },
			skin = "mar", sniper = "rep_inf_ep3_sniper", spy = "rep_inf_barc", elite = "rep_inf_commando",
			commander = "rep_inf_mar_commander", hero = "rep_hero_kiyadimundi",
		},
		Droids{ special = "cis_inf_droideka", hero = "cis_hero_countdooku", kas = 1 },
	},
	polis = { -- Galactic Marines with Plo Koon
		Clones{
			load = { F("rep.lvl", EP3, { "rep_inf_ep3_sniper", "rep_inf_assassin", "rep_inf_ep2_commander", "rep_hero_plokoon" }), R("snow.lvl", "mar") },
			skin = "mar", sniper = "rep_inf_ep3_sniper", spy = "rep_inf_assassin", elite = "rep_inf_commando",
			commander = "rep_inf_mar_commander", hero = "rep_hero_plokoon",
		},
		Droids{ special = "cis_inf_airdroid", hero = "cis_hero_darthmaul", kas = 1 },
	},
	episode2 = { -- Episode II clones
		Clones{
			load = { { "rep.lvl", "rep_inf_ep2_rifleman", "rep_inf_ep2_rocketeer", "rep_inf_ep2_engineer", "rep_inf_ep2_sniper", "rep_inf_ep2_officer", "rep_inf_ep2_jettrooper", "rep_inf_ep2_recon", "rep_inf_commando", "rep_inf_ep2_commander", "rep_hero_shaakti" } },
			skin = "ep2", sniper = "rep_inf_ep2_sniper", special = "rep_inf_ep2_jettrooper", spy = "rep_inf_ep2_recon", elite = "rep_inf_commando",
			commander = "rep_inf_ep2_commander", hero = "rep_hero_shaakti",
		},
		Droids{ special = "cis_inf_droideka", hero = "cis_hero_countdooku" },
	},
}

-- Era b: BFX Galactic Civil War ----------------------------------------------

BFXDT_GCW = {
	coruscant = {
		Rebels{ spy = "all_inf_recon", elite = "all_inf_commando", commander = "all_inf_commander", hero = "all_hero_ferus_olin" },
		Empire{ spy = "imp_inf_royalguard", commander = "imp_inf_commander", hero = "imp_hero_emperor" },
	},
	dagobah = {
		Rebels{ spy = "all_inf_recon_twilek", elite = "all_inf_wookiee", commander = "all_inf_commander", hero = "all_hero_obiwan" },
		Empire{ soldier = "imp_inf_rifleman_alt", spy = "imp_inf_recon", elite = "imp_inf_commando_jungle", commander = "imp_inf_commander", hero = "imp_hero_bossk",
			load = { { "jungle.lvl", "imp_inf_commando_jungle" } } },
	},
	geonosis = {
		Rebels{ spy = "all_inf_recon", elite = "all_inf_commando", commander = "all_inf_commander", hero = "all_hero_luke_jedi" },
		Empire{ soldier = "imp_inf_rifleman_alt", spy = "imp_inf_recon", commander = "imp_inf_commander_alt", hero = "imp_hero_darthvader" },
	},
	kashyyyk = {
		Rebels{ spy = "all_inf_recon_twilek", elite = "all_inf_commando", commander = "all_inf_commander", hero = "all_hero_chewbacca" },
		Empire{ soldier = "imp_inf_rifleman_alt", spy = "imp_inf_recon", elite = "imp_inf_commando_jungle", commander = "imp_inf_commander", hero = "imp_hero_bossk",
			load = { { "jungle.lvl", "imp_inf_commando_jungle" } } },
	},
	kamino = {
		Rebels{ spy = "all_inf_recon", elite = "all_inf_commando", commander = "all_inf_commander", hero = "all_hero_kyle_katarn" },
		Empire{ spy = "imp_inf_recon_alt", commander = "imp_inf_commander", hero = "imp_hero_ig88" },
	},
	tatooine = {
		Rebels{ spy = "all_inf_recon_twilek", elite = "all_inf_wookiee", commander = "all_inf_commander", hero = "all_hero_hansolo_tat" },
		Empire{ soldier = "imp_inf_rifleman_alt", spy = "imp_inf_recon", commander = "imp_inf_commander", hero = "imp_hero_bobafett" },
	},
	yavin = {
		Rebels{ soldier = "all_inf_rifleman_fleet", sniper = "all_inf_sniper_fleet", spy = "all_inf_recon", elite = "all_inf_wookiee", commander = "all_inf_commander_alt", hero = "all_hero_leia",
			load = { { "fleet.lvl", "all_inf_rifleman_fleet", "all_inf_sniper_fleet" } } },
		Empire{ spy = "imp_inf_recon", commander = "imp_inf_commander_alt", hero = "imp_hero_marek" },
	},
	endor = {
		Rebels{ spy = "all_inf_recon", elite = "all_inf_wookiee", commander = "all_inf_commander", hero = "all_hero_hansolo_tat" },
		Empire{ spy = "imp_inf_recon", elite = "imp_inf_commando_jungle", commander = "imp_inf_commander_alt", hero = "imp_hero_darthvader",
			load = { { "jungle.lvl", "imp_inf_commando_jungle" } } },
	},
	tantive = {
		Rebels{ soldier = "all_inf_rifleman_fleet", sniper = "all_inf_sniper_fleet", spy = "all_inf_recon_twilek", elite = "all_inf_commando", commander = "all_inf_commander", hero = "all_hero_leia",
			load = { { "fleet.lvl", "all_inf_rifleman_fleet", "all_inf_sniper_fleet" } } },
		Empire{ engineer = "imp_inf_engineer_alt", spy = "imp_inf_recon_alt", commander = "imp_inf_commander", hero = "imp_hero_darthvader" },
	},
	hoth = {
		Rebels{ soldier = "all_inf_rifleman_snow", assault = "all_inf_rocketeer_snow", sniper = "all_inf_sniper_snow", officer = "all_inf_officer_snow",
			spy = "all_inf_recon", elite = "all_inf_wookiee", commander = "all_inf_commander_alt", hero = "all_hero_luke_pilot",
			load = { { "snow.lvl", "all_inf_rifleman_snow", "all_inf_rocketeer_snow", "all_inf_sniper_snow", "all_inf_recon_snow", "all_inf_mercenary_snow", "all_inf_wookiee_snow", "all_inf_officer_snow",
				"imp_inf_rifleman_snow", "imp_inf_rocketeer_snow", "imp_inf_sniper_snow", "imp_inf_engineer_snow", "imp_inf_officer_snow", "imp_inf_recon_snow", "imp_inf_commando_snow" } } },
		{
			side = "imp",
			load = { { "imp.lvl", "imp_inf_dark_trooper", "imp_inf_rifleman", "imp_inf_rocketeer", "imp_inf_sniper", "imp_inf_pilot", "imp_inf_officer", "imp_inf_recon", "imp_inf_commando", "imp_inf_commander_alt", "imp_hero_darthvader" } },
			soldier = "imp_inf_rifleman_snow", assault = "imp_inf_rocketeer_snow", engineer = "imp_inf_engineer_snow",
			sniper = "imp_inf_sniper_snow", officer = "imp_inf_officer_snow", special = "imp_inf_dark_trooper",
			spy = "imp_inf_recon_snow", elite = "imp_inf_commando_snow", commander = "imp_inf_commander_alt", hero = "imp_hero_darthvader",
		},
	},
}
