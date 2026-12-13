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
	bfmenu_WideResults("ScriptCB_IFObj_MouseOver", { 2, 3 })            -- hit x, y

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
		local was = bfmenu_FileCompat
		if type(name) == "string" and string.find(string.lower(name), "^ifs_") then
			bfmenu_FileCompat = not bfmenu_WIDE_NATIVE[string.lower(name)]
		end
		local wasC = bfmenu_Compat
		bfmenu_Compat = bfmenu_FileCompat
		-- pass the arguments through exactly (no padding nils)
		local r = { doFile(unpack(arg)) }
		bfmenu_FileCompat = was
		bfmenu_Compat = wasC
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

gSelectedTextColor = { 242, 184, 75 }     -- amber
gSelectedTextAlpha = 1.0
gUnselectedTextColor = { 243, 237, 228 }  -- soft white
gUnselectedTextAlpha = 0.85
gTitleTextColor = { 242, 184, 75 }
gTitleTextAlpha = 1.0
gButton_MinHilightAlpha = 0.75           -- subtler pulse on the selected button
gButton_MaxHilightAlpha = 1.0

-------------------------------------------------------------------------------
-- Restyling
-------------------------------------------------------------------------------

local function bfmenu_Remap(name)
	if type(name) == "string" then
		local ours = TEXTURES[string.lower(name)]
		if ours then
			return ours
		end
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
	_tab_general = 68, _tab_video = 72, _tab_sound = 73, _tab_controls = 107, _tab_mp = 81,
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

local OPTIONS_ORDER = { "_tab_video", "_tab_controls", "_tab_general", "_tab_sound", "_tab_mp" }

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

if ifelem_tabmanager_DoCreateTabs and ifelem_tabmanager_DoCreateTabs ~= bfmenu_DoCreateTabs_hook then
	bfmenu_DoCreateTabs_orig = ifelem_tabmanager_DoCreateTabs
	bfmenu_DoCreateTabs_hook = function(aLayout)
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
		local tabs = bfmenu_DoCreateTabs_orig(aLayout)
		bfmenu_Compat = wasC
		if wide and type(tabs) == "table" then tabs.bfm_wide = 1 end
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

-------------------------------------------------------------------------------
-- Singleplayer home: concept B mode cards
-------------------------------------------------------------------------------

local CARD_W, CARD_GAP = 236, 14
-- card edges relative to the title line (y = 0): icon above, text below
local CARD_TOP, CARD_BOT = -112, 72
local CARD_H = CARD_BOT - CARD_TOP

local SP_CARDS = {
	{ tag = "bfm_instant", icon = "bfm_icon_instant", string = "ifs.instant.title", screen = "ifs_missionselect",
	  desc = "Any map, era and mode, with your own rules" },
	{ tag = "bfm_gc", icon = "bfm_icon_gc", string = "ifs.meta.title", screen = "ifs_sp_gc_main",
	  desc = "Take the galaxy one planet at a time" },
	{ tag = "bfm_campaign", icon = "bfm_icon_campaign", string = "ifs.sp.campaign", screen = "ifs_sp_campaign",
	  desc = "Story missions, training and saved games" },
}

local MP_CARDS = {
	{ tag = "bfm_join", icon = "bfm_icon_join", string = "ifs.mp.tabs.join", screen = "ifs_mp_sessionlist",
	  desc = "Browse servers and jump into a match" },
	{ tag = "bfm_host", icon = "bfm_icon_host", string = "ifs.mp.tabs.create", screen = "ifs_missionselect_pcMulti",
	  desc = "Pick maps and rules and host your own game" },
	{ tag = "bfm_leader", icon = "bfm_icon_leader", string = "ifs.mp.tabs.leaderboard", screen = "ifs_mp_leaderboard",
	  desc = "See how players rank online" },
}

-- Last-played card per section. Lua state is rebuilt every time the shell
-- loads (after each match), so seed it from the game rules the engine
-- still holds from the match just played; clicks update it afterwards.
bfmenu_Last = { }
do
	local r = ScriptCB_GetGameRules and ScriptCB_GetGameRules()
	if r == "instantaction" then bfmenu_Last.sp = "bfm_instant"
	elseif r == "metagame" then bfmenu_Last.sp = "bfm_gc"
	elseif r == "campaign" then bfmenu_Last.sp = "bfm_campaign"
	elseif r == "mp" then
		if ScriptCB_GetWasHost and ScriptCB_GetWasHost() then
			bfmenu_Last.mp = "bfm_host"
		else
			bfmenu_Last.mp = "bfm_join"
		end
	end
end

function bfmenu_GoSPHome(this)
	gPickedMapList = {}
	ScriptCB_SetIFScreen("ifs_bfm_sp_home")
end

-- Same as the game's own Multiplayer tab, except that it lands on the
-- cards instead of the server list (a host returning to its lobby still
-- goes straight back to it).
function bfmenu_GoMPHome(this)
	gPickedMapList = {}
	if ScriptCB_IsLoggedIn() and ScriptCB_GetAmHost() then
		if ifs_main then ifs_main.option_mp = 1 end
		ScriptCB_SetGameRules("mp")
		ScriptCB_SetIFScreen("ifs_missionselect_pcMulti")
	else
		ScriptCB_SetIFScreen("ifs_bfm_mp_home")
	end
end

-- Multiplayer pages need a login first. Remember which card was picked;
-- the login screen sends you to the server list when done, and we turn
-- that into the picked page.
function bfmenu_MPGo(this, target)
	if target == "ifs_mpgs_login" or ScriptCB_IsLoggedIn() then
		bfmenu_MPPending = nil
		ScriptCB_SetIFScreen(target)
	else
		bfmenu_MPPending = target
		if ifs_mpgs_login then ifs_mpgs_login.enable_autologin = 1 end
		ScriptCB_SetIFScreen("ifs_mpgs_login")
	end
end

if ScriptCB_SetIFScreen and ScriptCB_SetIFScreen ~= bfmenu_SetIFScreen_hook then
	bfmenu_SetIFScreen_orig = ScriptCB_SetIFScreen
	bfmenu_SetIFScreen_hook = function(name)
		if bfmenu_MPPending and name ~= "ifs_mpgs_login" then
			local pending = bfmenu_MPPending
			bfmenu_MPPending = nil
			if name == "ifs_mp_sessionlist" and ScriptCB_IsLoggedIn() then
				name = pending
			end
		end
		return bfmenu_SetIFScreen_orig(name)
	end
	ScriptCB_SetIFScreen = bfmenu_SetIFScreen_hook
end

local function bfmenu_NewButton(dest, tag, str, x, y, w, h, plain)
	dest[tag] = NewRoundIFButton {
		x = x, y = y,
		btnw = w, btnh = h,
		bg_width = w - 10,
		font = gMenuButtonFont,
		nocreatebackground = plain,
		ZPos = 200,
	}
	local b = dest[tag]
	if not plain then
		b.label.bgleft = "bf2_buttons_midleft"
		b.label.bgmid = "bf2_buttons_items_center"
		b.label.bgright = "bf2_buttons_midright"
	end
	b.label.bHotspot = 1
	b.label.fHotspotW = w
	b.label.fHotspotH = h
	b.label.flashy = nil
	b.Flashy = nil
	b.font = nil
	RoundIFButtonLabel_fnSetString(b, str)
	b.tag = tag
	return b
end

-- A "concept B" home screen: a row of mode cards plus one wide bar below.
-- cfg: name, bg, cards, bar = {tag,string,screen}, mainTag, subLayout,
--      onEnter(this), go(this, screen)
function bfmenu_BuildCardHome(cfg)
	local this = NewIFShellScreen {
		bg_texture = cfg.bg,
		music = "shell_soundtrack",
		bNohelptext_backPC = 1,
		buttons = NewIFContainer { ScreenRelativeX = 0.5, ScreenRelativeY = 0.5 },
	}
	local cards = cfg.cards

	local n = table.getn(cards)
	local x0 = -(n - 1) * (CARD_W + CARD_GAP) / 2
	local i
	for i = 1, n do
		local c = cards[i]
		local x = x0 + (i - 1) * (CARD_W + CARD_GAP)
		this.buttons[c.tag .. "_card"] = NewIFImage {
			x = x, y = 0,
			localpos_l = -CARD_W / 2, localpos_t = CARD_TOP,
			localpos_r = CARD_W / 2, localpos_b = CARD_BOT,
			texture = "bfm_card",
			ZPos = 230,
			inert = 1,
		}
		this.buttons[c.tag .. "_card"].bfm_owner = c.tag
		this.buttons[c.tag .. "_card"].bfm_tex = "bfm_card"
		this.buttons[c.tag .. "_icon"] = NewIFImage {
			x = x, y = -64,
			localpos_l = -36, localpos_t = -36,
			localpos_r = 36, localpos_b = 36,
			texture = c.icon,
			ZPos = 210,
			inert = 1,
		}
		this.buttons[c.tag .. "_icon"].bfm_owner = c.tag
		this.buttons[c.tag .. "_icon"].bfm_tex = c.icon
		this.buttons[c.tag .. "_desc"] = NewIFText {
			x = x - CARD_W / 2 + 14, y = 22,
			textw = CARD_W - 28, texth = 60,
			halign = "hcenter", valign = "top",
			font = "gamefont_tiny",
			flashy = 0, nocreatebackground = 1,
			ZPos = 190,
			ustring = ScriptCB_tounicode(c.desc),
			inert = 1,
		}
		this.buttons[c.tag .. "_last"] = NewIFText {
			x = x - CARD_W / 2 + 14, y = CARD_TOP + 8,
			textw = CARD_W - 28, texth = 14,
			halign = "right", valign = "top",
			font = "gamefont_tiny",
			flashy = 0, nocreatebackground = 1,
			ZPos = 190,
			ustring = ScriptCB_tounicode("LAST PLAYED"),
			ColorR = 242, ColorG = 184, ColorB = 75, -- plain text colour (textcolor* is for flashy text)
		}
		local b = bfmenu_NewButton(this.buttons, c.tag, c.string, x, 0, CARD_W, CARD_H, 1)
		-- hotspot offsets count from the button's own top-left corner, which
		-- sits at -w/2, -h/2: leave x alone, shift y so it matches the card
		b.label.fHotspotY = CARD_TOP + CARD_H / 2
		if i > 1 then b.link_left = cards[i - 1].tag end
		if i < n then b.link_right = cards[i + 1].tag end
		b.link_down = cfg.bar.tag
	end
	local cy = CARD_BOT + 30
	local bar = cfg.bar
	this.buttons[bar.tag .. "_card"] = NewIFImage {
		x = x0, y = cy,
		localpos_l = -CARD_W / 2, localpos_t = -17,
		localpos_r = CARD_W / 2, localpos_b = 17,
		texture = "bfm_btn",
		ZPos = 230,
		inert = 1,
	}
	this.buttons[bar.tag .. "_card"].bfm_tex = "bfm_btn"
	this.buttons[bar.tag .. "_card"].bfm_owner = bar.tag
	local cb = bfmenu_NewButton(this.buttons, bar.tag, bar.string, x0, cy, CARD_W, 34, 1)
	cb.link_up = cards[1].tag
	this.CurButton = cards[1].tag

	-- Pick a card or the bar by tag: remember it as last played and go.
	local function pick(this, tag)
		local target = nil
		local k
		for k = 1, table.getn(cards) do
			if tag == cards[k].tag then
				target = cards[k].screen
				bfmenu_Last[cfg.section] = tag
			end
		end
		if tag == bar.tag then target = bar.screen end
		if target then
			ifelm_shellscreen_fnPlaySound(this.acceptSound)
			gPickedMapList = {}
			cfg.go(this, target)
		end
	end

	this.Enter = function(this, bFwd)
		UpdatePCTitleText(this)
		gCurEditbox = nil -- nothing to type into here
		local k
		for k = 1, table.getn(cards) do
			local t = this.buttons[cards[k].tag .. "_last"]
			if t then IFObj_fnSetVis(t, bfmenu_Last[cfg.section] == cards[k].tag) end
		end
		cfg.onEnter(this)
		ifelem_tabmanager_SetSelected(this, gPCMainTabsLayout, cfg.mainTag)
		ifelem_tabmanager_SetSelected(this, cfg.subLayout, "", 1)
		gIFShellScreenTemplate_fnEnter(this, bFwd)
		this.bfm_hot = nil
		SetCurButton(this.CurButton)
	end

	this.Exit = function(this, bFwd)
		gIFShellScreenTemplate_fnLeave(this, bFwd)
	end

	this.Update = function(this, fDt)
		gIFShellScreenTemplate_fnUpdate(this, fDt)
		if this.bfm_hot ~= this.CurButton then
			this.bfm_hot = this.CurButton
			local k, v
			for k, v in pairs(this.buttons) do
				if type(v) == "table" and v.bfm_owner then
					local tex = v.bfm_tex
					if v.bfm_owner == this.CurButton then
						tex = tex .. "_sel"
					end
					IFImage_fnSetTexture(v, tex)
				end
			end
		end
	end

	this.Input_Accept = function(this)
		if ifelem_tabmanager_HandleInputAccept(this, gPCMainTabsLayout)
			or ifelem_tabmanager_HandleInputAccept(this, cfg.subLayout, 1) then
			return
		end
		if gShellScreen_fnDefaultInputAccept(this) then
			return
		end
		pick(this, this.CurButton)
	end

	-- Keys 1/2/3 pick a card; Tab jumps to the other section's cards.
	-- (No "is a text box / popup active" check: these screens have neither,
	-- and other screens can leave gCurEditbox set when you leave them.)
	this.Input_KeyDown = function(this, iKey)
		local n = iKey - 48
		if n >= 1 and n <= table.getn(cards) then
			pick(this, cards[n].tag)
		elseif iKey == 9 and cfg.other then
			ifelm_shellscreen_fnPlaySound(this.acceptSound)
			cfg.other(this)
		end
	end

	this.Input_Back = function(this)
	end

	AddPCTitleText(this)
	ifelem_tabmanager_Create(this, gPCMainTabsLayout, cfg.subLayout)
	_G[cfg.name] = this
	AddIFScreen(this, cfg.name)
	print("custom_gc_11 (menu mod): built " .. cfg.name)
	return this
end

function bfmenu_BuildSPHome()
	bfmenu_BuildCardHome {
		name = "ifs_bfm_sp_home",
		bg = "single_player_campaign",
		cards = SP_CARDS,
		bar = { tag = "bfm_career", string = "ifs.main.career", screen = "ifs_careerstats" },
		mainTag = "_tab_single",
		subLayout = gPCSinglePlayerTabsLayout,
		section = "sp",
		other = function(this) bfmenu_GoMPHome(this) end,
		onEnter = function(this)
			-- same single-player reset the Campaign screen does on entry
			ScriptCB_SetConnectType("wan")
			ScriptCB_CancelLogin()
			ScriptCB_SetConnectType("lan")
			if ifs_sp then ifs_sp.bForSplitScreen = nil end
			ScriptCB_SetSplitscreen(nil)
			ScriptCB_CancelLogin()
			ScriptCB_CloseNetShell(1)
			ScriptCB_SetInNetGame(nil)
			ScriptCB_SetGameRules("instantaction")
		end,
		go = function(this, target)
			ScriptCB_SetIFScreen(target)
		end,
	}
	fnPCMainTabs_Single = bfmenu_GoSPHome

	-- At startup (and after leaving a match) the game pushes the Campaign
	-- screen; land on the mode cards instead. Not when returning from
	-- training or resuming a saved campaign: Campaign handles those.
	if ifs_movietrans_PushScreen and ifs_movietrans_PushScreen ~= bfmenu_PushScreen_hook then
		bfmenu_PushScreen_orig = ifs_movietrans_PushScreen
		bfmenu_PushScreen_hook = function(nextScreen)
			if nextScreen == ifs_sp_campaign and ifs_bfm_sp_home
				and not ScriptCB_GetInTrainingMission()
				and not ScriptCB_IsCampaignStateSaved() then
				nextScreen = ifs_bfm_sp_home
			end
			return bfmenu_PushScreen_orig(nextScreen)
		end
		ifs_movietrans_PushScreen = bfmenu_PushScreen_hook
	end
end

function bfmenu_BuildMPHome()
	bfmenu_BuildCardHome {
		name = "ifs_bfm_mp_home",
		bg = "iface_bg_1",
		cards = MP_CARDS,
		bar = { tag = "bfm_account", string = "ifs.mp.tabs.gamespy", screen = "ifs_mpgs_login" },
		mainTag = "_tab_multi",
		subLayout = gPCMultiPlayerTabsLayout,
		section = "mp",
		other = function(this) bfmenu_GoSPHome(this) end,
		onEnter = function(this)
			if ifs_main then ifs_main.option_mp = 1 end
			ScriptCB_SetGameRules("mp")
		end,
		go = bfmenu_MPGo,
	}
	fnPCMainTabs_Multi = bfmenu_GoMPHome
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
				arg[i] = sub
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

-- Esc on a Singleplayer / Multiplayer page goes back to that section's
-- cards (saving the profile first if it changed, as the pages themselves
-- do). Only when the page is at its top level: otherwise (a popup, a
-- password box, the second page of map select) Esc keeps its usual job.
function bfmenu_BackHome(home)
	ifelm_shellscreen_fnPlaySound("shell_menu_exit")
	if ScriptCB_IsCurProfileDirty() and ifs_saveop then
		local idx = 1 + ScriptCB_GetPrimaryController()
		local done = function() ScriptCB_SetIFScreen(home) end
		ifs_saveop.doOp = "SaveProfile"
		ifs_saveop.OnSuccess = done
		ifs_saveop.OnCancel = done
		ifs_saveop.saveName = ScriptCB_GetProfileName(idx)
		ifs_saveop.saveProfileNum = idx
		ifs_movietrans_PushScreen(ifs_saveop)
	else
		ScriptCB_SetIFScreen(home)
	end
end

local BACK_HOME = {
	ifs_sp_campaign = { home = "ifs_bfm_sp_home" },
	ifs_sp_gc_main = { home = "ifs_bfm_sp_home" },
	ifs_missionselect = { home = "ifs_bfm_sp_home", top = function(this) return (this.iPage or 0) == 0 end },
	ifs_careerstats = { home = "ifs_bfm_sp_home" },
	ifs_mp_sessionlist = { home = "ifs_bfm_mp_home", top = function(this) return not this.bPasswordMode end },
	ifs_missionselect_pcMulti = { home = "ifs_bfm_mp_home", top = function(this) return (this.iPage or 0) == 0 end },
	ifs_mpgs_login = { home = "ifs_bfm_mp_home", top = function(this) return not this.bPasswordState end },
	ifs_mpgs_friends = { home = "ifs_bfm_mp_home" },
	ifs_mp_leaderboard = { home = "ifs_bfm_mp_home" },
}

-- On PC, Esc does not arrive as Input_Back: screens get it as a key press
-- (Input_KeyDown with key 27), as the Profile screen's own code shows.
local function bfmenu_WrapBack(screen, name)
	local e = BACK_HOME[name]
	if not e or screen.bfmenu_back then
		return
	end
	local orig = screen.Input_KeyDown
	screen.bfmenu_back = 1
	screen.Input_KeyDown = function(this, iKey, a, b)
		if iKey == 27 and not gCurPopup and not gCurEditbox and _G[e.home]
			and (not e.top or e.top(this)) then
			if e.home == "ifs_bfm_mp_home" then bfmenu_MPPending = nil end
			bfmenu_BackHome(e.home)
			return
		end
		if orig then
			return orig(this, iKey, a, b)
		end
	end
end

-- Every shell screen's full-screen background comes through this one
-- function (at build time, and from the load screens at runtime): use our
-- plain dark background for all of them.
if ifelem_shellscreen_fnAddBackground and ifelem_shellscreen_fnAddBackground ~= bfmenu_AddBackground_hook then
	bfmenu_AddBackground_orig = ifelem_shellscreen_fnAddBackground
	local addBg = bfmenu_WideCall(function(this) return bfmenu_AddBackground_orig(this, "bfm_bg") end)
	bfmenu_AddBackground_hook = function(this, TextureName)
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
