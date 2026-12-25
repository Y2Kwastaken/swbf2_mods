-- lab try and drill: the player is one unit after another and does its steps. try.go puts CONFIG in front:
-- CONFIG = { units = { { "class", "steps for lab_do" }, ... }, bots = false, safe = true, before = "steps before the first" }
-- The helper dll (dll/player.c) gives lab_do and lab_busy.
local PERIOD = 0.1
local t, begun, human, place, at, state, tries = 0, false, nil, {}, 0, "start", 0
local names, todo, stood = { {}, {} }, {}, 0
local dummy -- the unit that stands still and is shot at
local falls -- how often the unit was gone before it began
local victim -- and the character that it is

for _, give in ipairs({ "AddUnitClass", "SetHeroClass" }) do
	local real = _G[give]
	_G[give] = function(team, class, a, b)
		if names[team] then
			table.insert(names[team], class)
			SetClassProperty(class, "PointsToUnlock", 0)
		end
		return real(team, class, a, b and 32)
	end
end

local function bots(f)
	for team = 1, 2 do
		for i = 0, GetTeamSize(team) - 1 do
			local member = GetTeamMember(team, i)
			local unit = member and member ~= human and GetCharacterUnit(member)
			if unit then f(team, unit) end
		end
	end
end

-- lab map: the camera at every command post, then at the views that were asked for. Each view is photographed twice from the same spot, then
-- from 1, 2 and 3 mm further back, and once more from the first: what changes only in between flickers.
local posts = {}
if CommandPost then -- (the mission's script has been read by now, but its ScriptPostLoad comes later)
	local new = CommandPost.New
	CommandPost.New = function(self, post)
		if type(post) == "table" and type(post.name) == "string" then table.insert(posts, post.name) end
		return new(self, post)
	end
end
local function tour()
	local views = {}
	local function view(name, x, y, z, a, b, c) table.insert(views, { name, x, y, z, a, b, c }) end
	for _, post in ipairs(CONFIG.views[1] and {} or posts) do
		local x, y, z = GetWorldPosition(post)
		if x then
			for n, d in ipairs({ { 0, 1 }, { 1, 0 }, { 0, -1 }, { -1, 0 } }) do
				local dx, dz = d[1], d[2]
				view(post .. " " .. n, x + 3 * dx, y + 2, z + 3 * dz, x + 25 * dx, y + 0.5, z + 25 * dz) -- (its light is behind the camera)
			end
			view(post .. " above", x - 25, y + 22, z - 25, x, y, z)
		end
	end
	for n, v in ipairs(CONFIG.views) do view("view " .. n, unpack(v)) end
	local steps = {}
	for _, v in ipairs(views) do
		local name, x, y, z, a, b, c = unpack(v)
		print(string.format("LAB: view %s: %.1f,%.1f,%.1f,%.1f,%.1f,%.1f", name, x, y, z, a, b, c))
		local dx, dy, dz = x - a, y - b, z - c
		local far = math.sqrt(dx * dx + dy * dy + dz * dz)
		if CONFIG.hold > 0 then -- (how long do its pictures take? the first half second loads textures)
			table.insert(steps, string.format("K %f %f %f %f %f %f", x, y, z, a, b, c))
			table.insert(steps, "H 500")
			table.insert(steps, "H " .. CONFIG.hold)
		end
		for n = CONFIG.hold > 0 and 5 or -1, 4 do
			local s = CONFIG.by * math.mod(math.max(n, 0), 4) / far
			table.insert(steps, string.format("K %f %f %f %f %f %f", x + dx * s, y + dy * s, z + dz * s, a, b, c))
			if n == -1 then table.insert(steps, "H 200") end
			table.insert(steps, "P")
		end
	end
	return table.concat(steps, ";")
end

local function start()
	SetReinforcementCount(1, 9000)
	SetReinforcementCount(2, 9000)
	-- (where the first bot of a team stands is a good place: on the ground, and its own side's)
	bots(function(team, unit) place[team] = place[team] or GetEntityMatrix(unit) end)
	if not place[1] or not place[2] then return end
	if CONFIG.at then
		local turn, x, y, z = unpack(CONFIG.at)
		place[1] = CreateMatrix(turn, 0, 1, 0, x, y, z)
		place[2] = place[1]
	end
	if not CONFIG.bots then
		AllowAISpawn(1, false)
		AllowAISpawn(2, false)
		bots(function(_, unit) KillObject(unit) end)
	end
	for _, u in ipairs(CONFIG.units) do
		local found
		for team = 1, 2 do
			for n, class in ipairs(names[team]) do
				if (u[1] == class or u[1] == "all") and not (found and u[1] == class) then
					found = true
					table.insert(todo, { team, n - 1, class, u[2] })
				end
			end
		end
		if not found and u[1] ~= "all" then print("LAB: no unit " .. u[1] .. ". There are: " .. table.concat(names[1], " ") .. " " .. table.concat(names[2], " ")) end
	end
	-- (each copy of the game has its share)
	local mine = {}
	for n, u in ipairs(todo) do
		if math.mod(n - 1, CONFIG.shares) == CONFIG.share then table.insert(mine, u) end
	end
	todo = mine
	return true
end

local function spawn(u)
	local unit = GetCharacterUnit(human)
	if unit then KillObject(unit) end
	SelectCharacterTeam(human, u[1])
	SelectCharacterClass(human, u[2])
	SpawnCharacter(human, place[u[1]])
	unit = GetCharacterUnit(human)
	return unit and GetEntityClass(unit) == FindEntityClass(u[3])
end

local function hit(object, by)
	if dummy and GetCharacterUnit(victim) == dummy and object == GetEntityPtr(dummy) then lab_hit(tostring(GetObjectLastHitWeaponClass(object))) end
end

-- keeps the dummy so far in front of where the player began
local function target(far)
	-- (some weapons make their victim vanish, such as Battlefront Extreme's disruptor: what is left of it in here is an address that crashes the game)
	if dummy and GetCharacterUnit(victim) ~= dummy then dummy = nil end
	if far <= 0 then
		if dummy then KillObject(dummy) end
		dummy = nil
		return
	end
	local team = todo[at][1]
	local where = CreateMatrix(0, 0, 1, 0, 0, 0.1, far, place[team])
	if not dummy then
		AllowAISpawn(3 - team, true)
		for i = 0, GetTeamSize(3 - team) - 1 do
			local bot = GetTeamMember(3 - team, i)
			if bot and bot ~= human and not dummy then
				lab_target(bot)
				SelectCharacterClass(bot, 0)
				SpawnCharacter(bot, where)
				dummy, victim = GetCharacterUnit(bot), bot
			end
		end
		if not CONFIG.bots then AllowAISpawn(3 - team, false) end
		if not dummy then return end
		SetProperty(dummy, "MaxHealth", 1000000)
		SetProperty(dummy, "CurHealth", 1000000)
		lab_hit("")
	end
	SetEntityMatrix(dummy, where)
end

local function tick()
	t = t + PERIOD
	if state == "start" then
		for i = 0, 63 do
			local ok, is = pcall(IsCharacterHuman, i)
			if ok and is then human = i end
		end
		if human and t > 1 and start() then
			print("LAB: shown")
			OnObjectDamage(hit)
			state, t = "next", 0
		elseif t > 30 then
			state = "over"
			print("LAB: error: no soldier spawns. Is the build complete?")
			print("LAB: done")
			ScriptCB_QuitToShell()
		end
	elseif state == "next" and t > 0.3 then
		local u = todo[at + 1]
		if not u then
			state = "over"
			print("LAB: done")
			ScriptCB_QuitToShell()
		elseif spawn(u) then
			at, tries, state, t = at + 1, 0, "stands", 0
		else
			tries, t = tries + 1, 0
			if tries > 20 then
				print("LAB: refused " .. u[3])
				at, tries = at + 1, 0
			end
		end
	elseif state == "stands" and not GetCharacterUnit(human) then
		-- (it fell off the map where a bot had been, or was shot: again, beside another one)
		state, t, falls = "next", 0, (falls or 0) + 1
		if falls < 10 then
			at = at - 1
		else
			falls = 0
			print("LAB: refused " .. todo[at][3])
		end
	elseif state == "stands" and t > 0.5 and not CONFIG.ready then
		CONFIG.ready, t = true, 0
		lab_do(human, CONFIG.before)
	elseif state == "stands" and t > 0.5 and not lab_busy() then
		local u = todo[at]
		local _, y = GetWorldPosition(GetCharacterUnit(human))
		stood = y
		falls = 0
		print("LAB: unit " .. u[1] .. " " .. u[3])
		lab_do(human, CONFIG.views and tour() or u[4])
		state = "busy"
	elseif state == "busy" and lab_busy() then
		target(lab_busy())
		local unit = CONFIG.safe and GetCharacterUnit(human)
		if unit then
			SetProperty(unit, "MaxHealth", 1e+37)
			SetProperty(unit, "CurHealth", 1e+37)
			local _, y = GetWorldPosition(unit)
			if y < stood - 12 then
				print("LAB: fell")
				SetEntityMatrix(unit, place[todo[at][1]]) -- (over the edge of the map)
			end
		end
	elseif state == "busy" then
		target(0)
		state, t = "next", 0
	end
end

setmetatable(_G, { __newindex = function(g, k, v)
	if k == "ifs_sideselect_fnEnter" then
		local enter = v
		v = function(this, b)
			if not begun then
				begun = true
				CreateTimer("lab")
				OnTimerElapse(function()
					local ok, problem = pcall(tick)
					if not ok then print("LAB: error: " .. tostring(problem)) end
					SetTimerValue("lab", PERIOD)
					StartTimer("lab")
				end, "lab")
				SetTimerValue("lab", PERIOD)
				StartTimer("lab")
			end
			return enter(this, b)
		end
	end
	rawset(g, k, v)
end })
