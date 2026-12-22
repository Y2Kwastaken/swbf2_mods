-- Runs one mission outside the game (luajit) with only what Lua 5.0 has, and
-- stand-ins that print each call to the game, tab separated.
--   luajit sim.lua <scripts folder> <mission> <seed>
--   luajit sim.lua <scripts folder> <addon script> describe     what its Addon holds
local dir, what, seed = arg[1], arg[2], tonumber(arg[3]) or 1
local describe, write, exit, cisPlus = arg[3] == "describe", io.write, os.exit, os.getenv("SIM_CIS_PLUS") == "1"
local print, open, select, concat, loadstring = print, io.open, select, table.concat, loadstring
local tostring, type, pairs = tostring, type, pairs
local function out(name, ...)
	local t = { name }
	for i = 1, select("#", ...) do
		local v = select(i, ...)
		t[#t + 1] = type(v) == "table" and "<table>" or type(v) == "function" and "<function>" or tostring(v)
	end
	print(concat(t, "\t"))
end

-- take away what came after Lua 5.0 and put back what it had
local has51 = { "select", "package", "require", "module", "jit", "bit", "arg", "io", "os", "ffi" }
local getn = function(t) return t.n or #t end
math.mod, string.gfind, table.getn = math.fmod, string.gmatch, getn
math.fmod, math.huge, string.gmatch, string.match, string.reverse, table.maxn, table.unpack, table.pack = nil
math.random = function(n) return (seed - 1) % n + 1 end
local unpack51 = unpack
unpack = function(t) return unpack51(t, 1, getn(t)) end
debug.setmetatable("", nil)
local gsub = string.gsub
for _, name in pairs(has51) do _G[name] = nil end

local standin = { Objective = 1, ObjectiveConquest = 1, ObjectiveCTF = 1, ObjectiveOneFlagCTF = 1, ObjectiveTDM = 1, ObjectiveAssault = 1, MultiObjectiveContainer = 1 }
local function class(name)
	return { New = function(_, options)
		if type(options) ~= "table" then error(name .. ":New needs a table") end
		for k, v in pairs(options) do out(name, k, v) end
		return setmetatable({}, { __index = function(_, method)
			return function(self, ...) out(name .. ":" .. method, ...) end
		end })
	end }
end
for name in pairs(standin) do _G[name] = class(name) end
CommandPost = { New = function(_, t) out("CommandPost", t.name) return t end }

function ScriptCB_DoFile(name)
	if standin[name] then return end
	local f = open(dir .. "/" .. name .. ".lua") or error("no script " .. name)
	local s = f:read("*a") f:close()
	-- (5.0 fills "arg" in by itself)
	s = gsub(s, "(function[ %w_.:]*%([%w_, ]*%.%.%.%))", "%1 local arg = BF2HX_pack(...);")
	local chunk, err = loadstring(s, "@" .. name)
	if not chunk then error(err) end
	chunk()
end
function BF2HX_pack(...) return { n = select("#", ...), ... } end
function OnEnterRegion(f, region) out("OnEnterRegion", region) f(1, 1) return {} end
function ScriptCB_IsMissionSetupSaved() return false end
setmetatable(_G, { __index = function(_, k)
	if string.find(k, "^%u%l%w*%u") or string.find(k, "^ScriptCB_") or string.find(k, "^AI%u") then
		if describe then error(k .. " is called while the addon is being set up; do that in a mission's init()", 2) end
		return function(...) out(k, ...) return 1 end
	end
end })

function ScriptCB_IsFileExist(file) -- the file of BFX CIS Plus is there only when the mod is
	out("ScriptCB_IsFileExist", file)
	if not cisPlus and string.find(string.lower(file), "bfx_cis_plus", 1, true) then return 0 end
	return 1
end
if cisPlus then BFX_CIS_PLUS = { version = "sim" } end -- BFX CIS Plus is installed (bfxlib.CisPlus)
if describe then BF2HX_DESCRIBING = true end -- (a script that only asks what is in it does not hook the game)
ScriptCB_DoFile(what)
if describe then
	if not BF2HX_describe then error("main() does not make an Addon or a ScriptMod") end
	BF2HX_describe(function(...) write(concat({ ... }, "\31"), "\30") end)
	exit(0)
end
ScriptInit()
out("== POSTLOAD")
ScriptPostLoad()
