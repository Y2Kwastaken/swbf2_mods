-- Written by bf2 build
local LISTS = { sp_missionselect_listbox_contents, mp_missionselect_listbox_contents }

local function Missing(addon)
	return ScriptCB_IsFileExist("..\\..\\addon\\" .. addon .. "\\data\\_LVL_PC\\mission.lvl") == 0
end

-- Other addons whose files these missions read
local function Installed(addons)
	if Missing("@ID@") then return 1 end -- it cannot even find us, so do not trust it
	for _, addon in ipairs(addons) do
		if Missing(addon) then
			print("@ID@: addon " .. addon .. " is not installed, so not everything here is in the menu")
			return nil
		end
	end
	return 1
end

local function Register(id, missions)
	for _, mission in ipairs(missions) do AddDownloadableContent(id, mission, 4) end
end

-- A map of our own. (Not with table.insert: Lua 5.0 then fixes the list's size, and
-- every map that a later addon adds, the usual way as here, is lost.)
local function AddMap(id, flags, missions)
	flags.isModLevel = 1
	flags.mapluafile = id .. "%s_%s"
	for _, list in ipairs(LISTS) do list[table.getn(list) + 1] = flags end
	Register(id, missions)
end

-- More eras and modes for a map that another addon has added
local function ExtendMap(id, flags, missions)
	local found = nil
	for _, list in ipairs(LISTS) do
		for _, entry in ipairs(list) do
			if entry.mapluafile == id .. "%s_%s" then
				for flag, value in pairs(flags) do
					if flag == "change" and entry.change then -- (the names of eras: keep those of other mods)
						for era, name in pairs(value) do entry.change[era] = name end
					else
						entry[flag] = value
					end
				end
				found = 1
			end
		end
	end
	if found then Register(id, missions) else print("@ID@: map " .. id .. " is not in the list") end
end

