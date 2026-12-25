-- lab walk: the bots stop thinking and feel out where a soldier can go (dll/walk.c). walk.go puts CONFIG in front: { size = 1.2, most = 60000, from = { { x, y, z }, ... } }
local PERIOD = 0.1
local t, begun, joined, state = 0, false, false, "start"

local posts, home = {}
if CommandPost then -- (the mission's script has been read by now, but its ScriptPostLoad comes later)
	local new = CommandPost.New
	CommandPost.New = function(self, post)
		if type(post) == "table" and type(post.name) == "string" then table.insert(posts, post.name) end
		return new(self, post)
	end
end

-- (as many walkers as the game has room for)
local function more(real)
	return function(teams)
		for _, side in pairs(teams) do
			if type(side) == "table" and side.team and side.units then side.units = 32 end
		end
		return real(teams)
	end
end
local add = AddUnitClass
AddUnitClass = function(team, class, a, b) return add(team, class, a, b and 32) end

local function start()
	local n = 0
	if not joined then -- (no bot comes before the player has a side)
		for i = 0, 63 do
			local ok, is = pcall(IsCharacterHuman, i)
			if ok and is then SelectCharacterTeam(i, 1) joined = true end
		end
		return
	end
	for team = 1, 2 do
		SetReinforcementCount(team, 30000)
		for i = 0, GetTeamSize(team) - 1 do
			local member = GetTeamMember(team, i)
			local unit = member and GetCharacterUnit(member)
			if unit then
				local x, y, z = GetWorldPosition(unit)
				lab_seed(x, y, z, 1)
				n = n + 1
				home = home or GetEntityMatrix(unit)
			end
		end
	end
	if n < 8 and t < 20 or n == 0 then return end
	-- (nobody takes a post: a team without one gets no more soldiers)
	MissionVictory = function() end
	MissionDefeat = MissionVictory
	for number, post in ipairs(posts) do
		SetProperty(post, "CaptureTime", 1000000)
		SetProperty(post, "NeutralizeTime", 1000000)
		local x, y, z = GetWorldPosition(post)
		if x then
			print(string.format("LAB: post %s: %.1f,%.1f,%.1f", post, x, y, z))
			for _, d in ipairs({ { 0, 3 }, { 3, 0 }, { 0, -3 }, { -3, 0 } }) do lab_seed(x + d[1], y + 0.5, z + d[2], 2) end
		end
	end
	for _, p in ipairs(CONFIG.from) do lab_seed(p[1], p[2], p[3], 1) end
	lab_walk(CONFIG.size, CONFIG.most)
	return true
end

-- whoever fell off the map comes back
local function again()
	for team = 1, 2 do
		for i = 0, GetTeamSize(team) - 1 do
			local member = GetTeamMember(team, i)
			if member and not IsCharacterHuman(member) and not GetCharacterUnit(member) then
				SelectCharacterClass(member, 0)
				SpawnCharacter(member, home)
			end
		end
	end
end

local function tick()
	t = t + PERIOD
	if state == "walks" then again() end
	if state == "start" and t > 2 and start() then
		print("LAB: shown")
		state = "walks"
	elseif state == "start" and t > 30 then
		state = "over"
		print("LAB: error: no soldier spawns. Is the build complete?")
		print("LAB: done")
		ScriptCB_QuitToShell()
	elseif state == "walks" and not lab_busy() then
		state = "over"
		print("LAB: done")
		ScriptCB_QuitToShell()
	end
end

setmetatable(_G, { __newindex = function(g, k, v)
	if k == "SetupTeams" and v then v = more(v) end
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
