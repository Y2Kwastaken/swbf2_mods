-- in a match: put the player in it, say so, be every class of both teams for a moment, and go back to the menus
local PERIOD = 0.25
local t, begun, shown, human = 0, false, false, nil
local team, class, tries = 1, 0, 0

-- every class without points, and their names (the numbers of the classes are the order they were given to the team)
local names = { {}, {} }
for _, give in ipairs({ "AddUnitClass", "SetHeroClass" }) do
	local real = _G[give]
	_G[give] = function(team, class, a, b)
		if names[team] then
			table.insert(names[team], class)
			SetClassProperty(class, "PointsToUnlock", 0)
		end
		return real(team, class, a, b and 32) -- (no limit: bots that wait for their turn hold a class too)
	end
end

-- the place of a bot, which dies: a full team has no room for the player, and a class has a limit too (so one of that class, if there is)
local function placeOf(team, wanted)
	local size = GetTeamSize(team)
	local first = math.random(0, size)
	for i = 0, size - 1 do
		local member = GetTeamMember(team, i)
		local unit = member and member ~= human and GetCharacterUnit(member)
		if unit and GetEntityClass(unit) == wanted then
			local place = GetEntityMatrix(unit)
			KillObject(unit)
			return place
		end
	end
	for i = 0, size - 1 do
		local member = GetTeamMember(team, math.mod(first + i, size))
		local unit = member and member ~= human and GetCharacterUnit(member)
		if unit then
			local place = GetEntityMatrix(unit)
			KillObject(unit)
			return place
		end
	end
end

-- true when the player is that class now. The game refuses now and then (the place, or the choice is not there yet): ask again
local function spawn(team, class)
	local unit = GetCharacterUnit(human)
	if unit then KillObject(unit) end
	local name = names[team][class + 1]
	local wanted = FindEntityClass(name)
	local place = placeOf(team, wanted)
	if not place then return end
	SelectCharacterTeam(human, team)
	SelectCharacterClass(human, class)
	SpawnCharacter(human, place)
	unit = GetCharacterUnit(human)
	if not unit or GetEntityClass(unit) ~= wanted then return end
	local health, max = GetObjectHealth(unit)
	print("LAB: team " .. team .. " " .. name .. " health " .. tostring(max or health))
	return true
end

local function tick()
	t = t + PERIOD
	if not human and t >= 1 then
		for i = 0, 63 do
			local ok, is = pcall(IsCharacterHuman, i)
			if ok and is then human = i end
		end
	end
	if not human then return end
	if not shown then
		SetReinforcementCount(1, 900)
		SetReinforcementCount(2, 900)
		if not spawn(1, 0) and t < 12 then return end
		shown = true
		print("LAB: shown")
		t = 0
	elseif t > 4 and team < 3 then
		if not names[team][class + 1] then
			team, class = team + 1, 0
			return
		end
		tries = tries + 1
		if not spawn(team, class) then
			if tries < 12 then return end
			print("LAB: no " .. names[team][class + 1] .. " on team " .. team)
		end
		class, tries = class + 1, 0
	elseif team == 3 then
		team = 4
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
