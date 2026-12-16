-- custom_gc_11: Modern Shell UI, main menus (PC)
-- In-game half: user_script_11.lua. See README.md.
--
-- Loaded by the unofficial v1.3 patch's shell_interface.lua, after
-- interface_util / ifelem_* and before any menu screen is built. It does
-- not add a Galactic Conquest: it wraps a few shared functions so every
-- shell screen is restyled, and shell.lvl / the 1.3 patch are never replaced.
--
--  * tab bars, button lists and list titles use flat bfm_* textures
--    (shipped in this .lvl) instead of the bevelled metal ones
--  * selected text is amber, other text soft white, gentler pulse
--  * one merged top bar; Singleplayer / Multiplayer open on mode cards
--    (keys 1-3, Tab, Esc back to the cards, "last played" tag)
--  * tidier lists, Options order, Profile layout; plain dark background
--  * started with "/resolution 1920 1080" (or any 16:9 size), the menus fill
--    the screen at full size instead of a 4:3 box (see "Widescreen shell")
--
-- Uninstall: delete GameData\data\_lvl_pc\custom_gc_11.lvl (and user_script_11.lvl)
-- Game Lua is 5.0: no '#' length operator, use table.getn.

print("custom_gc_11 (menu mod): Entered")

-- This can run more than once (the shell can be reloaded) and the game may
-- put its own functions back in between, so each hook below is installed
-- whenever the current function is not already ours.
if not AddIFScreen then
	print("custom_gc_11 (menu mod): Warning: AddIFScreen missing, nothing to hook")
	return
end

-------------------------------------------------------------------------------
-- The Haxe half (haxe/src)
-------------------------------------------------------------------------------
-- What it adds for this script:
--   settings file: bfm_GetSetting; Options > Modern UI: bfmenu_BuildSettings
--   accent color: bfmenu_AccentTex, _AccentColor
--   the Singleplayer and Multiplayer cards: bfmenu_BuildSPHome, _BuildMPHome,
--     _GoSPHome, _GoMPHome; Esc back to them: bfmenu_WrapBack
--   the Mode and Era rows and the settings tabs: bfmenu_BuildRows, _LayoutRows,
--     _RowTabs, _SettingTabsRow, _EraHook and _RowPlaces (ROW_X and the rows'
--     heights: MODE_Y, ERA_Y, SET_Y)
--   Save / Load setup: bfmenu_SetupButtons, _MakePopups
--   Remember map picks: bfmenu_PicksHook

-- The textures that come in every accent color; build.sh fills this in.
BFM_ACCENT_TEX = {}
ScriptCB_DoFile("modern_shell_ui_haxe")

-------------------------------------------------------------------------------
-- Widescreen shell
-------------------------------------------------------------------------------
-- By default the game draws the shell in a 4:3 box: scripts lay out an
-- 800x600 screen and the engine scales it up. Started with
-- "/resolution 1920 1080" it fills the screen instead, but then scripts get
-- real pixels (1920x1080) and nothing is scaled, so every menu comes out
-- tiny and half-placed.
--
-- In that case, give every script a virtual screen 600 units tall (and as
-- wide as the display's aspect: 1067 at 16:9) and scale by S = height/600
-- wherever positions and sizes cross into the engine, and back on the way
-- out. Text is drawn S times larger. Mouse coordinates go engine -> script
-- -> engine unchanged, so they need nothing.
-- In the normal 4:3 mode the engine reports 600 tall, S = 1, and none of
-- this is installed.

bfmenu_WIDE_S = 1
do
	local r, b = ScriptCB_GetScreenInfo()
	if b and b > 630 and not bfmenu_WideInstalled then
		bfmenu_WIDE_S = b / 600
	end
end
local S = bfmenu_WIDE_S

-- Wrap engine function `name`: scale (or unscale, f) the numeric arguments
-- at the given positions. `cpFirst`: the call may start with an object
-- pointer (run-time form), which shifts the positions by one.
local function bfmenu_WideArgs(name, positions, f)
	local orig = _G[name]
	if not orig then return end
	_G[name] = function(...)
		local shift = 0
		if arg[1] ~= nil and type(arg[1]) ~= "number" then shift = 1 end
		local i
		for i = 1, table.getn(positions) do
			local k = positions[i] + shift
			if type(arg[k]) == "number" then arg[k] = arg[k] * f end
		end
		return orig(unpack(arg))
	end
end

-- Wrap a getter: divide the numeric results at the given positions by S.
local function bfmenu_WideResults(name, positions)
	local orig = _G[name]
	if not orig then return end
	_G[name] = function(...)
		local r = { orig(unpack(arg)) }
		local i
		for i = 1, table.getn(positions) do
			local k = positions[i]
			if type(r[k]) == "number" then r[k] = r[k] / S end
		end
		return unpack(r)
	end
end

if S > 1 then
	bfmenu_WideInstalled = 1
	local ALL6 = { 1, 2, 3, 4, 5, 6 }
	bfmenu_TextScale_raw = ScriptCB_IFText_SetTextScale
	bfmenu_WideArgs("ScriptCB_IFObj_SetPos", { 1, 2 }, S)                -- x, y (not z)
	bfmenu_WideArgs("ScriptCB_IFObj_CreateHotSpot", { 1, 2, 3, 4 }, S)   -- after the cp
	bfmenu_WideArgs("ScriptCB_IFText_SetTextBox", { 1, 2 }, S)
	bfmenu_WideArgs("ScriptCB_IFText_SetTextScale", { 1, 2 }, S)
	bfmenu_WideArgs("ScriptCB_IFText_SetLeading", { 1 }, S)
	bfmenu_WideArgs("ScriptCB_IFImage_SetRect", { 1, 2, 3, 4 }, S)
	bfmenu_WideArgs("ScriptCB_IFBorder_SetRect", ALL6, S)
	bfmenu_WideArgs("ScriptCB_IFFlashyText_Setup", { 3, 5 }, S)          -- width, tail
	bfmenu_WideArgs("ScriptCB_IFFlashyText_SetBackgroundSize", { 1, 2, 3, 4 }, S)
	bfmenu_WideResults("ScriptCB_IFText_GetTextExtent", { 1, 2 })
	bfmenu_WideResults("ScriptCB_IFText_GetDisplayRect", { 1, 2, 3, 4 })
	-- (not ScriptCB_IFObj_MouseOver: its hit x, y are fractions 0..1 across
	-- the object, which scrollbars and sliders use as-is. Scaling them
	-- capped every scrollbar and slider at about half its length.)

	-- Compatibility mode. Many screens (the 1.3 patch's especially) mix
	-- left-anchored parts with sizes worked out from the screen width, and
	-- come apart on a wider screen. Unless a screen is listed in
	-- bfmenu_WIDE_NATIVE, it is built as if the screen were 800 wide (its
	-- 4:3 layout, exactly), and its screen anchors are pulled in to that
	-- centred 4:3 area. The background, top bar and title texts stay full
	-- width (bfmenu_WideCall). bfmenu_Compat is on while such a screen is
	-- built, and from each of its Enters (runtime layout code).
	local rawW = ScriptCB_GetScreenInfo()
	local CW = 800 / (rawW / S)    -- 4:3 width as a fraction of the screen
	bfmenu_WideLeft = (1 - CW) / 2 -- its left edge, as a fraction
	bfmenu_WideMargin = (rawW / S - 800) / 2 -- room left and right of it, in menu units
	local function info(orig)
		return function(...)
			local r, b, v, w = orig(unpack(arg))
			if type(r) == "number" then
				r = r / S
				if bfmenu_Compat then r = r * CW end
			end
			if type(b) == "number" then b = b / S end
			return r, b, v, w
		end
	end
	ScriptCB_GetScreenInfo = info(ScriptCB_GetScreenInfo)
	ScriptCB_GetSafeScreenInfo = info(ScriptCB_GetSafeScreenInfo)

	local addBase = AddIFObjectBase
	AddIFObjectBase = function(obj)
		local rx = obj.ScreenRelativeX
		-- (a strip anchored at the left edge and at least 4:3-wide, like
		-- Galactic Conquest's top and bottom bars, is meant to span the
		-- whole screen: leave it alone)
		local strip = rx == 0 and (obj.type == "image" or obj.type == "border")
			and ((obj.localpos_r or 0) - (obj.localpos_l or 0)) >= 790
		if bfmenu_Compat and rx and not obj.bfm_wide and not strip then
			obj.ScreenRelativeX = 0.5 + (rx - 0.5) * CW
			local r = addBase(obj)
			if obj.ScreenRelativeX then obj.ScreenRelativeX = rx end
			return r
		end
		return addBase(obj)
	end

	local doFile = ScriptCB_DoFile
	ScriptCB_DoFile = function(...)
		local name = arg[1]
		if bfmenu_WideEnsure then bfmenu_WideEnsure() end
		if bfmenu_EnsurePCButtonHook then bfmenu_EnsurePCButtonHook() end
		local was, wasFile = bfmenu_FileCompat, bfmenu_CurFile
		if type(name) == "string" then bfmenu_CurFile = string.lower(name) end
		if type(name) == "string" and string.find(string.lower(name), "^ifs_") then
			bfmenu_FileCompat = not bfmenu_WIDE_NATIVE[string.lower(name)]
		end
		local wasC = bfmenu_Compat
		bfmenu_Compat = bfmenu_FileCompat
		-- pass the arguments through exactly (no padding nils)
		local r = { doFile(unpack(arg)) }
		bfmenu_FileCompat, bfmenu_CurFile = was, wasFile
		bfmenu_Compat = wasC
		if name == "popup_prompt" and bfmenu_MakePopups then
			local ok, err = pcall(bfmenu_MakePopups)
			if not ok then print("bfm: setup windows not made: " .. tostring(err)) end
		end
		return unpack(r)
	end
end

-- Screens whose own layout works at full width (lower-case script names).
bfmenu_WIDE_NATIVE = {
	ifs_login = 1,   -- Profile
}

-- Run fn(this, ...) as a full-width part of the screen: no compatibility
-- mode while it builds, and every part it adds to `this` keeps its anchors.
function bfmenu_WideCall(fn)
	return function(this, ...)
		if S <= 1 or type(this) ~= "table" then
			return fn(this, unpack(arg))
		end
		local before = {}
		local k, v
		for k, v in this do before[k] = v end
		local was = bfmenu_Compat
		bfmenu_Compat = nil
		local r1, r2 = fn(this, unpack(arg))
		bfmenu_Compat = was
		for k, v in this do
			if type(v) == "table" and before[k] ~= v then v.bfm_wide = 1 end
		end
		return r1, r2
	end
end
-- (AddPCTitleText may be defined after this script runs, so this is also
-- checked before every screen script.)
function bfmenu_WideEnsure()
	local names = { "AddPCTitleText" }
	local i
	for i = 1, table.getn(names) do
		local f = _G[names[i]]
		if f and f ~= bfmenu_WideDone[names[i]] then
			bfmenu_WideDone[names[i]] = bfmenu_WideCall(f)
			_G[names[i]] = bfmenu_WideDone[names[i]]
		end
	end
end
bfmenu_WideDone = bfmenu_WideDone or {}
if S > 1 then
	bfmenu_WideEnsure()

	-- Text is created at scale 1 unless a script asks otherwise: start every
	-- new text at S. (SetFont is always the first call on a new text.)
	local setFont = ScriptCB_IFText_SetFont
	ScriptCB_IFText_SetFont = function(...)
		local r = setFont(unpack(arg))
		if arg[1] == nil or type(arg[1]) == "string" then  -- creation form
			bfmenu_TextScale_raw(S, S)
		end
		return r
	end
	print("custom_gc_11 (menu mod): widescreen shell, scale " .. S)
end

-------------------------------------------------------------------------------
-- Settings
-------------------------------------------------------------------------------

local DIM_ALPHA = 0.55          -- 0 = no dimming, 1 = black background

-- Original texture name -> ours (keys lower case). Tabs use the
-- "_highlighted" set when NOT selected (the game's names are backwards).
-- Section page tabs (second row) are drawn as a slim text row: no box,
-- an amber underline on the selected page.
local SUBTAB_TEXTURES = {
	headerbuttonleft = "bfm_subtab_left",
	headerbuttonmid = "bfm_subtab_mid",
	headerbuttonright = "bfm_subtab_right",
	headerbuttonleft_highlighted = "bfm_subtab_left_highlighted",
	headerbuttonmid_highlighted = "bfm_subtab_mid_highlighted",
	headerbuttonright_highlighted = "bfm_subtab_right_highlighted",
}

local TEXTURES = {
	-- online play runs on GOG Galaxy now, not GameSpy
	gamespy_logo_128x32l = "bfm_gog_logo_l",
	gamespy_logo_128x32r = "bfm_gog_logo_r",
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
	border_3_pieces = "bfm_border_3_pieces",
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
}

-------------------------------------------------------------------------------
-- Colours (globals from interface_util.lua, read whenever a button is
-- selected or deselected, so changing them here affects every screen)
-------------------------------------------------------------------------------

gSelectedTextColor = bfmenu_AccentColor() -- amber by default
gSelectedTextAlpha = 1.0
gUnselectedTextColor = { 243, 237, 228 }  -- soft white
gUnselectedTextAlpha = 0.85
gTitleTextColor = bfmenu_AccentColor()
gTitleTextAlpha = 1.0
gButton_MinHilightAlpha = 0.75           -- subtler pulse on the selected button
gButton_MaxHilightAlpha = 1.0

-------------------------------------------------------------------------------
-- Restyling
-------------------------------------------------------------------------------

local function bfmenu_Remap(name)
	if type(name) == "string" then
		local ours = TEXTURES[string.lower(name)]
		return bfmenu_AccentTex(ours or name)
	end
	return name
end

-------------------------------------------------------------------------------
-- Merged top bar: compact section row, slim page row under it
-------------------------------------------------------------------------------

local BAR_Y = 20            -- section row (game used 23)
local SUB_Y = 40            -- page row (game used 45)
local SUB_LEFT = 12         -- left edge of the page row
local SUB_GAP = 6

-- Width of each page tab in the slim row (menu units, 800 wide): measured
-- English label width + 12 padding each side, so the gaps look even.
local SUB_WIDTHS = {
	_tab_campaign = 108, _tab_gc = 193, _tab_instant = 157, _tab_career = 88,
	_tab_general = 68, _tab_video = 72, _tab_sound = 73, _tab_controls = 107, _tab_mp = 81, _tab_bfm = 118,
	_tab_join = 65, _tab_create = 86, _tab_gamespy = 96, _tab_friends = 96, _tab_leaderboard = 137,
}

function bfmenu_IsSubLayout(aLayout)
	return aLayout ~= nil and (aLayout == gPCSinglePlayerTabsLayout
		or aLayout == gPCMultiPlayerTabsLayout
		or aLayout == gPCOptionsTabsLayout)
end

local function bfmenu_ArrangeMain(aLayout)
	local centers = { 87, 243, 399, 555 } -- 150 wide, 6 apart, from x=12
	local n = 0
	local i
	for i = 1, table.getn(aLayout) do
		local t = aLayout[i]
		t.yPos = BAR_Y
		if t.tag == "_tab_single" then
			t.callback = bfmenu_GoSPHome
			t.screen = "ifs_bfm_sp_home"
		end
		if t.tag == "_tab_multi" then
			t.callback = bfmenu_GoMPHome
			t.screen = "ifs_bfm_mp_home"
		end
		if t.tag == "_tab_options" then
			t.screen = "ifs_opt_pcvideo"
		end
		if t.tag == "_tab_mini" then
			t.xPos = 738
			t.width = 34
		elseif t.tag == "_tab_quit" then
			t.xPos = 776
			t.width = 34
		else
			n = n + 1
			if centers[n] then
				t.xPos = centers[n]
				t.width = 150
			end
		end
	end
end

local OPTIONS_ORDER = { "_tab_video", "_tab_controls", "_tab_general", "_tab_sound", "_tab_mp", "_tab_bfm" }

local function bfmenu_ReorderTabs(aLayout, order)
	local byTag, list, i = {}, {}, nil
	for i = 1, table.getn(aLayout) do
		byTag[aLayout[i].tag] = aLayout[i]
	end
	for i = 1, table.getn(order) do
		if byTag[order[i]] then
			table.insert(list, byTag[order[i]])
			byTag[order[i]] = nil
		end
	end
	for i = 1, table.getn(aLayout) do -- keep anything else, in its old order
		if byTag[aLayout[i].tag] then table.insert(list, aLayout[i]) end
	end
	for i = 1, table.getn(list) do
		aLayout[i] = list[i]
	end
end

local function bfmenu_ArrangeSub(aLayout)
	local x = SUB_LEFT
	local i
	if aLayout == gPCOptionsTabsLayout then
		bfmenu_ReorderTabs(aLayout, OPTIONS_ORDER)
	end
	aLayout.font = "gamefont_small"
	for i = 1, table.getn(aLayout) do
		local t = aLayout[i]
		local w = SUB_WIDTHS[t.tag] or 120
		t.width = w
		t.xPos = x + w / 2
		t.yPos = SUB_Y
		x = x + w + SUB_GAP
	end
end

BFM_TAB_HOT_DX, BFM_TAB_HOT_DY = 2.5, 0
if ifelem_tabmanager_DoCreateTabs and ifelem_tabmanager_DoCreateTabs ~= bfmenu_DoCreateTabs_hook then
	bfmenu_DoCreateTabs_orig = ifelem_tabmanager_DoCreateTabs
	bfmenu_DoCreateTabs_hook = function(aLayout)
		if aLayout and aLayout == gPCOptionsTabsLayout and not aLayout.bfm_hasTab then
			aLayout.bfm_hasTab = 1
			table.insert(aLayout, { tag = "_tab_bfm", string = "ifs.options.tabs.game",
				screen = "ifs_bfm_settings", yPos = SUB_Y, width = 118 })
		end
		if aLayout and not aLayout.bfmenu_arranged then
			if aLayout == gPCMainTabsLayout or aLayout == gPCMinimizeQuitTabsLayout then
				bfmenu_ArrangeMain(aLayout)
			elseif bfmenu_IsSubLayout(aLayout) then
				bfmenu_ArrangeSub(aLayout)
			end
			aLayout.bfmenu_arranged = 1
		end
		-- The top bar and page rows span the full width even on screens in
		-- compatibility mode (other tab rows, like 1.3's Instant Action side
		-- column, are part of the screen's own layout).
		local wide = aLayout == gPCMainTabsLayout or aLayout == gPCMinimizeQuitTabsLayout
			or bfmenu_IsSubLayout(aLayout)
		local wasC = bfmenu_Compat
		if wide then bfmenu_Compat = nil end
		local restore = nil
		if aLayout == gPCMultiPlayerSettingsTabsLayout and bfmenu_DesignCFile and bfmenu_DesignCFile() then
			restore = bfmenu_SettingTabsRow(aLayout) -- (design C: a row, not a column)
		end
		local tabs = bfmenu_DoCreateTabs_orig(aLayout)
		if restore then restore() end
		bfmenu_Compat = wasC
		if wide and type(tabs) == "table" then tabs.bfm_wide = 1 end
		-- (Instant Action's settings tabs; see bfmenu_DesignC)
		if type(tabs) == "table" and aLayout == gPCMultiPlayerSettingsTabsLayout then
			tabs.bfm_settingtabs = 1
		end
		-- Tab hotspots: the engine's own placement sat left of the drawn tab
		-- (12 px on big tabs, 45 px on minimize / quit at 1920x1080). Give
		-- each one an explicit box from the label's top left instead, plus
		-- the offset measured in game (BFM_TAB_HOT_DX / DY, script units).
		if type(tabs) == "table" then
			local i
			for i = 1, table.getn(aLayout) do
				local t = tabs[aLayout[i].tag]
				local l = t and t.label
				if l and l.bHotspot and l.fHotspotW and l.fHotspotH then
					l.fHotspotX = BFM_TAB_HOT_DX
					l.fHotspotY = BFM_TAB_HOT_DY
				end
			end
		end
		if type(tabs) == "table" and tabs._tab_bfm and tabs._tab_bfm.label then
			tabs._tab_bfm.label.string = nil
			tabs._tab_bfm.label.ustring = ScriptCB_tounicode("MODERN UI")
		end
		-- page row starts out unselected-looking until the screen picks one
		if tabs and bfmenu_IsSubLayout(aLayout) then
			local i
			for i = 1, table.getn(aLayout) do
				local tab = tabs[aLayout[i].tag]
				if tab and tab.label then
					tab.label.bgleft = "bfm_subtab_left_highlighted"
					tab.label.bgmid = "bfm_subtab_mid_highlighted"
					tab.label.bgright = "bfm_subtab_right_highlighted"
				end
			end
		end
		-- Singleplayer / Multiplayer have card screens and Esc goes back to
		-- them, so their page row is not needed. It still has to exist (the
		-- screens select and dim its tabs), so park it far above the screen,
		-- hotspots and all.
		if tabs and (aLayout == gPCSinglePlayerTabsLayout or aLayout == gPCMultiPlayerTabsLayout) then
			tabs.y = -2000
		end
		return tabs
	end
	ifelem_tabmanager_DoCreateTabs = bfmenu_DoCreateTabs_hook
end

-------------------------------------------------------------------------------
-- Tidier button lists
-------------------------------------------------------------------------------

-- Campaign: main actions first, practice after a gap, credits last
local CAMPAIGN_ORDER = { "riseempire", "load_campaign", "campaign", "training", "spacetraining", "credits" }

local function bfmenu_Reorder(layout, order)
	local byTag = {}
	local i
	for i = 1, table.getn(layout.buttonlist) do
		byTag[layout.buttonlist[i].tag] = layout.buttonlist[i]
	end
	local list = {}
	for i = 1, table.getn(order) do
		if byTag[order[i]] then
			table.insert(list, byTag[order[i]])
			byTag[order[i]] = nil
		end
	end
	local k, v
	for k, v in pairs(byTag) do -- anything the 1.3 patch added, keep at the end
		table.insert(list, v)
	end
	layout.buttonlist = list
end

if AddVerticalButtons and AddVerticalButtons ~= bfmenu_AddVerticalButtons_hook then
	bfmenu_AddVerticalButtons_orig = AddVerticalButtons
	bfmenu_AddVerticalButtons_hook = function(dest, layout)
		if layout and not layout.bfmenu_tidied and layout == ifs_sp_campaign_vbutton_layout then
			bfmenu_Reorder(layout, CAMPAIGN_ORDER)
			local i
			for i = 1, table.getn(layout.buttonlist) do
				local b = layout.buttonlist[i]
				if b.tag == "training" then b.yAdd = 16 end
				if b.tag == "credits" then b.yAdd = 28 end
			end
			layout.title = "ifs.sp.campaign"
			layout.LeftJustify = 1
			layout.bfmenu_tidied = 1
		elseif layout and not layout.bfmenu_tidied and layout == ifs_sp_gc_vbutton_layout then
			local i
			for i = 1, table.getn(layout.buttonlist) do
				if layout.buttonlist[i].tag == "load" then layout.buttonlist[i].yAdd = 16 end
			end
			layout.title = "ifs.meta.title"
			layout.LeftJustify = 1
			layout.bfmenu_tidied = 1
		end
		local r = bfmenu_AddVerticalButtons_orig(dest, layout)
		-- left-aligned lists: anchor the title the same way as the buttons so
		-- its bar lines up with them
		if layout and layout.LeftJustify and layout.bfmenu_tidied and dest._titlebar_ then
			dest._titlebar_.halign = "left"
		end
		return r
	end
	AddVerticalButtons = bfmenu_AddVerticalButtons_hook
end

-- Every button background goes through this engine function: when a
-- button is created (AddIFText) and whenever a screen re-sets it at run
-- time (tab selection on each screen visit, button lists recomputing their
-- top/middle/bottom pieces). It is called as (cp, left, mid, right) or as
-- (left, mid, right), so swap any string argument we have a texture for.
if ScriptCB_IFFlashyText_SetBackground ~= bfmenu_SetBackground_hook then
	bfmenu_SetBackground_orig = ScriptCB_IFFlashyText_SetBackground
	bfmenu_SetBackground_hook = function(...)
		local i
		for i = 1, arg.n do
			local sub = bfmenu_SubRow and type(arg[i]) == "string" and SUBTAB_TEXTURES[string.lower(arg[i])]
			if sub then
				arg[i] = bfmenu_AccentTex(sub)
			else
				arg[i] = bfmenu_Remap(arg[i])
			end
		end
		return bfmenu_SetBackground_orig(unpack(arg))
	end
	ScriptCB_IFFlashyText_SetBackground = bfmenu_SetBackground_hook
	print("custom_gc_11 (menu mod): hooked ScriptCB_IFFlashyText_SetBackground")
end

-- Frames (list boxes, dropdown lists, popups) are set through this one,
-- called as (texture) at creation and (cp, texture) at run time.
if ScriptCB_IFBorder_SetTexture and ScriptCB_IFBorder_SetTexture ~= bfmenu_BorderTex_hook then
	bfmenu_BorderTex_orig = ScriptCB_IFBorder_SetTexture
	bfmenu_BorderTex_hook = function(...)
		local i
		for i = 1, arg.n do
			arg[i] = bfmenu_Remap(arg[i])
		end
		return bfmenu_BorderTex_orig(unpack(arg))
	end
	ScriptCB_IFBorder_SetTexture = bfmenu_BorderTex_hook
end

-- Images (radio buttons, slider knobs, scrollbars): (texture) at creation,
-- (cp, texture) at run time.
if ScriptCB_IFImage_SetTexture and ScriptCB_IFImage_SetTexture ~= bfmenu_ImageTex_hook then
	bfmenu_ImageTex_orig = ScriptCB_IFImage_SetTexture
	bfmenu_ImageTex_hook = function(...)
		local i
		for i = 1, arg.n do
			arg[i] = bfmenu_Remap(arg[i])
		end
		return bfmenu_ImageTex_orig(unpack(arg))
	end
	ScriptCB_IFImage_SetTexture = bfmenu_ImageTex_hook
end

-- The tab manager hard-codes tab text colours (230 grey selected, 150
-- otherwise) every time a screen is shown; recolour after it.
if ifelem_tabmanager_SetSelected and ifelem_tabmanager_SetSelected ~= bfmenu_SetSelected_hook then
	bfmenu_SetSelected_orig = ifelem_tabmanager_SetSelected
	bfmenu_SetSelected_hook = function(this, aLayout, BrightTag, useTab2)
		bfmenu_SubRow = bfmenu_IsSubLayout(aLayout)
		bfmenu_SetSelected_orig(this, aLayout, BrightTag, useTab2)
		bfmenu_SubRow = nil
		-- On Singleplayer sub-pages, the SINGLEPLAYER tab stays lit but is
		-- still clickable, and takes you back to the mode cards.
		if aLayout == gPCMainTabsLayout and BrightTag == "_tab_single"
			and this ~= ifs_bfm_sp_home and this._Tabs and this._Tabs._tab_single then
			this._Tabs._tab_single.bSelected = nil
		end
		if aLayout == gPCMainTabsLayout and BrightTag == "_tab_multi" and ifs_bfm_mp_home
			and this ~= ifs_bfm_mp_home and this._Tabs and this._Tabs._tab_multi then
			this._Tabs._tab_multi.bSelected = nil
		end
		local Tabs = this._Tabs
		if useTab2 == 1 then Tabs = this._Tabs1
		elseif useTab2 == 2 then Tabs = this._Tabs2
		elseif useTab2 == 3 then Tabs = this._Tabs3 end
		if not Tabs then
			return
		end
		local i
		for i = 1, table.getn(aLayout) do
			local tab = Tabs[aLayout[i].tag]
			if tab and tab.label then
				if aLayout[i].tag == BrightTag then
					IFObj_fnSetColor(tab.label, gSelectedTextColor[1], gSelectedTextColor[2], gSelectedTextColor[3])
				else
					IFObj_fnSetColor(tab.label, 200, 194, 186)
				end
			end
		end
	end
	ifelem_tabmanager_SetSelected = bfmenu_SetSelected_hook
end

-------------------------------------------------------------------------------
-- Instant Action: every map at once (widescreen)
-------------------------------------------------------------------------------
-- The map list is a normal list-manager list: it only knows "item i of
-- showcount", and the 1.3 patch's multi-select, colours and era/mode logic
-- all work on those indices. A grid layout (Layout.bfm_cols) keeps all of
-- that and only places item i in a cell: row-major, so the scrollbar still
-- scrolls by rows. The list manager functions below behave exactly as
-- before for every other list.

local function bfmenu_GridCell(Layout, offset) -- offset from FirstShownIdx, 0-based
	local cols = Layout.bfm_cols
	local row = math.floor(offset / cols)
	return offset - row * cols, row
end

-- First shown index: start of a row, the selection in view, no empty rows
-- left at the bottom when the list is longer than the grid.
local function bfmenu_GridFirst(Layout, F, count)
	local cols = Layout.bfm_cols
	F = math.floor((math.max(F, 1) - 1) / cols) * cols + 1
	local sel = Layout.SelectedIdx
	if sel and sel > F + Layout.showcount - 1 then F = F + cols end
	local rowsAll = math.ceil(count / cols)
	local maxF = math.max(1, (rowsAll - Layout.bfm_rows) * cols + 1)
	return math.min(F, maxF)
end

local function bfmenu_GridAutoscroll(Dest, Source, Layout, bNoRedraw)
	local count = table.getn(Source)
	local F = Layout.FirstShownIdx or 1
	local sel = Layout.SelectedIdx
	if sel then
		if count > 0 and sel > count then
			sel = count
			Layout.SelectedIdx = count
			Layout.CursorIdx = count
		end
		if F > sel then F = sel end
		if F + Layout.showcount <= sel then F = sel + 1 - Layout.showcount end
	end
	Layout.FirstShownIdx = bfmenu_GridFirst(Layout, F, count)
	if not bNoRedraw then
		ListManager_fnFillContents(Dest, Source, Layout)
	end
	ListManager_fnMoveCursor(Dest, Layout)
end

local function bfmenu_GridFill(Dest, Source, Layout)
	local count = table.getn(Source)
	bfmenu_GridAutoscroll(Dest, Source, Layout, 1)
	local F = Layout.FirstShownIdx
	Dest.Contents = Source
	Dest.Layout = Layout
	local i
	for i = 1, Layout.showcount do
		local idx = F + i - 1
		if idx > count then
			Layout.PopulateFn(Dest[i], nil)
		elseif idx == Layout.SelectedIdx then
			Layout.PopulateFn(Dest[i], Source[idx], true, gSelectedTextColor[1], gSelectedTextColor[2],
				gSelectedTextColor[3], gSelectedTextAlpha)
		else
			Layout.PopulateFn(Dest[i], Source[idx], false, gUnselectedTextColor[1], gUnselectedTextColor[2],
				gUnselectedTextColor[3], gUnselectedTextAlpha)
		end
	end
	ListManager_fnMoveCursor(Dest, Layout)
	-- scrollbar thumb, in rows
	if Dest.sliderfg then
		local cols = Layout.bfm_cols
		local rowsAll = math.max(1, math.ceil(count / cols))
		local first = (F - 1) / cols
		local shown = math.min(Layout.bfm_rows, rowsAll)
		local H = Layout.slider_bot - Layout.slider_top
		local top = Layout.slider_top + H * (first / rowsAll)
		local bot = math.max(Layout.slider_top + H * ((first + shown) / rowsAll), top + 6)
		Dest.fSliderYTop = (top - Layout.slider_top) / H
		Dest.fSliderYBot = (bot - Layout.slider_top) / H
		IFImage_fnSetTexturePos(Dest.sliderfg, 0, top, gListboxSliderWidth, bot)
	end
	if Layout.CursorIdx then
		gCurListboxLayout = Layout
	end
end

-- Cursor (selected) and hilight (under the mouse) go to the item's cell.
local function bfmenu_GridCursor(Dest, Layout)
	local pitch = Layout.yHeight + Layout.ySpacing
	local function place(obj, idx, dy)
		local o = idx - Layout.FirstShownIdx
		if o < 0 or o >= Layout.showcount then
			IFObj_fnSetVis(obj, nil)
			return
		end
		local col, row = bfmenu_GridCell(Layout, o)
		IFObj_fnSetVis(obj, 1)
		IFObj_fnSetPos(obj, obj.x2 + col * Layout.bfm_colW, Layout.yTop + row * pitch + dy)
	end
	if Dest.hilight then
		if Layout.CursorIdx and Layout.CursorIdx ~= Layout.SelectedIdx then
			place(Dest.hilight, Layout.CursorIdx, (Layout.hilight_offset_y or 0) + 4)
		else
			IFObj_fnSetVis(Dest.hilight, nil)
		end
	end
	if Layout.SelectedIdx then
		place(Dest.cursor, Layout.SelectedIdx, 4)
	end
end

local function bfmenu_GridHook(name, gridFn)
	local orig = _G[name]
	if not orig or orig == _G["bfmenu_" .. name .. "_hook"] then return end
	local hook = function(Dest, Source, Layout, a, b)
		local L = Layout or (Dest and Dest.Layout)
		if L and L.bfm_cols then
			return gridFn(Dest, Source or Dest.Contents, L, a, b, orig)
		end
		return orig(Dest, Source, Layout, a, b)
	end
	_G["bfmenu_" .. name .. "_hook"] = hook
	_G[name] = hook
end
bfmenu_GridHook("ListManager_fnAutoscroll", bfmenu_GridAutoscroll)
bfmenu_GridHook("ListManager_fnFillContents", bfmenu_GridFill)
-- up / down arrows move a whole row
local function bfmenu_GridNav(dir)
	return function(Dest, Source, Layout)
		local n = table.getn(Source)
		local sel = (Layout.SelectedIdx or 1) + dir * Layout.bfm_cols
		if sel >= 1 and sel <= n then
			ifelm_shellscreen_fnPlaySound("shell_select_change")
			Layout.SelectedIdx = sel
			ListManager_fnAutoscroll(Dest, Source, Layout)
		end
	end
end
bfmenu_GridHook("ListManager_fnNavUp", bfmenu_GridNav(-1))
bfmenu_GridHook("ListManager_fnNavDown", bfmenu_GridNav(1))
if ListManager_fnMoveCursor and ListManager_fnMoveCursor ~= bfmenu_MoveCursor_hook then
	bfmenu_MoveCursor_orig = ListManager_fnMoveCursor
	bfmenu_MoveCursor_hook = function(Dest, Layout)
		if Layout and Layout.bfm_cols then
			return bfmenu_GridCursor(Dest, Layout)
		end
		return bfmenu_MoveCursor_orig(Dest, Layout)
	end
	ListManager_fnMoveCursor = bfmenu_MoveCursor_hook
end

-- Turn an already built list (ListManager_fnInitList done, screen not yet
-- added) into a grid filling a window W x H: as many rows as fit, as many
-- columns of at least minColW as fit. Returns the column count (nil: left
-- alone). Worked out afresh each time: both Instant Action screens build
-- their map list from the one shared ifs_mspc_MapList_layout.
function bfmenu_MakeGrid(Dest, Layout, W, H, minColW)
	if Dest.bfm_grid then return nil end
	local A = W - 24 -- item area (the list keeps 24 for its scrollbar)
	local cols = math.floor(A / minColW)
	if cols < 2 then return nil end
	local pitch = Layout.yHeight + Layout.ySpacing
	local rows = math.floor((H - 26) / pitch)
	local colW = A / cols
	Layout.width = colW
	Layout.showcount = rows * cols
	Layout.scrollby = cols * math.max(1, math.floor(rows * 0.5))
	Layout.yTop = (rows * pitch) * -0.5 + Layout.yHeight * 0.5
	ListManager_fnInitList(Dest, Layout)
	Layout.bfm_cols, Layout.bfm_rows, Layout.bfm_colW = cols, rows, colW

	gButtonWindow_fnSetSize(Dest, W, H)
	local t = Dest.titleBarElement
	if t then -- as NewButtonWindow places it
		t.x = W * -0.5 - 2
		t.textw = W
		t.bg_width = W - 26
	end

	local x0 = (Layout.x or 0) - gListboxSliderWidth * 0.5 -- where InitList centred things
	local left = x0 - cols * colW * 0.5
	local i
	for i = 1, Layout.showcount do
		local col, row = bfmenu_GridCell(Layout, i - 1)
		local item = Dest[i]
		item.x = (item.x or 0) + left + (col + 0.5) * colW - x0
		item.y = (item.y or 0) + (row - (i - 1)) * pitch
	end
	Dest.cursor.x2 = left + 0.5 * colW
	if Dest.hilight then Dest.hilight.x2 = Dest.cursor.x2 end
	if Dest.sliderbg then
		Layout.slider_bot = Layout.slider_top + rows * pitch
		local sx = x0 + cols * colW * 0.5
		Dest.sliderbg.x = sx
		Dest.sliderbg.localpos_b = Layout.slider_bot
		Dest.sliderbg.fHotspotH = Layout.slider_bot - Layout.slider_top
		if Dest.sliderfg then Dest.sliderfg.x = sx end
	end
	Dest.bfm_grid = 1
	return cols
end

-- Narrow an already built (not yet added) edit box: its frame, hotspot,
-- and the text and cursor inside, which keep their left inset.
function bfmenu_ResizeEditbox(b, w)
	local old = b.width or w
	gButtonWindow_fnSetSize(b, w, b.height)
	b.w = w
	b.fHotspotX, b.fHotspotW = w * -0.5, w
	local shift = (old - w) * 0.5
	local k
	for _, k in ipairs({ "showtext", "cursor" }) do
		local t = b[k]
		if t then
			t.x = (t.x or 0) + shift
			t.textw = w + (b.text_offset_width or -26)
		end
	end
	if b.cursor then b.cursor.xLeft = b.cursor.x end
	if b.MaxLen then b.MaxLen = b.MaxLen - (old - w) end
end

-- Rebuild an already built (not yet added) list window at a new size.
function bfmenu_ResizeList(Dest, Layout, W, H)
	local pitch = Layout.yHeight + Layout.ySpacing
	local rows = math.floor((H - 26) / pitch)
	local oldH = Dest.height or H
	Layout.width = W - 24
	Layout.showcount = rows
	Layout.yTop = (rows * pitch) * -0.5 + Layout.yHeight * 0.5
	gButtonWindow_fnSetSize(Dest, W, H)
	local t = Dest.titleBarElement
	if t then
		t.x = W * -0.5 - 2
		t.y = (t.y or 0) + (oldH - H) * 0.5
		t.textw = W
		t.bg_width = W - 26
	end
	ListManager_fnInitList(Dest, Layout)
end

-------------------------------------------------------------------------------
-- Instant Action / Create game, widescreen ("design C")
-------------------------------------------------------------------------------
-- Instant Action (ifs_missionselect; the 1.3 patch builds it from the same
-- functions) and Create game (ifs_missionselect_pcMulti) are 4:3 screens in
-- compatibility mode. On a wide screen they get a layout of their own:
--   rows across the top: Mode and Era checkboxes, then the settings tabs
--   the map list as a grid over most of the width
--   down the right: playlist, its buttons, the description, a big Launch
-- Numbers are menu units across the whole screen from its top left (600
-- tall). Parts anchored at the 4:3 area's left edge (compat) also sit in
-- the safe zone: 4% of the width in, 30 down. Tab rows do not.
local DC = {
	L = 20,                                 -- left margin
	GRID_T = 135, GRID_B = 553, BTN_Y = 568, GRID_MIN_COL = 170,
	PANEL_W = 280, GAP = 17,
	PL_T = 158, PL_B = 408, REM_Y = 427, SETUP_Y = 459, INFO_T = 478, INFO_B = 527,
	LAUNCH_Y = 557, LAUNCH_H = 40,
	CHEAT_H = 26,
}

do
	local k, v
	for k, v in pairs(bfmenu_RowPlaces()) do DC[k] = v end
end

-- (a script of one of the two screens is running, and it gets design C)
local function bfmenu_EraList(this)
	if not custom_BuildEraList then return {} end
	local ok, list = pcall(custom_BuildEraList, this)
	return (ok and type(list) == "table") and list or {}
end

-- A PC button's hotspot, as the game sets it, is btnw wide starting 6 left
-- of its left edge, and sits half a button high above it (the label's
-- origin is the button's top left, and the offsets count from there).
-- The drawn button is btnw + 16 wide, centred. Match the hotspot to that.
-- (Measured in game with bfmenu_DebugHotspots, 1920x1080.)
function bfmenu_FitHotspot(b)
	local l = b and b.label
	if not (l and b.btnw and b.btnh) then return end
	l.fHotspotX, l.fHotspotW = -8, b.btnw + 16
	l.fHotspotY, l.fHotspotH = 0, b.btnh
end

-- Debug: sweep the screen and log where each button's hotspot hits
-- (in the units the engine's mouse uses; unknown, so try two spaces)
function bfmenu_DebugHotspots(this)
	local mb = this.map_buttons or {}
	local list = { "add_btn", "select_btn", "remove_btn", "remove_all_btn", "up_btn", "down_btn",
		"launch_btn", "bfm_setup_save", "bfm_setup_load" }
	local spaces = { { "px", 1920, 1080, 4 } }
	local objs = {}
	local _, name, sp, k, v
	for _, name in ipairs(list) do
		local b = mb[name]
		if b and b.label then table.insert(objs, { name, b.label.cp }) end
	end
	local function tabs(t, pre)
		if type(t) ~= "table" then return end
		for k, v in pairs(t) do
			if type(v) == "table" and v.label and v.label.cp then table.insert(objs, { pre .. k, v.label.cp }) end
		end
	end
	tabs(this._Tabs, "tab:"); tabs(this._Tabs2, "set:")
	for k = 1, table.getn(this.mode_checkbox or {}) do
		for name, v in pairs(this.mode_checkbox[k]) do
			if type(v) == "table" and v.cp then table.insert(objs, { "mode" .. k .. "." .. name, v.cp }) end
		end
	end
	for k, v in ipairs(bfmenu_EraList(this)) do
		if v.box then
			for name, sp in pairs(v.box) do
				if type(sp) == "table" and sp.cp then table.insert(objs, { "era" .. k .. "." .. name, sp.cp }) end
			end
		end
	end
	if this.source_button and this.source_button.label then table.insert(objs, { "source", this.source_button.label.cp }) end
	for _, v in ipairs(objs) do
		local name, cp = v[1], v[2]
		if cp then
			for _, sp in ipairs(spaces) do
				local x0, x1, y0, y1, n = 1e9, -1e9, 1e9, -1e9, 0
				local x, y = 0
				while x <= sp[2] do
					y = 0
					while y <= sp[3] do
						if ScriptCB_IFObj_MouseOver(cp, x, y) then
							n = n + 1
							if x < x0 then x0 = x end
							if x > x1 then x1 = x end
							if y < y0 then y0 = y end
							if y > y1 then y1 = y end
						end
						y = y + sp[4]
					end
					x = x + sp[4]
				end
				if n > 0 then
					print("bfm hotspot " .. name .. " [" .. sp[1] .. "] x " .. x0 .. ".." .. x1 .. " y " .. y0 .. ".." .. y1 .. " (" .. n .. ")")
				end
			end
		end
	end
	print("bfm hotspot sweep done")
end

function bfmenu_DesignCFile()
	local f = bfmenu_CurFile
	return bfmenu_FileCompat and (bfmenu_WideMargin or 0) >= 40
		and (f == "ifs_missionselect_pcmulti" or f == "ifs_missionselect")
end

-- Buttons made while those scripts run: narrower Remove / Remove all, and
-- a big Launch (drawn on its own amber panel, see bfmenu_DesignC).
local DC_BUTTONS = {
	_map_remove = 84,
	_map_remove_all = 96,
}
function bfmenu_EnsurePCButtonHook()
	if not NewPCIFButton or NewPCIFButton == bfmenu_NewPCIFButton_hook then return end
	bfmenu_NewPCIFButton_orig = NewPCIFButton
	bfmenu_NewPCIFButton_hook = function(T)
		if type(T) == "table" and T.tag and bfmenu_DesignCFile() then
			if DC_BUTTONS[T.tag] then
				T.btnw = DC_BUTTONS[T.tag]
			elseif T.tag == "Launch" then
				-- hotspot: offsets from the top left, which sits at -w/2, -h/2
				T.btnw, T.btnh = DC.PANEL_W, DC.LAUNCH_H
				T.font = "gamefont_medium"
				T.halign = "hcenter"
				T.nocreatebackground = 1
				-- (hotspot offsets count from the label's top left; see bfmenu_FitHotspot)
				T.hotspot_x, T.hotspot_y = DC.PANEL_W * 0.5, DC.LAUNCH_H * 0.5
				T.hotspot_width, T.hotspot_height = DC.PANEL_W, DC.LAUNCH_H
				T.ZPos = 200
			end
		end
		local fit = type(T) == "table" and not (T.hotspot_x or T.hotspot_y or T.hotspot_width or T.hotspot_height)
		local b = bfmenu_NewPCIFButton_orig(T)
		if fit then bfmenu_FitHotspot(b) end -- (default hotspot: match the drawn button)
		return b
	end
	NewPCIFButton = bfmenu_NewPCIFButton_hook
end

function bfmenu_DesignC(screen)
	local M = bfmenu_WideMargin or 0
	if M < 40 or not screen.MapListbox or not ifs_mspc_MapList_layout then return end
	local SW = 800 + 2 * M
	local ZX, ZY = SW * 0.04, 30
	local function X(su) return su - M - ZX end
	local function Y(su) return su - ZY end
	local R = SW - DC.L
	local PL = R - DC.PANEL_W          -- right panel's left edge
	local PC = PL + DC.PANEL_W * 0.5   -- and centre
	local GR = PL - DC.GAP             -- grid's right edge
	local k, v, i

	local map = screen.MapListbox
	local gw, gh = GR - DC.L, DC.GRID_B - DC.GRID_T
	map.x, map.y = X(DC.L + gw * 0.5), Y(DC.GRID_T + gh * 0.5)
	if not bfmenu_MakeGrid(map, ifs_mspc_MapList_layout, gw, gh, DC.GRID_MIN_COL) then return end
	if map.titleBarElement then map.titleBarElement.y = -5000 end -- (no "Map" header over the grid)
	screen.bfm_dc = { x0 = X(DC.ROW_X) - 11, zy = ZY, lblX = X(DC.L), rowMax = R - DC.ROW_X }

	-- anything not placed below moves as before: left-hand parts into the
	-- left margin, right-hand ones into the right
	local placed = { MapListbox = 1, ModeListbox = 1, EraListbox = 1, PlayListbox = 1, map_buttons = 1,
		mode_checkbox = 1, InfoboxBot = 1, cheatBorder = 1, cheatBox = 1, cheatOutput = 1,
		option_buttons = 1, _Tabs2 = 1, Map = 1, ProfileNameText = 1, SourceText = 1,
		EditContainer = 1, EditPwdContainer = 1, source_button = 1, source_listbox = 1,
		LoginAsText1 = 1, LoginAsText2 = 1, Gamespy_IconL = 1, Gamespy_IconR = 1 }
	local eras = custom_BuildEraList and custom_BuildEraList(screen) or {}
	for i = 1, table.getn(eras) do
		if eras[i].box then eras[i].box.bfm_era = 1 end
	end
	for k, v in screen do
		if type(v) == "table" and not placed[k] and not v.bfm_wide and not v.bfm_era then
			local left = (v.ScreenRelativeX == 0 or v.ScreenRelativeX == nil) and type(v.x) == "number" and v.x < 150
			if left or v.bfm_settingtabs then
				v.x = (v.x or 0) - M
			elseif v.ScreenRelativeX == 0 and type(v.x) == "number" and v.x >= 300 then
				v.x = v.x + M
			end
		end
	end

	-- Mode / Era: their boxes go (parked off screen), the checkboxes become rows
	if screen.ModeListbox then screen.ModeListbox.x = -3000 end
	-- (and the small map preview, which would sit on the grid)
	if screen.Map then screen.Map.x = -3000 end
	if screen.EraListbox then screen.EraListbox.x = -3000 end
	bfmenu_BuildRows(screen)

	-- Settings: label at the start of the row, tabs placed when made
	local ob = screen.option_buttons
	if ob then
		local fh = (ob.setting and ob.setting.texth) or 19
		ob.x, ob.y = X(DC.L) + 80, Y(DC.SET_Y) - 20 - fh * 0.5
	end
	if screen._Tabs2 then screen._Tabs2.x = -M end

	-- right panel: playlist, its buttons, description, Launch
	local pl = screen.PlayListbox
	if pl and ifs_mspc_PlayList_layout then
		local ph = DC.PL_B - DC.PL_T
		pl.x, pl.y = X(PC), Y(DC.PL_T + ph * 0.5)
		bfmenu_ResizeList(pl, ifs_mspc_PlayList_layout, DC.PANEL_W, ph)
	end
	local mb = screen.map_buttons
	if mb then
		local function put(b, sx, sy)
			if b then b.x, b.y = X(sx) - mb.x, Y(sy) - mb.y end
		end
		-- (a button's background is drawn 16 wider than btnw, centred on the
		-- button's x: measured in game at 1920x1080)
		local function vw(b, d) return ((b and b.btnw) or d) + 16 end
		local function putv(b, cx, cy) put(b, cx, cy) end
		local aw, sw = vw(mb.add_btn, 150), vw(mb.select_btn, 150)
		putv(mb.add_btn, GR - aw * 0.5, DC.BTN_Y)
		putv(mb.select_btn, GR - aw - 10 - sw * 0.5, DC.BTN_Y)
		screen.bfm_dc.btnLeft = GR - aw - 10 - sw
		local rw, raw = vw(mb.remove_btn, 90), vw(mb.remove_all_btn, 104)
		putv(mb.remove_btn, PL + rw * 0.5, DC.REM_Y)
		putv(mb.remove_all_btn, PL + rw + 6 + raw * 0.5, DC.REM_Y)
		put(mb.up_btn, PL + DC.PANEL_W - 45, DC.REM_Y - 10) -- (arrows: x is their left edge)
		put(mb.down_btn, PL + DC.PANEL_W - 20, DC.REM_Y - 10)
		-- Save / Load setup, side by side between Remove and the description
		-- (each opens a list of the saved slots)
		bfmenu_SetupButtons(screen, X(PL) - mb.x, Y(DC.SETUP_Y) - mb.y, DC.PANEL_W,
			(mb.remove_all_btn and mb.remove_all_btn.btnh) or 25)
		local _, k
		for _, k in ipairs({ "add_btn", "select_btn", "remove_btn", "remove_all_btn" }) do
			bfmenu_FitHotspot(mb[k])
		end
		local lb = mb.launch_btn
		if lb and lb.btnw == DC.PANEL_W then
			put(lb, PC, DC.LAUNCH_Y)
			if lb.label then lb.label.bManagedColor = 1 end -- dark text, coloured on Enter
			mb.bfm_launch_bg = NewIFImage {
				x = lb.x, y = lb.y,
				localpos_l = DC.PANEL_W * -0.5, localpos_t = DC.LAUNCH_H * -0.5,
				localpos_r = DC.PANEL_W * 0.5, localpos_b = DC.LAUNCH_H * 0.5,
				texture = "bfm_btn_primary", ZPos = 250, inert = 1,
			}
		end
	end
	local info = screen.InfoboxBot
	if info then
		info.x, info.y = X(PL + 5), Y(DC.INFO_T + 6) -- (its texts sit at x 3, y 0 / 15 / 30)
		local ib = info.InfoListbox
		if ib then
			local ih = DC.INFO_B - DC.INFO_T
			ib.x, ib.y = X(PC) - info.x, Y(DC.INFO_T + ih * 0.5) - info.y
			gButtonWindow_fnSetSize(ib, DC.PANEL_W, ih)
		end
		for i = 1, 3 do
			local t = info["Text" .. i]
			if t and t.textw then t.textw = DC.PANEL_W - 16 end
		end
	end

	-- Create game only: session name / password and Internet / LAN at the
	-- top of the right panel (so the rows stop short of it), and who is
	-- logged in, with the GameSpy logo, at the start of the bottom strip
	local ec, ep = screen.EditContainer, screen.EditPwdContainer
	if ec or ep then screen.bfm_dc.rowMax = GR - DC.ROW_X end
	local bw = DC.PANEL_W - 106
	local function edit(c, box, lbl, cy)
		if not c then return end
		-- (label: right-aligned in a box whose x is its left edge, centre
		-- 19.5 below the container like the edit box's)
		c.ScreenRelativeX, c.ScreenRelativeY = 0, 0
		c.x, c.y = X(PL + 106 + bw * 0.5), Y(cy) - 19.5
		if c[box] then bfmenu_ResizeEditbox(c[box], bw) end
		if c[lbl] then c[lbl].textw, c[lbl].x = 110, bw * -0.5 - 6 - 110 end
	end
	edit(ec, "EditGameName", "EditGameText", DC.MODE_Y)
	edit(ep, "EditPass", "EditPassText", DC.ERA_Y)
	local sb = screen.source_button
	if sb then
		local ox, oy = sb.x, sb.y
		sb.x, sb.y = X(R - ((sb.btnw or 190) + 16) * 0.5), Y(DC.SET_Y)
		local sl = screen.source_listbox -- (its drop-down list goes with it)
		if sl then sl.x, sl.y = sl.x + sb.x - ox, sl.y + sb.y - oy end
	end
	local stripL = DC.L
	local la1, la2 = screen.LoginAsText1, screen.LoginAsText2
	if la1 then
		la1.x, la1.y = X(DC.L), Y(DC.BTN_Y) - 13
		if la2 then la2.x, la2.y = la1.x, la1.y + 12 end
		stripL = DC.L + 150
		for _, k in ipairs({ "Gamespy_IconL", "Gamespy_IconR" }) do
			local g = screen[k] -- (two halves either side of x, bottom at y)
			if g then g.ScreenRelativeX, g.x, g.y = 0, X(stripL + 64), Y(DC.BTN_Y + 16) end
		end
		stripL = stripL + 128 + 12
	end

	-- the 1.3 patch's cheat box: the rest of the strip under the grid, left
	-- of its buttons
	local cb = screen.cheatBorder
	if cb then
		local right = screen.bfm_dc.btnLeft or (GR - 330)
		local cw, cx, cy = right - 12 - stripL, (stripL + right - 12) * 0.5, DC.BTN_Y
		local dx, dy = X(cx) - cb.x, Y(cy) - cb.y
		cb.x, cb.y = cb.x + dx, cb.y + dy
		gButtonWindow_fnSetSize(cb, cw, DC.CHEAT_H)
		if screen.cheatBox then
			screen.cheatBox.x, screen.cheatBox.y = screen.cheatBox.x + dx, screen.cheatBox.y + dy
		end
		local co = screen.cheatOutput
		if co then
			co.textw, co.texth = cw - 20, 20
			co.x, co.y = X(stripL + 10), Y(cy) - 10
		end
	end

	if bfm_GetSetting("debug") == "1" and not screen.bfm_dbgMouse then
		screen.bfm_dbgMouse = 1
		local hm = screen.HandleMouse
		screen.HandleMouse = function(this, mx, my)
			this.bfm_dbgM = (this.bfm_dbgM or 0) + 1
			if math.mod(this.bfm_dbgM, 60) == 1 then print("bfm mouse " .. tostring(mx) .. " " .. tostring(my)) end
			if hm then return hm(this, mx, my) end
			return gIFShellScreenTemplate_fnHandleMouse(this, mx, my)
		end
	end
	local enter, update = screen.Enter, screen.Update
	screen.Enter = function(this, a1, a2)
		local r = enter and enter(this, a1, a2)
		pcall(bfmenu_LayoutRows, this)
		pcall(bfmenu_RowTabs, this)
		local lb = this.map_buttons and this.map_buttons.launch_btn
		if lb and lb.label and lb.label.bManagedColor then
			pcall(IFFlashyText_fnSetTextColor, lb.label, 30, 22, 10)
			pcall(IFObj_fnSetColor, lb.label, 30, 22, 10)
		end
		this.bfm_launchHot = nil
		return r
	end
	screen.Update = function(this, fDt)
		local r = update and update(this, fDt)
		-- (debug=1 in the settings file: log which button the mouse is over,
		-- and once, where each button's hotspot really is)
		if bfm_GetSetting("debug") == "1" then
			if this.CurButton ~= this.bfm_dbgHot then
				this.bfm_dbgHot = this.CurButton
				print("bfm hot: " .. tostring(this.CurButton))
			end
			this.bfm_dbgFrames = (this.bfm_dbgFrames or 0) + 1
			if this.bfm_dbgFrames == 30 then pcall(bfmenu_DebugHotspots, this) end
		end
		local bg = this.map_buttons and this.map_buttons.bfm_launch_bg
		local hot = this.CurButton == "Launch"
		if bg and hot ~= this.bfm_launchHot then
			this.bfm_launchHot = hot
			IFImage_fnSetTexture(bg, hot and "bfm_btn_primary_sel" or "bfm_btn_primary")
		end
		return r
	end
end

-- Instant Action / Create in design C: no map preview movie. The 1.3 patch
-- plays it in a fixed 150x150 spot that lands on the map grid (an "Official
-- Star Wars Battlefront II Map" stamp for stock maps).
if ifelem_shellscreen_fnStartMovie and ifelem_shellscreen_fnStartMovie ~= bfmenu_StartMovie_hook then
	bfmenu_StartMovie_orig = ifelem_shellscreen_fnStartMovie
	bfmenu_StartMovie_hook = function(movieName, loop, nextMovieName, fullscreen, a, b, c, d)
		if not fullscreen and gCurScreenTable and gCurScreenTable.bfm_dc then return end
		return bfmenu_StartMovie_orig(movieName, loop, nextMovieName, fullscreen, a, b, c, d)
	end
	ifelem_shellscreen_fnStartMovie = bfmenu_StartMovie_hook
end

-- Every shell screen's full-screen background comes through this one
-- function (at build time, and from the load screens at runtime): use our
-- plain dark background for all of them.
if ifelem_shellscreen_fnAddBackground and ifelem_shellscreen_fnAddBackground ~= bfmenu_AddBackground_hook then
	bfmenu_AddBackground_orig = ifelem_shellscreen_fnAddBackground
	local addBg = bfmenu_WideCall(function(this) return bfmenu_AddBackground_orig(this, "bfm_bg") end)
	bfmenu_AddBackground_hook = function(this, TextureName)
		if bfm_GetSetting("background") == "original" and TextureName then
			return bfmenu_AddBackground_orig(this, TextureName)
		end
		return addBg(this)
	end
	ifelem_shellscreen_fnAddBackground = bfmenu_AddBackground_hook
end

-- Dim layer behind each screen's contents. Uses our own solid texture
-- (bfm_dim) rather than relying on one from the game's data.
local function bfmenu_AddDim(screen)
	if screen.bfmenu_dim or DIM_ALPHA <= 0 then
		return
	end
	local w, h, v = ScriptCB_GetScreenInfo()
	screen.bfmenu_dim = NewIFImage {
		UseSafezone = 0,
		ZPos = 250, -- in front of the background (255), behind everything else
		ScreenRelativeX = 0.5,
		ScreenRelativeY = 0.5,
		localpos_l = w * -1.0,
		localpos_t = h * -0.5,
		localpos_r = w * 1.0,
		localpos_b = h * 0.5,
		uvs_b = v,
		texture = "bfm_dim",
		alpha = DIM_ALPHA,
		inert = 1,
	}
end

if AddIFScreen ~= bfmenu_AddIFScreen_hook then
	bfmenu_AddIFScreen_orig = AddIFScreen
	bfmenu_AddIFScreen_hook = function(screen, name)
		-- (the old blueprint/starfield art needed a dim layer; our own
		-- background, bfm_bg, is dark already)
		if type(screen) == "table" then
			bfmenu_WrapBack(screen, name)
		end
		if type(screen) == "table" and screen.bg and screen.bg.texture ~= "bfm_bg" then
			bfmenu_AddDim(screen)
		end
		-- GameSpy login and the join list put the online logo (GOG Galaxy,
		-- see TEXTURES) flush with the bottom edge: lift it clear of it.
		-- (Create Game places it in its bottom strip, further down.)
		if type(screen) == "table" and (name == "ifs_mpgs_login" or name == "ifs_mp_sessionlist") then
			local k, g
			for _, k in ipairs({ "Gamespy_IconL", "Gamespy_IconR" }) do
				g = screen[k]
				if g and not g.bfm_lifted then g.y, g.bfm_lifted = (g.y or 0) - 14, 1 end
			end
		end
		-- Options > Game / Online float mid-screen; start them just under
		-- the top bar like Video and Audio (first row ~150px of 1080).
		if type(screen) == "table" then
			if name == "ifs_opt_general" and screen.formcontainergeneral then
				screen.formcontainergeneral.ScreenRelativeY = 0.075
			elseif name == "ifs_opt_mp" and screen.formcontainer then
				screen.formcontainer.ScreenRelativeY = 0.22
			elseif name == "ifs_login" and screen.ProfileBox then
				-- Profile: the panel was 300 tall with empty space at the
				-- bottom. Keep its top (and title) where they are, cut it to
				-- PANEL_H, and lift the difficulty picker (create mode only,
				-- where the name box replaces the profile dropdown) by 30.
				local PANEL_H = 225
				local box = screen.ProfileBox
				local d = (PANEL_H - box.height) / 2
				gButtonWindow_fnSetSize(box, box.width, PANEL_H)
				box.y = (box.y or 0) + d
				if box.titleBarElement then
					box.titleBarElement.y = box.titleBarElement.y - d
				end
				local k, v
				for k, v in pairs({ screen.select_diff, screen.diff_button, screen.diff_listbox }) do
					v.y = v.y - 30
				end
				-- Profile: pull Delete/Cancel, Create and Accept in from the
				-- screen corners into one row under the profile panel
				-- (panel is 300 tall, centred).
				local row = {
					{ screen.Helptext_Delete, -138 }, { screen.Helptext_Back, -138 },
					{ screen.Helptext_Create, 0 }, { screen.Helptext_Accept, 138 },
				}
				local i
				for i = 1, table.getn(row) do
					local b = row[i][1]
					if b then
						b.ScreenRelativeX = 0.5
						b.ScreenRelativeY = 0.5
						b.x = row[i][2]
						b.y = 150 + 30 - 75 -- under the shortened panel
						-- narrower (was 150; drawn ~10 wider than bg_width) so the row fits the 400 panel with gaps
						if b.label then
							b.label.bg_width = 110
							b.label.fHotspotW = 116
						end
					end
				end
			end
		end
		local wasC = bfmenu_Compat
		if type(screen) == "table" and bfmenu_WIDE_S > 1 then
			if bfmenu_FileCompat and not screen.bfm_native then
				screen.bfm_compat = 1
			end
			if not screen.bfm_enterWrapped then
				screen.bfm_enterWrapped = 1
				local enter = screen.Enter
				screen.Enter = function(...)
					bfmenu_Compat = arg[1] and arg[1].bfm_compat
					if enter then return enter(unpack(arg)) end
				end
			end
			bfmenu_Compat = screen.bfm_compat
			if (name == "ifs_missionselect_pcMulti" or name == "ifs_missionselect") and screen.bfm_compat then
				bfmenu_DesignC(screen)
			end
		end
		if type(screen) == "table" and (name == "ifs_missionselect" or name == "ifs_missionselect_pcMulti") then
			bfmenu_PicksHook(screen, name == "ifs_missionselect" and "sp" or "mp")
			bfmenu_EraHook()
		end
		-- GameSpy login: Enter logs in, as clicking "Login to GameSpy ID" does
		-- (the screen's own Enter only stores what was typed in the box).
		if name == "ifs_mpgs_login" and type(screen) == "table" and not screen.bfm_enterLogin then
			screen.bfm_enterLogin = 1
			local keyDown = screen.Input_KeyDown
			screen.Input_KeyDown = function(this, iKey, a, b)
				local btn = this.Helptext_Accept
				if (iKey == 13 or iKey == 10) and not gCurPopup and btn and IFObj_fnGetVis(btn) and this.Input_Accept then
					if keyDown then keyDown(this, iKey, a, b) end -- (stores the boxes' text)
					if gCurEditbox then
						IFEditbox_fnHilight(gCurEditbox, nil)
						gCurEditbox = nil
					end
					this.CurButton = "login"
					this.Input_Accept(this)
					return
				end
				if keyDown then return keyDown(this, iKey, a, b) end
			end
		end
		-- In compatibility mode, parts of the screen with no anchor of their
		-- own (positioned from the screen's top left) start from the left
		-- edge of the centred 4:3 area instead.
		if bfmenu_Compat and bfmenu_WideLeft then
			local k, v
			for k, v in screen do
				if type(v) == "table" and not v.ScreenRelativeX and not v.bfm_wide and v.type ~= "screen" then
					v.ScreenRelativeX = bfmenu_WideLeft
					v.ScreenRelativeY = v.ScreenRelativeY or 0
					v.bfm_wide = 1 -- already placed: no second remap
				end
			end
		end
		local r = bfmenu_AddIFScreen_orig(screen, name)
		bfmenu_Compat = wasC
		local wasF = bfmenu_FileCompat
		bfmenu_FileCompat, bfmenu_Compat = nil, nil
		if name == "ifs_sp_campaign" and not ifs_bfm_sp_home then
			bfmenu_BuildSPHome()
		end
		if name == "ifs_opt_general" and not ifs_bfm_settings and gPCOptionsTabsLayout then
			bfmenu_BuildSettings()
		end
		if name == "ifs_mp_sessionlist" and not ifs_bfm_mp_home and gPCMultiPlayerTabsLayout then
			bfmenu_BuildMPHome()
		end
		bfmenu_FileCompat, bfmenu_Compat = wasF, wasC
		return r
	end
	AddIFScreen = bfmenu_AddIFScreen_hook
	print("custom_gc_11 (menu mod): hooked AddIFScreen")
end

print("custom_gc_11 (menu mod): Exited")
