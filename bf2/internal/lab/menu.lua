-- in the menus: start the mission as soon as the first page is there
local n, go = 0, false
local add = AddIFScreen
AddIFScreen = function(screen, name, a, b, c)
	if screen.Update then
		local update = screen.Update
		screen.Update = function(this, dt)
			update(this, dt)
			n = n + 1
			if n > 15 and not go then
				go = true
				print("LAB: starting MISSION")
				ScriptCB_SetMissionNames("MISSION", nil)
				ScriptCB_SetTeamNames("common.sides.rep.name", "common.sides.cis.name")
				ScriptCB_EnterMission()
			end
		end
	end
	return add(screen, name, a, b, c)
end
