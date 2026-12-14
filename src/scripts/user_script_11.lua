-- user_script_11: Modern Shell UI, in-game menus (PC)
--
-- The unofficial v1.3 patch loads user_script_11.lvl at the start of
-- game_interface.lua (every map). This restyles the in-game menus (pause
-- menu, spawn/team screens, in-game options) the same way custom_gc_11
-- restyles the shell: textures and text colours, plus small class-select
-- fixes (spare slots hidden, larger weapon text) and the stats background.
--
-- The texture table is a copy of the one in custom_gc_11.lua: keep both in
-- step. Uninstall: delete GameData\data\_lvl_pc\user_script_11.lvl
-- Game Lua is 5.0: use table.getn / arg, no '#'.

print("user_script_11 (menu mod, in-game): Entered")

-- (HUD size, Options > Modern UI, is done by dinput8.dll as the HUD loads:
-- a second HUD loaded from here would be drawn as well as the first.)

local TEXTURES = {
	headerbuttonleft = "bfm_headerbuttonleft",
	headerbuttonmid = "bfm_headerbuttonmid",
	headerbuttonright = "bfm_headerbuttonright",
	headerbuttonleft_highlighted = "bfm_headerbuttonleft_highlighted",
	headerbuttonmid_highlighted = "bfm_headerbuttonmid_highlighted",
	headerbuttonright_highlighted = "bfm_headerbuttonright_highlighted",
	bf2_buttons_upleft = "bfm_bf2_buttons_upleft",
	bf2_buttons_upright = "bfm_bf2_buttons_upright",
	bf2_buttons_midleft = "bfm_bf2_buttons_midleft",
	bf2_buttons_midright = "bfm_bf2_buttons_midright",
	bf2_buttons_botleft = "bfm_bf2_buttons_botleft",
	bf2_buttons_botright = "bfm_bf2_buttons_botright",
	bf2_buttons_items_center = "bfm_bf2_buttons_items_center",
	bf2_buttons_topleft = "bfm_bf2_buttons_topleft",
	bf2_buttons_topright = "bfm_bf2_buttons_topright",
	bf2_buttons_title_center = "bfm_bf2_buttons_title_center",
	bf2_basicbutton_left = "bfm_bf2_basicbutton_left",
	bf2_basicbutton_mid = "bfm_bf2_basicbutton_mid",
	bf2_basicbutton_right = "bfm_bf2_basicbutton_right",
	bf2_dropdown_arrow = "bfm_bf2_dropdown_arrow",
	-- 9-slice frames around lists, dropdowns and popups
	border_3_pieces = "bfm_border_3_pieces_solid", -- in game: over the 3D view, so nearly solid
	border_3a_pieces = "bfm_border_3a_pieces",
	border_dropdown = "bfm_border_dropdown",
	border_popup = "bfm_border_popup",
	-- small widgets
	bf2_radiobutton_on = "bfm_bf2_radiobutton_on",
	bf2_radiobutton_off = "bfm_bf2_radiobutton_off",
	slider_fg = "bfm_slider_fg",
	bf2_buttons_scroll_tab = "bfm_bf2_buttons_scroll_tab",
	bf2_buttons_scroll_box = "bfm_bf2_buttons_scroll_box",
	listbox_cursor = "bfm_listbox_cursor",
	window_arrow_solo = "bfm_window_arrow_solo",
	check_no = "bfm_check_no",
	check_yes = "bfm_check_yes",
	-- end-of-match stats screens: plain black -> the menus' warm background
	statsscreens_bg = "bfm_bg",
}

local function bfmenu_Remap(name)
	if type(name) == "string" then
		local ours = TEXTURES[string.lower(name)]
		if ours then
			return ours
		end
	end
	return name
end

-- Text colours live in interface_util.lua, which runs after user scripts,
-- so set them again once it has loaded.
local function bfmenu_SetColours()
	gSelectedTextColor = { 242, 184, 75 }     -- amber
	gSelectedTextAlpha = 1.0
	gUnselectedTextColor = { 243, 237, 228 }  -- soft white
	gUnselectedTextAlpha = 0.85
	gTitleTextColor = { 242, 184, 75 }
	gTitleTextAlpha = 1.0
	gButton_MinHilightAlpha = 0.75
	gButton_MaxHilightAlpha = 1.0
end
bfmenu_SetColours()

-- Stats screens hard-code pure yellow (255,255,0) for award winners and
-- similar highlights: show those in the menus' amber instead.
function bfmenu_HookSetColor()
	local orig = IFObj_fnSetColor
	if not orig or orig == bfmenu_SetColor_hook then
		return
	end
	bfmenu_SetColor_hook = function(obj, r, g, b, a, c)
		if r == 255 and g == 255 and b == 0 then
			r, g, b = 242, 184, 75
		end
		return orig(obj, r, g, b, a, c)
	end
	IFObj_fnSetColor = bfmenu_SetColor_hook
end

-- Class select (PC): after the game lays it out, hide the class slots no
-- team uses (the game always builds 11; the spare ones showed up as a cut-off
-- "List of Profiles" box) and size the weapon text for 3 lines instead of 4.
function bfmenu_HookSpawnSelect()
	local build = ifs_pc_SpawnSelect_fnBuildScreen
	if not build or build == bfmenu_SpawnBuild_hook then
		return
	end
	bfmenu_SpawnBuild_hook = function(this, mode)
		build(this, mode)
		local used = math.max(GetTeamClassCount(1) or 0, GetTeamClassCount(2) or 0)
		local i
		for i = 0, 10 do
			local slot = this.Info and this.Info[string.format("SlotWindow%d", i)]
			if slot then
				if used > 0 and i >= used then
					slot.y = -2000
				elseif slot.InfoText and slot.InfoText.HScale then
					slot.InfoText.HScale = slot.InfoText.HScale * 4 / 3
					slot.InfoText.VScale = slot.InfoText.VScale * 4 / 3
				end
			end
		end
	end
	ifs_pc_SpawnSelect_fnBuildScreen = bfmenu_SpawnBuild_hook
end

if ScriptCB_DoFile and ScriptCB_DoFile ~= bfmenu_DoFile_hook then
	bfmenu_DoFile_orig = ScriptCB_DoFile
	bfmenu_DoFile_hook = function(...)
		local r = bfmenu_DoFile_orig(unpack(arg))
		if arg[1] == "interface_util" then
			bfmenu_SetColours()
			bfmenu_HookSetColor()
		elseif arg[1] == "ifs_pc_SpawnSelect" then
			bfmenu_HookSpawnSelect()
		end
		return r
	end
	ScriptCB_DoFile = bfmenu_DoFile_hook
end

-- The three engine calls every button background, frame and small image
-- goes through; swap any texture name we have a replacement for.
local function bfmenu_Wrap(fname)
	local orig = getglobal_bfm11(fname)
	if not orig or orig == getglobal_bfm11("bfmenu11_" .. fname) then
		return
	end
	local hook = function(...)
		local i
		for i = 1, arg.n do
			arg[i] = bfmenu_Remap(arg[i])
		end
		return orig(unpack(arg))
	end
	_G["bfmenu11_" .. fname] = hook
	_G[fname] = hook
end

function getglobal_bfm11(name)
	return _G[name]
end

bfmenu_Wrap("ScriptCB_IFFlashyText_SetBackground")
bfmenu_Wrap("ScriptCB_IFBorder_SetTexture")
bfmenu_Wrap("ScriptCB_IFImage_SetTexture")

print("user_script_11 (menu mod, in-game): hooks installed")
