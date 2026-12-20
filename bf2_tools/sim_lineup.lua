-- Plays one mission's start against a script that runs in every match (a ScriptMod with lineups), outside the game
-- (luajit), with only what Lua 5.0 has and stand-ins that write down each call, tab separated.
--   luajit sim_lineup.lua <script.lua> <sound bank> [<sniper class> [<recon class>]]
-- The real game's order: "ingame.lvl", the planet's sound bank, the sides, ScriptCB_DoFile("setup_teams") (which
-- defines SetupTeams), SetupTeams with a CIS team that has a Pilot Droid for an engineer, three more rows and the hero.
-- One mission for each run, because the game makes a new Lua state for each match.
local path, bank = arg[1], arg[2]
local sniper, recon = arg[3] or "cis_inf_sniper", arg[4] or "cis_inf_recon"
local write, exit = io.write, os.exit
local open, select, loadstring, type, pairs, gsub, concat, error, tostring = io.open, select, loadstring, type, pairs, string.gsub, table.concat, error, tostring

local getn = function(t) return t.n or #t end
math.mod, string.gfind, table.getn = math.fmod, string.gmatch, getn
math.fmod, math.huge, string.gmatch, string.match, string.reverse, table.maxn, table.unpack, table.pack = nil
local unpack51 = unpack
unpack = function(t) return unpack51(t, 1, getn(t)) end
debug.setmetatable("", nil)
for _, name in pairs({ "select", "package", "require", "module", "jit", "bit", "arg", "io", "os", "ffi" }) do _G[name] = nil end

local function note(...)
	local t = {}
	for i = 1, select("#", ...) do t[#t + 1] = tostring((select(i, ...))) end
	write(concat(t, "\t"), "\n")
end
function print(...) note("print", ...) end
function ScriptCB_IsFileExist() return 1 end
function ReadDataFile(...) note("ReadDataFile", ...) end
function SetClassProperty(...) note("SetClassProperty", ...) end
function AddUnitClass(...) note("AddUnitClass", ...) end
function SetHeroClass(...) note("SetHeroClass", ...) end
function BF2HX_pack(...) return { n = select("#", ...), ... } end
function ScriptCB_DoFile(name)
	note("ScriptCB_DoFile", name)
	if name == "setup_teams" then
		function SetupTeams(teams)
			for faction, t in pairs(teams) do
				local slots = {}
				for _, slot in pairs({ "soldier", "assault", "engineer", "sniper", "officer", "special" }) do
					slots[#slots + 1] = slot .. "=" .. t[slot][1]
				end
				note("SetupTeams", faction, "team=" .. t.team, concat(slots, " "))
			end
		end
	end
end

local f = open(path) or error("no script " .. path)
local source = f:read("*a") f:close()
source = gsub(source, "(function[ %w_.:]*%([%w_, ]*%.%.%.%))", "%1 local arg = BF2HX_pack(...);")
local chunk, err = loadstring(source, "@script")
if not chunk then error(err) end
chunk()

ReadDataFile("ingame.lvl")
if string.sub(bank, 1, 5) == "load:" then -- an addon's map, with the sounds of one of the game's
	ReadDataFile("dc:Load\\" .. string.upper(string.sub(bank, 6)) .. ".lvl")
	bank = "cor1cw"
end
ReadDataFile("dc:sound\\bfx.lvl;" .. bank)
ReadDataFile("SIDE\\BFX\\cis.lvl", "cis_inf_rifleman", "cis_inf_rocketeer", "cis_inf_pilot", sniper, "cis_inf_officer", "cis_inf_droideka", recon, "cis_inf_magnaguard", "cis_inf_commander")
ScriptCB_DoFile("setup_teams")
local function t(team, a, b, c, d, e, g)
	return { team = team, soldier = { a, 20, 40 }, assault = { b, 2, 5 }, engineer = { c, 2, 5 }, sniper = { d, 2, 5 }, officer = { e, 2, 4 }, special = { g, 2, 4 } }
end
SetupTeams({
	rep = t(1, "rep_inf_ep3_rifleman", "rep_inf_ep3_rocketeer", "rep_inf_ep3_engineer", "rep_inf_ep3_sniper", "rep_inf_ep3_officer", "rep_inf_ep3_jettrooper"),
	cis = t(2, "cis_inf_rifleman", "cis_inf_rocketeer", "cis_inf_pilot", sniper, "cis_inf_officer", "cis_inf_droideka"),
})
AddUnitClass(2, recon, 1, 2)
AddUnitClass(2, "cis_inf_magnaguard", 1, 2)
AddUnitClass(2, "cis_inf_commander", 0, 1)
SetHeroClass(2, "cis_hero_countdooku")
