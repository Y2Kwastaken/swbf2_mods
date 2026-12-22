-- Plays matches against a script that runs in every match (a ScriptMod), outside the game (luajit),
-- with only what Lua 5.0 has and stand-ins that write down each call, tab separated.
--   luajit sim_match.lua <script.lua>[+<script.lua>...] <match> [<match> ...]
-- A match is what a mission reads, as ReadDataFile does: "path|layer,layer;path|layer". After that
-- the first team gets two unit classes. The real game's order: "ingame.lvl", sides, then AddUnitClass.
-- Each match is printed after a line "== <number>". All matches run in one Lua state, as a session would.
local path = arg[1]
local matches = {}
for i = 2, #arg do matches[#matches + 1] = arg[i] end
local write, exit = io.write, os.exit
local open, select, loadstring, type, pairs, gsub, concat, error, tostring = io.open, select, loadstring, type, pairs, string.gsub, table.concat, error, tostring
local find, sub = string.find, string.sub

-- take away what came after Lua 5.0 and put back what it had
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
function SetMemoryPoolSize(...) note("SetMemoryPoolSize", ...) end
function BF2HX_pack(...) return { n = select("#", ...), ... } end

local function split(s, sep)
	local out, from = {}, 1
	while true do
		local a = find(s, sep, from, true)
		if not a then out[#out + 1] = sub(s, from) return out end
		out[#out + 1] = sub(s, from, a - 1)
		from = a + 1
	end
end

-- (several scripts are several mods in one match, in the order the game runs them)
for _, one in ipairs(split(path, "+")) do
	local f = open(one) or error("no script " .. one)
	local source = f:read("*a") f:close()
	-- (5.0 fills "arg" in by itself)
	source = gsub(source, "(function[ %w_.:]*%([%w_, ]*%.%.%.%))", "%1 local arg = BF2HX_pack(...);")
	local chunk, err = loadstring(source, "@script")
	if not chunk then error(err) end
	chunk()
end

for n, spec in ipairs(matches) do
	write("== ", n, "\n")
	ReadDataFile("ingame.lvl")
	SetMemoryPoolSize("Combo::State", 200) -- (as most of BFX's missions)
	if spec ~= "" then
		for _, read in ipairs(split(spec, ";")) do
			local file, layers = unpack51(split(read, "|"))
			local args = { file }
			if layers and layers ~= "" then for _, l in ipairs(split(layers, ",")) do args[#args + 1] = l end end
			ReadDataFile(unpack51(args))
		end
	end
	AddUnitClass(1, "first_class", 9, 20)
	AddUnitClass(2, "second_class", 1, 4)
end
