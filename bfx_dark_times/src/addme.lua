-- BFX for Dark Times: adds the two BFX eras to the Dark Times II maps that are
-- already in the mission lists. Runs after addon\BDT's own addme (the game goes
-- through the addon folders by name).

local MAPS = { "SJC", "TIS", "KSC", "KTV", "RXC", "IMD", "FES", "NSD", "TIB", "ST7", "DFL", "MCA", "CCR" }

local function AddEras(list, map)
	local found = nil
	for _, entry in ipairs(list) do
		if entry.mapluafile == map .. "%s_%s" then
			entry.era_a = 1
			entry.era_b = 1
			entry.mode_con_a = 1
			entry.mode_con_b = 1
			found = 1
		end
	end
	return found
end

local added = 0
for _, map in ipairs(MAPS) do
	-- (both lists usually hold the same table; doing it twice is harmless)
	local sp = AddEras(sp_missionselect_listbox_contents, map)
	local mp = AddEras(mp_missionselect_listbox_contents, map)
	if sp or mp then
		AddDownloadableContent(map, map .. "a_con", 4)
		AddDownloadableContent(map, map .. "b_con", 4)
		added = added + 1
	end
end
print("bfx_dark_times: BFX eras added to " .. added .. " of " .. table.getn(MAPS) .. " Dark Times maps")
