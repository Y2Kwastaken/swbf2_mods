-- bf2 lab sim: a match of bots alone, and what every class did in it. sim.go puts CONFIG in front.
-- Lines for sim.go: "LAB: sim <kind> <n> <key>", all of them again each minute, so a match that ends early still says something.
local PERIOD = 0.25
local t, begun, over, human, said = 0, false, false, nil, 0
local class, last, was, ptr, hit, used = {}, {}, {}, {}, {}, {}
local names, known, count = {}, {}, {}
local lineup, chosen = { {}, {} }, {} -- the classes in the order of their numbers; the bots that always play one
local function add(kind, key, n)
	key = kind .. "\t" .. key
	count[key] = (count[key] or 0) + n
end

for _, give in ipairs({ "AddUnitClass", "SetHeroClass" }) do
	local real = _G[give]
	_G[give] = function(team, c, a, b)
		local s = CONFIG.swap[c]
		if s then
			c = s[1]
			if s[2] then a = 0 b = s[2] end
		end
		if CONFIG.count[c] then a = CONFIG.count[c] b = math.max(b or 0, a) end
		if lineup[team] then table.insert(lineup[team], c) end
		if not known[c] then known[c] = true table.insert(names, c) end
		return real(team, c, a, b)
	end
end

local function health(o)
	local h, s
	if GetObjectHealth then h = GetObjectHealth(o) end
	if GetObjectShield then s = GetObjectShield(o) end
	return (h or 0) + (s or 0)
end

local function who(m)
	return m and class[m] and (class[m][1] .. " " .. class[m][2]) or "? ?"
end

local function look()
	for _, n in ipairs(names) do if not ptr[n] then ptr[n] = FindEntityClass(n) end end
	local at = { {}, {} }
	for team = 1, 2 do
		for i = 0, GetTeamSize(team) - 1 do
			local m = GetTeamMember(team, i)
			local u = m and GetCharacterUnit(m)
			if u then
				local c = GetEntityClass(u)
				if not class[m] or class[m][3] ~= u then
					class[m] = nil
					for _, n in ipairs(names) do if ptr[n] == c then class[m] = { team, n, u } add("lives", team .. " " .. n, 1) end end
					if not class[m] then add("alive", team .. " (unknown)", PERIOD) end
				end
				last[u] = health(u)
				local x, y, z = GetWorldPosition(u)
				if class[m] and y then
					local k, w = who(m), was[m]
					add("alive", k, PERIOD)
					if w and w[1] == u then
						local up = (y - w[2]) / PERIOD > 4
						if up and not w[3] then add("jumps", k, 1) end
						local way = math.sqrt((x - w[4]) ^ 2 + (z - w[5]) ^ 2)
						if way < 25 then add("way", k, way) end
						was[m] = { u, y, up, x, z }
					else
						was[m] = { u, y, false, x, z }
					end
					table.insert(at[team], { x, y, z, k })
				end
			end
		end
	end
	for team = 1, 2 do
		for _, a in ipairs(at[team]) do
			local d = 1e9
			for _, b in ipairs(at[3 - team]) do
				local q = (a[1] - b[1]) ^ 2 + (a[2] - b[2]) ^ 2 + (a[3] - b[3]) ^ 2
				if q < d then d = q end
			end
			if d < 7 * 7 then add("near7", a[4], PERIOD) end
			if d < 25 * 25 then add("near25", a[4], PERIOD) end
			if d < 48 * 48 then add("near48", a[4], PERIOD) end
		end
	end
end

-- Bots never choose their team's hero, so some are made to: whenever one of them is out of the match, it comes back as that class beside a friend.
local function spawn()
	for team = 1, 2 do
		for number, c in ipairs(lineup[team]) do
			local free = CONFIG.spawn[c] or 0
			if free > 0 and ptr[c] then
				for i = 0, GetTeamSize(team) - 1 do
					local m = GetTeamMember(team, i)
					if m and m ~= human and free > 0 and (chosen[m] or c) == c then
						chosen[m] = c
						free = free - 1
						if not GetCharacterUnit(m) then
							local size = GetTeamSize(team)
							local friend = GetTeamMember(team, math.random(0, size - 1))
							local beside = friend and GetCharacterUnit(friend)
							if beside then
								SelectCharacterClass(m, number - 1)
								SpawnCharacter(m, GetEntityMatrix(beside))
							end
						end
					end
				end
			end
		end
	end
end

local function say()
	for key, n in pairs(count) do print("LAB: sim " .. n .. "\t" .. key) end
	for team = 1, 2 do print("LAB: sim " .. GetReinforcementCount(team) .. "\ttickets\t" .. team) end
	print("LAB: sim " .. t .. "\ttime\tmatch")
end

local function begin()
	print("LAB: shown")
	t = 0
	for team = 1, 2 do SetReinforcementCount(team, 30000) end
	SelectCharacterTeam(human, CONFIG.player)
	-- (the damage is what is missing since the last look, or since the last hit)
	OnObjectDamage(function(o, by)
		local k = who(by)
		if k == "? ?" then return end
		local now, gun = health(o), tostring(GetObjectLastHitWeaponClass(o))
		local lost = last[o] and last[o] - now or 0
		last[o] = now
		hit[o] = { k, gun }
		add("hits", k .. " " .. gun, 1)
		-- (a burst or a cloud of poison is one use; one that hits nobody does not count)
		local u = by .. gun
		if not used[u] or t - used[u] > 3 then add("uses", k .. " " .. gun, 1) end
		used[u] = t
		if lost > 0 then add("damage", k .. " " .. gun, lost) end
	end)
	OnCharacterDeath(function(v, by)
		-- (the unit is gone by now, but not what hit it last)
		local h = class[v] and hit[class[v][3]]
		local gun = h and h[1] == who(by) and h[2] or "?"
		add("deaths", who(v), 1)
		if by and class[by] and class[v] and class[by][1] ~= class[v][1] then
			add("kills", who(by) .. " " .. gun, 1)
			add("against", who(by) .. " " .. class[v][2], 1)
		else
			add("own", who(v) .. " " .. gun, 1)
		end
	end)
end

local function tick()
	t = t + PERIOD
	if over then return end
	if not human then
		for i = 0, 63 do
			local ok, is = pcall(IsCharacterHuman, i)
			if ok and is then human = i end
		end
		if human then begin() end
		return
	end
	look()
	spawn()
	if t - said >= 60 or t >= CONFIG.length then said = t say() end
	if t >= CONFIG.length then
		over = true
		print("LAB: done")
		ScriptCB_QuitToShell()
	end
end

setmetatable(_G, { __newindex = function(g, k, v)
	if k == "ifs_sideselect_fnEnter" then
		local enter = v
		v = function(this, b)
			if not begun then
				begun = true
				for name, props in pairs(CONFIG.set) do
					for prop, value in pairs(props) do SetClassProperty(name, prop, value) end
				end
				for _, w in ipairs(CONFIG.weapon) do -- (each line starts again at its WEAPONSECTION, so the order counts)
					SetClassProperty(w[1], "WEAPONSECTION", w[2])
					SetClassProperty(w[1], "WeaponName", w[3])
					SetClassProperty(w[1], "WeaponAmmo", w[4])
				end
				if CONFIG.posts then -- the other side starts where this one did
					for i = 1, 20 do
						for _, p in ipairs({ "cp" .. i, "CP" .. i }) do
							local ok, team = pcall(GetObjectTeam, p)
							if ok and (team == 1 or team == 2) then SetProperty(p, "Team", 3 - team) break end
						end
					end
				end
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
