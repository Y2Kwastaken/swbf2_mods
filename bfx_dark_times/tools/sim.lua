-- Runs one mission (or addme.lua) with stand-ins for the game's functions and
-- prints every call, one per line, tab separated. Used by check.py (luajit).
local dir, what, sky = arg[1], arg[2], tonumber(arg[3] or "1")
local function out(name, ...)
	local t = { name }
	for i = 1, select("#", ...) do
		local v = select(i, ...)
		t[#t + 1] = type(v) == "table" and "<table>" or type(v) == "function" and "<function>" or tostring(v)
	end
	print(table.concat(t, "\t"))
end
local real = { math = { random = function(n) return (sky - 1) % n + 1 end } }
setmetatable(real.math, { __index = math })
math = real.math
table.getn = function(t) return #t end
local function load(name) -- (the game finds scripts whatever their case)
	local p = io.popen('ls "' .. dir .. '"')
	for f in p:lines() do
		if f:lower() == name:lower() .. ".lua" then p:close() return dofile(dir .. "/" .. f) end
	end
	error("no script " .. name)
end
local lua = {}
for k in pairs(_G) do lua[k] = true end
function ScriptCB_DoFile(name)
	if name == "ObjectiveConquest" then return end
	load(name)
end
function ScriptCB_IsMissionSetupSaved() return false end
CommandPost = { New = function(_, t) out("CommandPost", t.name) return t end }
ObjectiveConquest = { New = function(_, t)
	assert(t.teamATT == 1 and t.teamDEF == 2)
	return { AddCommandPost = function(_, c) assert(c.name) end, Start = function() out("Start") end }
end }
function OnEnterRegion(f, name) assert(type(f) == "function") out("OnEnterRegion", name) f(nil, 0) return {} end
setmetatable(_G, { __index = function(_, k)
	if type(k) == "string" and k:match("^[A-Z]") and k ~= "BFXDT_MAPS" and not k:match("^cp") then
		return function(...) out(k, ...) return 1 end
	end
end })
if what == "addme" then
	sp_missionselect_listbox_contents, mp_missionselect_listbox_contents = {}, {}
	for _, m in ipairs{ "SJC", "TIS", "KSC", "KTV", "RXC", "IMD", "FES", "NSD", "TIB", "ST7", "DFL", "MCA", "CCR" } do
		local e = { mapluafile = m .. "%s_%s", era_1 = 1 }
		table.insert(sp_missionselect_listbox_contents, e) table.insert(mp_missionselect_listbox_contents, e)
	end
	dofile(dir .. "/addme.lua")
	for _, e in ipairs(mp_missionselect_listbox_contents) do assert(e.era_a and e.era_b and e.mode_con_a and e.mode_con_b) end
	return
end
load(what)
ScriptInit()
out("== POSTLOAD")
ScriptPostLoad()
