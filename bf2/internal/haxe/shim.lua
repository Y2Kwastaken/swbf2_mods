-- What Haxe's Lua code expects and Lua 5.0 does not have. Loaded before it.
-- Only adds things: nothing the game's own scripts use is replaced.
if not package then package = { loaded = {} } end
math.fmod = math.fmod or math.mod
math.huge = math.huge or 1 / 0
string.gmatch = string.gmatch or string.gfind

if not string.match then
	function string.match(s, pattern, from)
		local found = { string.find(s, pattern, from) }
		if not found[1] then return nil end
		if table.getn(found) < 3 then return string.sub(s, found[1], found[2]) end
		table.remove(found, 1)
		table.remove(found, 1)
		return unpack(found)
	end
end

if not string.reverse then
	function string.reverse(s)
		local r = ""
		for i = string.len(s), 1, -1 do r = r .. string.sub(s, i, i) end
		return r
	end
end

if not select then
	function select(n, ...)
		if n == "#" then return arg.n end
		local rest = { n = math.max(arg.n - n + 1, 0) }
		for i = n, arg.n do rest[i - n + 1] = arg[i] end
		return unpack(rest)
	end
end

if not table.unpack then
	function table.unpack(t, from, to)
		from = from or 1
		to = to or table.getn(t)
		local list = { n = math.max(to - from + 1, 0) }
		for i = from, to do list[i - from + 1] = t[i] end
		return unpack(list)
	end
end

function BF2HX_len(x)
	if type(x) == "string" then return string.len(x) end
	return table.getn(x)
end

-- Haxe arrays start at 0 and objects carry a list of their fields; the game's
-- functions and scripts want plain Lua tables.
function BF2HX_list(a)
	local list = { n = a.length }
	for i = 0, a.length - 1 do list[i + 1] = a[i] end
	return list
end

function BF2HX_plain(o)
	local t = {}
	for k, v in pairs(o) do
		if k ~= "__fields__" then t[k] = v end
	end
	return t
end
