-- in a match: say when the team page is there, and go back to the menus 5 seconds later
local t, shown = 0, false
setmetatable(_G, { __newindex = function(g, k, v)
	if k == "ifs_sideselect_fnEnter" then
		local enter = v
		v = function(this, b)
			if not shown then
				shown = true
				print("LAB: shown")
				local update = this.Update
				this.Update = function(self, dt)
					update(self, dt)
					t = t + dt
					if t > 5 and t < 900 then
						t = 1000
						ScriptCB_QuitToShell()
					end
				end
			end
			return enter(this, b)
		end
	end
	rawset(g, k, v)
end })
