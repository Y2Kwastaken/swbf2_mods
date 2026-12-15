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
-- Settings
-------------------------------------------------------------------------------
-- Menu scripts cannot open files. The optional dinput8.dll that ships with
-- the mod adds bfm_LoadSettings() / bfm_SaveSettings(text), which read and
-- write GameData\Modern_Shell_UI.cfg (lines of key=value). Without the DLL
-- the defaults are used and nothing is saved.
bfm_SettingDefaults = bfm_SettingDefaults or {}
bfm_SettingDefaults.version = "1"
bfm_SettingDefaults.accent = "amber"
bfm_SettingDefaults.start = "cards"
bfm_SettingDefaults.background = "modern"
bfm_SettingDefaults.remember = "on"
bfm_SettingDefaults.hud = "70"
bfm_SettingDefaults.hudbg = "off"
bfm_Settings = bfm_Settings or {}

function bfm_CanSaveSettings()
	return type(bfm_LoadSettings) == "function" and type(bfm_SaveSettings) == "function"
end

function bfm_GetSetting(key)
	local v = bfm_Settings[key]
	if v == nil then v = bfm_SettingDefaults[key] end
	return v
end

function bfm_ReadSettings()
	bfm_Settings = {}
	if not bfm_CanSaveSettings() then return end
	local ok, text = pcall(bfm_LoadSettings)
	if not ok or type(text) ~= "string" then return end
	local line
	for line in string.gfind(text, "[^\r\n]+") do
		local _, _, k, v = string.find(line, "^%s*([%w_]+)%s*=%s*(.-)%s*$")
		if k then bfm_Settings[k] = v end
	end
end

function bfm_WriteSettings()
	if not bfm_CanSaveSettings() then return false end
	local keys, k, v = {}
	for k, v in pairs(bfm_SettingDefaults) do table.insert(keys, k) end
	for k, v in pairs(bfm_Settings) do
		if bfm_SettingDefaults[k] == nil then table.insert(keys, k) end
	end
	table.sort(keys)
	local out = "# Modern Shell UI settings (changed from the menu's Settings page)\n"
	local _
	for _, k in ipairs(keys) do out = out .. k .. "=" .. tostring(bfm_GetSetting(k)) .. "\n" end
	local ok, res = pcall(bfm_SaveSettings, out)
	return ok and res == "ok"
end

function bfm_SetSetting(key, value)
	bfm_Settings[key] = value
	return bfm_WriteSettings()
end

bfm_ReadSettings()
print("custom_gc_11 (menu mod): settings " .. (bfm_CanSaveSettings() and "can be saved" or "cannot be saved (no dinput8.dll)"))
if bfm_CanSaveSettings() and next(bfm_Settings) == nil then bfm_WriteSettings() end

-- Accent colour (Options > Modern UI). Textures that carry the accent come
-- in one set per colour: bfm_x (amber), bfmb_x, bfmg_x, bfmr_x. build.sh
-- fills BFM_ACCENT_TEX with the names that have variants.
BFM_ACCENT_TEX = {}
BFM_ACCENTS = {
	amber = { prefix = "bfm_",  text = { 242, 184, 75 } },
	blue  = { prefix = "bfmb_", text = { 110, 180, 250 } },
	green = { prefix = "bfmg_", text = { 120, 210, 128 } },
	red   = { prefix = "bfmr_", text = { 240, 110, 98 } },
}
bfm_Accent = BFM_ACCENTS[bfm_GetSetting("accent")] or BFM_ACCENTS.amber

function bfmenu_AccentTex(name)
	if bfm_Accent.prefix ~= "bfm_" and BFM_ACCENT_TEX[name] then
		return bfm_Accent.prefix .. string.sub(name, 5)
	end
	return name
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
		if name == "popup_prompt" and bfmenu_MakeSlotPopup then
			local ok, err = pcall(bfmenu_MakeSlotPopup)
			if not ok then print("bfm: slot list not made: " .. tostring(err)) end
			ok, err = pcall(bfmenu_MakeNamePopup)
			if not ok then print("bfm: name window not made: " .. tostring(err)) end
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

gSelectedTextColor = { bfm_Accent.text[1], bfm_Accent.text[2], bfm_Accent.text[3] } -- amber by default
gSelectedTextAlpha = 1.0
gUnselectedTextColor = { 243, 237, 228 }  -- soft white
gUnselectedTextAlpha = 0.85
gTitleTextColor = { bfm_Accent.text[1], bfm_Accent.text[2], bfm_Accent.text[3] }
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
			ColorR = bfm_Accent.text[1], ColorG = bfm_Accent.text[2], ColorB = bfm_Accent.text[3], -- (textcolor* is for flashy text)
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
		-- Settings > Start screen = Instant Action: go on through, once
		if cfg.section == "sp" and bfmenu_AutoInstant then
			bfmenu_AutoInstant = nil
			pick(this, "bfm_instant")
			return
		end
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
				if bfm_GetSetting("start") == "instant" then bfmenu_AutoInstant = 1 end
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

-------------------------------------------------------------------------------
-- Options > Modern UI: the mod's own settings
-------------------------------------------------------------------------------
BFM_SETTING_ROWS = {
	{ key = "accent", label = "Accent colour", restart = 1,
	  values = { "amber", "blue", "green", "red" }, names = { "Amber", "Blue", "Green", "Red" } },
	{ key = "start", label = "Start screen",
	  values = { "cards", "instant" }, names = { "Mode cards", "Instant Action" } },
	{ key = "background", label = "Background", restart = 1,
	  values = { "modern", "original" }, names = { "Modern", "Original" } },
	{ key = "remember", label = "Remember map picks",
	  values = { "on", "off" }, names = { "On", "Off" } },
	{ key = "hud", label = "HUD size (in game)",
	  values = { "100", "85", "70" }, names = { "100%", "85%", "70%" } },
	{ key = "hudbg", label = "HUD blue panels (in game)",
	  values = { "off", "on" }, names = { "Off", "On" } },
}

local function bfmenu_SettingName(row)
	local v, i = bfm_GetSetting(row.key)
	for i = 1, table.getn(row.values) do
		if row.values[i] == v then return row.names[i], i end
	end
	return row.names[1], 1
end

function bfmenu_BuildSettings()
	local ROW_Y0, ROW_DY, VAL_X, VAL_W = -150, 54, 110, 260
	local this = NewIFShellScreen {
		bg_texture = "iface_bg_1",
		music = "shell_soundtrack",
		bNohelptext_backPC = 1,
		buttons = NewIFContainer { ScreenRelativeX = 0.5, ScreenRelativeY = 0.5 },
	}
	this.bfm_native = 1
	local rows = BFM_SETTING_ROWS
	local n = table.getn(rows)
	local i
	this.buttons.title = NewIFText {
		x = -330, y = ROW_Y0 - 70, textw = 660, texth = 30,
		halign = "left", valign = "vcenter", font = "gamefont_medium",
		flashy = 0, nocreatebackground = 1, inert = 1,
		ustring = ScriptCB_tounicode("Modern Shell UI"),
	}
	for i = 1, n do
		local r = rows[i]
		local y = ROW_Y0 + (i - 1) * ROW_DY
		local tag = "bfm_set_" .. r.key
		this.buttons[tag .. "_lbl"] = NewIFText {
			x = -330, y = y - 15, textw = 300, texth = 30,
			halign = "left", valign = "vcenter", font = "gamefont_small",
			flashy = 0, nocreatebackground = 1, inert = 1,
			ustring = ScriptCB_tounicode(r.label),
		}
		this.buttons[tag .. "_card"] = NewIFImage {
			x = VAL_X, y = y,
			localpos_l = -VAL_W / 2, localpos_t = -17, localpos_r = VAL_W / 2, localpos_b = 17,
			texture = "bfm_btn", ZPos = 230, inert = 1,
		}
		this.buttons[tag .. "_card"].bfm_owner = tag
		this.buttons[tag .. "_card"].bfm_tex = "bfm_btn"
		local b = bfmenu_NewButton(this.buttons, tag, "common.none", VAL_X, y, VAL_W, 34, 1)
		b.label.string = nil
		b.label.ustring = ScriptCB_tounicode((bfmenu_SettingName(r)))
		b.bfm_row = r
		if i > 1 then b.link_up = "bfm_set_" .. rows[i - 1].key end
		if i < n then b.link_down = "bfm_set_" .. rows[i + 1].key end
	end
	this.buttons.note = NewIFText {
		x = -330, y = ROW_Y0 + n * ROW_DY - 6, textw = 660, texth = 60,
		halign = "left", valign = "top", font = "gamefont_tiny",
		flashy = 0, nocreatebackground = 1, inert = 1,
		ustring = ScriptCB_tounicode(""),
	}
	this.CurButton = "bfm_set_" .. rows[1].key

	local function refresh(this, msg)
		local k
		for k = 1, n do
			local b = this.buttons["bfm_set_" .. rows[k].key]
			if b then RoundIFButtonLabel_fnSetUString(b, ScriptCB_tounicode((bfmenu_SettingName(rows[k])))) end
		end
		if not msg then
			if bfm_CanSaveSettings() then
				msg = "Click a setting, or use Left / Right, to change it. Saved to GameData\\Modern_Shell_UI.cfg."
			else
				msg = "Settings can't be saved: dinput8.dll from Modern Shell UI is missing from GameData. Changes last until the game closes."
			end
		end
		IFText_fnSetUString(this.buttons.note, ScriptCB_tounicode(msg))
	end

	local function step(this, dir)
		local b = this.buttons[this.CurButton or ""]
		local r = b and b.bfm_row
		if not r then return end
		local _, idx = bfmenu_SettingName(r)
		local cnt = table.getn(r.values)
		idx = math.mod(idx - 1 + dir + cnt, cnt) + 1
		local saved = bfm_SetSetting(r.key, r.values[idx])
		ifelm_shellscreen_fnPlaySound(this.acceptSound)
		local msg = nil
		if not bfm_CanSaveSettings() then
			msg = "Changed for now, not saved: dinput8.dll from Modern Shell UI is missing from GameData."
		elseif not saved then
			msg = "Couldn't write GameData\\Modern_Shell_UI.cfg."
		elseif r.restart then
			msg = "Saved. " .. r.label .. " changes the next time the game starts."
		else
			msg = "Saved."
		end
		refresh(this, msg)
	end

	this.Enter = function(this, bFwd)
		UpdatePCTitleText(this)
		gCurEditbox = nil
		ifelem_tabmanager_SetSelected(this, gPCMainTabsLayout, "_tab_options")
		ifelem_tabmanager_SetSelected(this, gPCOptionsTabsLayout, "_tab_bfm", 1)
		gIFShellScreenTemplate_fnEnter(this, bFwd)
		refresh(this)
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
					IFImage_fnSetTexture(v, v.bfm_owner == this.CurButton and (v.bfm_tex .. "_sel") or v.bfm_tex)
				end
			end
		end
	end

	this.Input_Accept = function(this)
		if ifelem_tabmanager_HandleInputAccept(this, gPCMainTabsLayout)
			or ifelem_tabmanager_HandleInputAccept(this, gPCOptionsTabsLayout, 1) then
			return
		end
		if gShellScreen_fnDefaultInputAccept(this) then
			return
		end
		step(this, 1)
	end

	this.Input_GeneralLeft = function(this)
		local b = this.buttons[this.CurButton or ""]
		if b and b.bfm_row then step(this, -1) end
	end
	this.Input_GeneralRight = function(this)
		local b = this.buttons[this.CurButton or ""]
		if b and b.bfm_row then step(this, 1) end
	end

	this.Input_Back = function(this)
	end

	AddPCTitleText(this)
	ifelem_tabmanager_Create(this, gPCMainTabsLayout, gPCOptionsTabsLayout)
	ifs_bfm_settings = this
	AddIFScreen(this, "ifs_bfm_settings")
	print("custom_gc_11 (menu mod): built ifs_bfm_settings")
	return this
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
	L = 20, ROW_X = 88,                     -- left margin; first item of a row
	MODE_Y = 54, ERA_Y = 82, SET_Y = 112,   -- row centres (one line each)
	ROWS_T = 40, ROWS_B = 92,               -- where Mode / Era lines go when they need more
	TAB_W = 84, TAB_GAP = 6,
	GRID_T = 135, GRID_B = 553, BTN_Y = 568, GRID_MIN_COL = 170,
	PANEL_W = 280, GAP = 17,
	PL_T = 158, PL_B = 408, REM_Y = 427, SETUP_Y = 459, INFO_T = 478, INFO_B = 527,
	LAUNCH_Y = 557, LAUNCH_H = 40,
	CHEAT_H = 26,
}

-- (a script of one of the two screens is running, and it gets design C)
-------------------------------------------------------------------------------
-- Instant Action / Create: remembered picks and a saved setup
-------------------------------------------------------------------------------
-- A "picks" string holds the ticked modes and eras and the playlist:
--   m=<mode keys>;e=<era keys>;p=<entry>/<entry>/...
-- entry = Map:mapluafile:SideChar:Team1:Team2, each part %XX-escaped.
-- Kept in the settings file as sp_last / mp_last (Remember map picks) and
-- setup (Save / Load setup, shared by both screens).
local function bfmenu_Esc(v)
	return (string.gsub(tostring(v or ""), "([^%w%._%-])",
		function(c) return string.format("%%%02X", string.byte(c)) end))
end
local function bfmenu_Unesc(v)
	return (string.gsub(v or "", "%%(%x%x)", function(h) return string.char(tonumber(h, 16)) end))
end
local function bfmenu_Split(str, sep)
	local out, piece = {}
	for piece in string.gfind((str or "") .. sep, "([^" .. sep .. "]*)" .. sep) do
		table.insert(out, piece)
	end
	return out
end

local function bfmenu_EraList(this)
	if not custom_BuildEraList then return {} end
	local ok, list = pcall(custom_BuildEraList, this)
	return (ok and type(list) == "table") and list or {}
end

function bfmenu_PicksGet(this)
	local modes, eras, maps = {}, {}, {}
	local i, e, _
	for i = 1, table.getn(this.mode_checkbox or {}) do
		local m = this.mode_checkbox[i]
		if m.bChecked and m.key then table.insert(modes, bfmenu_Esc(m.key)) end
	end
	for _, e in ipairs(bfmenu_EraList(this)) do
		if e.bool and e.key then table.insert(eras, bfmenu_Esc(e.key)) end
	end
	for _, e in ipairs(gPickedMapList or {}) do
		if type(e) == "table" and type(e.Map) == "string" and not e.bIsRemoveAll then
			table.insert(maps, bfmenu_Esc(e.Map) .. ":" .. bfmenu_Esc(e.mapluafile) .. ":"
				.. bfmenu_Esc(e.SideChar) .. ":"
				.. (type(e.Team1) == "string" and bfmenu_Esc(e.Team1) or "") .. ":"
				.. (type(e.Team2) == "string" and bfmenu_Esc(e.Team2) or ""))
		end
	end
	return "m=" .. table.concat(modes, ",") .. ";e=" .. table.concat(eras, ",")
		.. ";p=" .. table.concat(maps, "/")
end

-- Put picks back. Maps no longer in this screen's list are skipped.
-- Returns how many playlist entries were restored and skipped.
function bfmenu_PicksSet(this, str)
	if type(str) ~= "string" or str == "" then return 0, 0 end
	local parts, _, kv = {}
	for _, kv in ipairs(bfmenu_Split(str, ";")) do
		local _, _, k, v = string.find(kv, "^(%a)=(.*)$")
		if k then parts[k] = v end
	end
	local want, k = {}
	for _, k in ipairs(bfmenu_Split(parts.m or "", ",")) do if k ~= "" then want[bfmenu_Unesc(k)] = 1 end end
	local i
	for i = 1, table.getn(this.mode_checkbox or {}) do
		local m = this.mode_checkbox[i]
		m.bChecked = want[m.key]
		if m.checkbox then IFImage_fnSetTexture(m.checkbox, m.bChecked and "check_yes" or "check_no") end
	end
	want = {}
	for _, k in ipairs(bfmenu_Split(parts.e or "", ",")) do if k ~= "" then want[bfmenu_Unesc(k)] = 1 end end
	local e
	for _, e in ipairs(bfmenu_EraList(this)) do
		if e.SetBool then e.SetBool(want[e.key]) end
		if e.box and e.box.Check_Era then IFImage_fnSetTexture(e.box.Check_Era, want[e.key] and "check_yes" or "check_no") end
	end
	-- playlist: copy dnldable / change from the map's own list entry
	local byLua = {}
	for _, e in ipairs(missionselect_listbox_contents or {}) do
		if type(e) == "table" and e.mapluafile then byLua[e.mapluafile] = e end
	end
	local list, skipped, entry = {}, 0
	for _, entry in ipairs(bfmenu_Split(parts.p or "", "/")) do
		if entry ~= "" then
			local f = bfmenu_Split(entry, ":")
			local src = byLua[bfmenu_Unesc(f[2])]
			if src and f[1] ~= "" then
				table.insert(list, {
					Map = bfmenu_Unesc(f[1]), mapluafile = src.mapluafile,
					dnldable = src.dnldable, change = src.change, Side = 1,
					SideChar = (f[3] or "") ~= "" and bfmenu_Unesc(f[3]) or nil,
					Team1 = (f[4] or "") ~= "" and bfmenu_Unesc(f[4]) or nil,
					Team2 = (f[5] or "") ~= "" and bfmenu_Unesc(f[5]) or nil,
				})
			else
				skipped = skipped + 1
			end
		end
	end
	local max = this.iMaxMissions or 50
	while table.getn(list) > max do table.remove(list); skipped = skipped + 1 end
	gPickedMapList = list
	if ifs_mspc_PlayList_layout then
		local n = table.getn(list)
		ifs_mspc_PlayList_layout.FirstShownIdx = 1
		ifs_mspc_PlayList_layout.SelectedIdx = n > 0 and n or nil
		ifs_mspc_PlayList_layout.CursorIdx = nil
		if this.PlayListbox then ListManager_fnFillContents(this.PlayListbox, gPickedMapList, ifs_mspc_PlayList_layout) end
	end
	return table.getn(list), skipped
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

-- Saved setups: BFM_SETUP_SLOTS slots, each with a name, kept in the
-- settings file as setupN (a picks string) and setupN_name (escaped);
-- setup_slot is the one picked. (v1.2's single "setup" becomes slot 1.)
BFM_SETUP_SLOTS = 3
BFM_SETUP_BTNS = { "bfm_setup_save", "bfm_setup_load" }
BFM_SETUP_TEXT = { bfm_setup_save = "Save setup", bfm_setup_load = "Load setup" }
if bfm_Settings.setup and not bfm_Settings.setup1 then
	bfm_Settings.setup1 = bfm_Settings.setup
	bfm_Settings.setup = nil
	bfm_WriteSettings()
end

-- the slot last saved or loaded (the list starts on it)
function bfmenu_SetupSlot()
	local n = tonumber(bfm_Settings.setup_slot or "") or 1
	if n < 1 or n > BFM_SETUP_SLOTS then n = 1 end
	return math.floor(n)
end

function bfmenu_SetupName(slot)
	return bfmenu_Unesc(bfm_Settings["setup" .. slot .. "_name"] or "")
end

function bfmenu_SetupLabel(this, tag)
	local b = this.map_buttons and this.map_buttons[tag]
	if b then RoundIFButtonLabel_fnSetUString(b, ScriptCB_tounicode(BFM_SETUP_TEXT[tag] or "")) end
end

-- The slot list: a popup made like the game's own (popup_ab), once the
-- game's popups exist. fnDone(slot) with 1..3, or nil on Cancel / Esc.
BFM_SLOT_LAYOUT = nil
function bfmenu_MakeSlotPopup()
	if bfm_SlotPopup or not (NewPopup and AddVerticalButtons and CreatePopupInC and NewIFContainer) then return end
	local list, i = {}
	for i = 1, BFM_SETUP_SLOTS do table.insert(list, { tag = "s" .. i, string = "common.none" }) end
	table.insert(list, { tag = "no", string = "common.cancel" })
	BFM_SLOT_LAYOUT = { yTop = 0, width = 300, font = gPopupButtonFont, buttonlist = list, nocreatebackground = 1 }
	local P = NewPopup {
		ScreenRelativeX = 0.5, ScreenRelativeY = 0.5, width = 400, height = 280, ZPos = 50,
		title = NewIFText { font = gPopupTextFont, textw = 370, texth = 40, y2 = -125, flashy = 0 },
		buttons = NewIFContainer { y = 15 },
		fnActivate = function(this, bOn)
			this:fnDefaultActivate(bOn)
			if not bOn then return end
			-- (the window is sized from these when the title is set, after this)
			local bh, bw = ShowHideVerticalButtons(this.buttons, BFM_SLOT_LAYOUT)
			if type(bh) ~= "number" or bh < 60 then bh = 4 * 36 end
			if type(bw) ~= "number" or bw < 100 then bw = 300 end
			this.fMinWidth = bw + 40
			this.ButtonHeightHint = bh + 20
			this.title.y2 = -(bh + 90) * 0.5
			local i, tag, _
			for i = 1, BFM_SETUP_SLOTS do
				local name = bfmenu_SetupName(i)
				if name == "" then name = bfm_Settings["setup" .. i] and "(no name)" or "Empty" end
				RoundIFButtonLabel_fnSetUString(this.buttons["s" .. i], ScriptCB_tounicode(i .. ": " .. name))
			end
			RoundIFButtonLabel_fnSetUString(this.buttons.no, ScriptCB_tounicode("Cancel"))
			this.CurButton = "s" .. bfmenu_SetupSlot()
			for _, tag in ipairs(BFM_SLOT_LAYOUT.buttonlist) do IFButton_fnSelect(this.buttons[tag.tag], nil) end
			IFButton_fnSelect(this.buttons[this.CurButton], 1)
			gCurHiliteButton = this.buttons[this.CurButton]
		end,
		Input_Accept = function(this)
			local tag = this.CurButton
			this.fnActivate(this, nil)
			ifelm_shellscreen_fnPlaySound("shell_menu_accept")
			local fn = this.fnDone
			this.fnDone = nil
			local _, _, n = string.find(tag or "", "^s(%d)$")
			print("bfm setup: slot list picked " .. tostring(tag))
			if fn then fn(tonumber(n or "")) end
		end,
		Input_Back = function(this)
			this.CurButton = "no"
			this.Input_Accept(this)
		end,
	}
	AddVerticalButtons(P.buttons, BFM_SLOT_LAYOUT)
	P.buttons.x2 = P.buttons.x
	bfm_SlotPopup = P
	CreatePopupInC(P, "bfm_SlotPopup")
	bfm_SlotPopup = DoPostDelete(P)
end

-- Open the slot list. Without it (popup not made), slot 1 is used.
function bfmenu_PickSlot(title, fnDone)
	local P = bfm_SlotPopup
	local ok = P and pcall(function()
		P.fnDone = fnDone
		P.fnActivate(P, 1)
		if gPopup_fnSetTitleUStr then gPopup_fnSetTitleUStr(P, ScriptCB_tounicode(title)) end
	end)
	if not ok then fnDone(1) end
end

-- The name window: title, a one-line edit box, Save / Cancel. Made like
-- the game's Popup_Prompt (which does the typing the same way: keys go to
-- the popup's Input_KeyDown), but sized to fit, with the box inside.
BFM_NAME_LAYOUT = nil
function bfmenu_MakeNamePopup()
	if bfm_NamePopup or not (NewPopup and AddVerticalButtons and CreatePopupInC and NewEditbox) then return end
	BFM_NAME_LAYOUT = { yTop = 0, width = 200, font = gPopupButtonFont, nocreatebackground = 1,
		buttonlist = { { tag = "yes", string = "common.ok" }, { tag = "no", string = "common.cancel" } } }
	local function accept(this)
		local tag = this.CurButton
		this.fnActivate(this, nil)
		if gCurEditbox == this.box.input then
			IFEditbox_fnHilight(gCurEditbox, nil)
			gCurEditbox = nil
		end
		ifelm_shellscreen_fnPlaySound("shell_menu_accept")
		local fn = this.fnDone
		this.fnDone = nil
		if not fn then return end
		if tag ~= "yes" then return fn(nil) end
		fn(IFEditbox_fnGetString(this.box.input))
	end
	local P = NewPopup {
		ScreenRelativeX = 0.5, ScreenRelativeY = 0.5, width = 400, height = 220, ZPos = 50,
		title = NewIFText { font = gPopupTextFont, textw = 370, texth = 30, y2 = -90, flashy = 0 },
		box = NewIFContainer {
			y = -40,
			input = NewEditbox { width = 320, height = 30, font = "gamefont_small", string = "",
				MaxLen = 290, MaxChars = 24, bKeepsFocus = 1 },
		},
		buttons = NewIFContainer { y = 15 },
		fnActivate = function(this, bOn)
			this:fnDefaultActivate(bOn)
			if not bOn then return end
			local bh, bw = ShowHideVerticalButtons(this.buttons, BFM_NAME_LAYOUT)
			if type(bh) ~= "number" or bh < 30 then bh = 2 * 36 end
			this.fMinWidth = 360
			this.TitleHeightHint = 62 -- (room for the edit box under the title)
			this.ButtonHeightHint = bh + 70
			this.title.y2 = -(bh + 140) * 0.5
			RoundIFButtonLabel_fnSetUString(this.buttons.yes, ScriptCB_tounicode("Save"))
			RoundIFButtonLabel_fnSetUString(this.buttons.no, ScriptCB_tounicode("Cancel"))
			this.CurButton = "yes"
			IFButton_fnSelect(this.buttons.no, nil)
			IFButton_fnSelect(this.buttons.yes, 1)
			gCurHiliteButton = this.buttons.yes
		end,
		Input_Accept = accept,
		Input_Back = function(this)
			this.CurButton = "no"
			accept(this)
		end,
		Input_KeyDown = function(this, key)
			if key == 10 or key == 13 then
				this.CurButton = "yes"
				return accept(this)
			elseif key == 27 then
				this.CurButton = "no"
				return accept(this)
			end
			IFEditbox_fnAddChar(this.box.input, key)
		end,
	}
	AddVerticalButtons(P.buttons, BFM_NAME_LAYOUT)
	P.buttons.x2 = P.buttons.x
	bfm_NamePopup = P
	CreatePopupInC(P, "bfm_NamePopup")
	bfm_NamePopup = DoPostDelete(P)
end

-- Ask for a setup name. fnDone(name) on Save, fnDone(nil) on Cancel.
-- Returns nil if the window is not there (the caller then saves as is).
function bfmenu_AskName(default, fnDone)
	local P = bfm_NamePopup
	if not (P and P.box and P.box.input and IFEditbox_fnSetString) then return nil end
	return pcall(function()
		P.fnDone = function(str)
			if str == nil then return fnDone(nil) end
			if type(str) ~= "string" and ScriptCB_ununicode then str = ScriptCB_ununicode(str) end
			str = string.gsub(tostring(str or ""), "[%c]", "")
			str = string.gsub(str, "^%s+", "")
			str = string.gsub(str, "%s+$", "")
			if string.len(str) > 24 then str = string.sub(str, 1, 24) end
			if str == "" then str = default end
			fnDone(str)
		end
		P.fnActivate(P, 1)
		if gPopup_fnSetTitleUStr then gPopup_fnSetTitleUStr(P, ScriptCB_tounicode("Name this setup")) end
		IFEditbox_fnSetString(P.box.input, default)
		-- the box goes just under the title, whatever height the title took
		local l, t, r, btm = IFText_fnGetDisplayRect(P.title)
		local th = (type(t) == "number" and type(btm) == "number") and (btm - t) or 24
		IFObj_fnSetPos(P.box, 0, P.title.y2 + th + 28)
	end)
end

-- Show a short result on a setup button for two seconds
function bfmenu_SetupFlash(this, tag, msg)
	local mb = this.map_buttons
	local b = mb and mb[tag]
	if not b then return end
	RoundIFButtonLabel_fnSetUString(b, ScriptCB_tounicode(msg))
	b.bfm_flash = 2.0
end

-- Remember map picks: store on the way out and on Launch, restore on the
-- way in (fresh visits only: not when coming back from a settings page,
-- and not over a playlist that is already there).
function bfmenu_PicksHook(screen, section)
	if screen.bfm_picks then return end
	screen.bfm_picks = section
	local key = section .. "_last"
	local enter, exit, accept = screen.Enter, screen.Exit, screen.Input_Accept
	local function store(this)
		if bfm_GetSetting("remember") == "on" then
			local ok, str = pcall(bfmenu_PicksGet, this)
			if ok and str ~= bfm_Settings[key] then bfm_SetSetting(key, str) end
		end
	end
	screen.Enter = function(this, bFwd, a2)
		local r = enter and enter(this, bFwd, a2)
		if bFwd and bfm_GetSetting("remember") == "on" and table.getn(gPickedMapList or {}) == 0 then
			pcall(bfmenu_PicksSet, this, bfm_Settings[key])
		end
		return r
	end
	screen.Exit = function(this, bFwd, a2)
		store(this)
		if exit then return exit(this, bFwd, a2) end
	end
	screen.Input_Accept = function(this, a1, a2)
		local tag = this.CurButton
		if tag == "Launch" then store(this) end
		if BFM_SETUP_TEXT[tag] and (gCurPopup or gCurEditbox) then
			print("bfm setup: " .. tag .. " ignored, popup " .. tostring(gCurPopup ~= nil) .. " editbox " .. tostring(gCurEditbox ~= nil))
		end
		if BFM_SETUP_TEXT[tag] and not (gCurPopup or gCurEditbox) then
			ifelm_shellscreen_fnPlaySound(this.acceptSound)
			if tag == "bfm_setup_save" then
				local picks = bfmenu_PicksGet(this)
				local n = table.getn(gPickedMapList or {})
				bfmenu_PickSlot("Save this setup to which slot?", function(slot)
					if not slot then return end
					local key = "setup" .. slot
					local function save(name)
						if not name then return end -- (cancelled)
						bfm_Settings[key .. "_name"] = bfmenu_Esc(name)
						bfm_Settings.setup_slot = tostring(slot)
						bfm_SetSetting(key, picks)
						bfmenu_SetupFlash(this, tag, "Saved to " .. slot)
					end
					local cur = bfmenu_SetupName(slot)
					if cur == "" then cur = n .. " maps" end
					if not bfmenu_AskName(cur, save) then save(cur) end
				end)
			else
				bfmenu_PickSlot("Load which setup?", function(slot)
					if not slot then return end
					local key = "setup" .. slot
					if not bfm_Settings[key] then
						bfmenu_SetupFlash(this, tag, "Slot " .. slot .. " is empty")
						return
					end
					local ok, n, skipped = pcall(bfmenu_PicksSet, this, bfm_Settings[key])
					print("bfm setup: load slot " .. slot .. ": " .. tostring(ok) .. " " .. tostring(n) .. " " .. tostring(skipped))
					if not ok then n, skipped = 0, 0 end
					if tostring(slot) ~= bfm_Settings.setup_slot then bfm_SetSetting("setup_slot", tostring(slot)) end
					bfmenu_SetupFlash(this, tag,
						"Loaded " .. n .. (skipped > 0 and (" (" .. skipped .. " missing)") or " maps"))
				end)
			end
			return
		end
		if accept then return accept(this, a1, a2) end
	end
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

-- Settings tabs, as a row: placed when they are made (the options screen
-- shares their layout table, so it is put back afterwards), and again
-- whenever the screen re-stacks them (Host tab shown / hidden).
function bfmenu_SettingTabsRow(aLayout)
	local saved, x, i = {}, DC.ROW_X, nil
	for i = 1, table.getn(aLayout) do
		local t = aLayout[i]
		saved[i] = { t.xPos, t.yPos, t.width }
		t.width = DC.TAB_W
		t.xPos = x + DC.TAB_W * 0.5
		t.yPos = DC.SET_Y
		if t.tag ~= "_opt_host" then x = x + DC.TAB_W + DC.TAB_GAP end
	end
	return function()
		for i = 1, table.getn(aLayout) do
			aLayout[i].xPos, aLayout[i].yPos, aLayout[i].width = saved[i][1], saved[i][2], saved[i][3]
		end
	end
end

function bfmenu_RowTabs(this)
	local tabs, L = this._Tabs2, gPCMultiPlayerSettingsTabsLayout
	if not this.bfm_dc or not tabs or not L then return end
	local x, i = DC.ROW_X, nil
	for i = 1, table.getn(L) do
		local t = tabs[L[i].tag]
		if t and (L[i].tag ~= "_opt_host" or IFObj_fnGetVis(t)) then
			IFObj_fnSetPos(t, x + DC.TAB_W * 0.5, DC.SET_Y)
			x = x + DC.TAB_W + DC.TAB_GAP
		end
	end
end

-- Width of a text as drawn (menu units), or fallback.
local function bfmenu_TextW(t, fallback)
	if t and t.cp and ScriptCB_IFText_GetTextExtent then
		local ok, w = pcall(ScriptCB_IFText_GetTextExtent, t.cp)
		if ok and type(w) == "number" and w > 0 then return w end
	end
	return fallback
end

-- Checkbox items (box at x 10, text from x 50) packed into lines at most
-- `avail` wide: gaps shrink first, and only then does a line wrap.
-- Returns lines of { item, x }.
local function bfmenu_PackRow(items, avail, textOf)
	local n = table.getn(items)
	local lines, ws, sum, i = {}, {}, 0, nil
	if n == 0 then return lines end
	for i = 1, n do
		ws[i] = 50 + math.min(bfmenu_TextW(textOf(items[i]), 90), 170)
		sum = sum + ws[i]
	end
	local gap = 22
	if n > 1 then gap = math.min(22, (avail - sum) / (n - 1)) end
	local wrap = gap < 8
	if wrap then gap = 14 end
	local line, x = {}, 0
	for i = 1, n do
		if wrap and x > 0 and x + ws[i] > avail then
			table.insert(lines, line)
			line, x = {}, 0
		end
		table.insert(line, { items[i], x })
		x = x + ws[i] + gap
	end
	table.insert(lines, line)
	return lines
end

-- Mode and Era rows and their labels, above the settings row. One line
-- each normally; with many shown (several maps picked) a row takes more
-- lines and they close up between ROWS_T and ROWS_B.
function bfmenu_LayoutRows(this)
	local dc, mc = this.bfm_dc, this.mode_checkbox
	if not dc then return end
	local modes, eras, i = {}, {}, nil
	if mc then
		for i = 1, table.getn(mc) do
			if mc[i] and IFObj_fnGetVis(mc[i]) then table.insert(modes, mc[i]) end
		end
	end
	local el = custom_BuildEraList and custom_BuildEraList(this) or {}
	for i = 1, table.getn(el) do
		local b = el[i].box
		if b and IFObj_fnGetVis(b) then table.insert(eras, b) end
	end
	local ml = bfmenu_PackRow(modes, dc.rowMax, function(o) return o.text end)
	local erl = bfmenu_PackRow(eras, dc.rowMax, function(o) return o.Text_Era end)
	local nm, ne = math.max(1, table.getn(ml)), math.max(1, table.getn(erl))
	local ys = { DC.MODE_Y, DC.ERA_Y }
	if nm + ne > 2 then
		local p = (DC.ROWS_B - DC.ROWS_T) / (nm + ne - 1)
		for i = 1, nm + ne do ys[i] = DC.ROWS_T + (i - 1) * p end
	end
	local function place(lines, first, fn)
		local l, e
		for l = 1, table.getn(lines) do
			for e = 1, table.getn(lines[l]) do
				fn(lines[l][e][1], lines[l][e][2], ys[first + l - 1])
			end
		end
	end
	-- (the mode checkboxes' container sits at y 0, so theirs is the line's)
	place(ml, 1, function(o, x, y) IFObj_fnSetPos(o, x, y) end)
	place(erl, nm + 1, function(o, x, y) IFObj_fnSetPos(o, dc.x0 + x, y - dc.zy - 30) end)
	if this.bfm_lbl_mode then IFObj_fnSetPos(this.bfm_lbl_mode, dc.lblX, ys[1] - dc.zy - 9) end
	if this.bfm_lbl_era then IFObj_fnSetPos(this.bfm_lbl_era, dc.lblX, ys[nm + 1] - dc.zy - 9) end
end

-- Eras with several maps picked: the patch shows every era it knows
-- (custom_ShowHideEra skips its per-map check then), so eras no picked
-- map has (KotOR, ...) showed up, and each era kept the patch's default
-- name (Dark Times II's era as "123 Clone Wars"). Hide those, untick
-- them, and name the rest from the first picked map that has them, as
-- the one-map view does.
function bfmenu_FilterEras(this)
	if not (missionselect_listbox_contents and missionlist_ExpandEralist) then return end
	local sel, _, m = {}
	for _, m in ipairs(missionselect_listbox_contents) do
		if type(m) == "table" and m.bSelected and m.mapluafile then table.insert(sel, m) end
	end
	if table.getn(sel) < 2 then return end
	local has = {} -- era key -> first picked map with it
	for _, m in ipairs(sel) do
		local ok, list = pcall(missionlist_ExpandEralist, m.mapluafile)
		local e
		for _, e in ipairs((ok and type(list) == "table") and list or {}) do
			if type(e) == "table" and e.key and not e.bIsWildcard and not has[e.key] then has[e.key] = m end
		end
	end
	if next(has) == nil then return end -- (nothing known: leave the patch's list)
	local y, er = 0
	for _, er in ipairs(bfmenu_EraList(this)) do
		local b = er.box
		if b and er.key and IFObj_fnGetVis(b) then
			if has[er.key] then
				if custom_UpdateEraFields then pcall(custom_UpdateEraFields, b, has[er.key], er.key, false) end
				if not this.bfm_dc and custom_location_era_y and b.x then
					IFObj_fnSetPos(b, b.x, 16 * y + custom_location_era_y)
				end
				y = y + 1
			else
				IFObj_fnSetVis(b, nil)
				if er.SetBool then pcall(er.SetBool, nil) end
				er.bool = nil
				if b.Check_Era then IFImage_fnSetTexture(b.Check_Era, "check_no") end
			end
		end
	end
end

function bfmenu_EraHook()
	local cur = custom_ShowHideEra
	if type(cur) ~= "function" or cur == bfmenu_EraHook_fn then return end
	bfmenu_EraHook_fn = function(this, a2, a3)
		local r1, r2 = cur(this, a2, a3)
		if type(this) == "table" then
			pcall(bfmenu_FilterEras, this)
			if this.bfm_dc then pcall(bfmenu_LayoutRows, this) end
		end
		return r1, r2
	end
	custom_ShowHideEra = bfmenu_EraHook_fn
end

-- Run fn(this) after the global function `name` whenever its first
-- argument is one of our screens.
local function bfmenu_After(name, fn)
	local cur = _G[name]
	if type(cur) ~= "function" or cur == _G["bfmenu_after_" .. name] then return end
	local hook = function(...)
		local r1, r2 = cur(unpack(arg))
		if type(arg[1]) == "table" and arg[1].bfm_dc then pcall(fn, arg[1]) end
		return r1, r2
	end
	_G["bfmenu_after_" .. name] = hook
	_G[name] = hook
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
	local function label(key, str, cy)
		screen[key] = NewIFText { ScreenRelativeX = 0, ScreenRelativeY = 0,
			x = X(DC.L), y = Y(cy) - 9, textw = 66, texth = 18,
			halign = "left", valign = "vcenter", font = "gamefont_tiny", nocreatebackground = 1,
			string = str }
	end
	local mc = screen.mode_checkbox
	if mc then
		label("bfm_lbl_mode", "ifs.missionselect.selectmode", DC.MODE_Y)
		mc.x, mc.y = screen.bfm_dc.x0, Y(0) - 27 -- (its checkboxes' y: their line's)
		for i = 1, table.getn(mc) do mc[i].x, mc[i].y = (i - 1) * 110, DC.MODE_Y end
	end
	if eras[1] then
		label("bfm_lbl_era", "ifs.missionselect.selectera", DC.ERA_Y)
		for i = 1, table.getn(eras) do
			local b = eras[i].box
			if b then b.x, b.y = screen.bfm_dc.x0 + (i - 1) * 150, Y(DC.ERA_Y) - 30 end
		end
	end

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
		local half = (DC.PANEL_W - 6) * 0.5
		local function setupBtn(tag, w, cx)
			mb[tag] = NewPCIFButton {
				btnw = w - 16, btnh = (mb.remove_all_btn and mb.remove_all_btn.btnh) or 25,
				font = "gamefont_small", string = "common.none", tag = tag,
			}
			mb[tag].label.halign = "hcenter"
			mb[tag].bfm_text = BFM_SETUP_TEXT[tag]
			putv(mb[tag], cx, DC.SETUP_Y)
		end
		setupBtn("bfm_setup_save", half, PL + half * 0.5)
		setupBtn("bfm_setup_load", half, PL + half + 6 + half * 0.5)
		local _, k
		for _, k in ipairs({ "add_btn", "select_btn", "remove_btn", "remove_all_btn", "bfm_setup_save", "bfm_setup_load" }) do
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

	-- runtime: rows re-laid whenever the screen re-stacks them
	bfmenu_After("custom_ShowHideGameModes", bfmenu_LayoutRows)
	bfmenu_After("custom_ShowHideGameModesMulti", bfmenu_LayoutRows)
	bfmenu_After("ifs_missionselect_pcMulti_fnShowHostOptionButton", bfmenu_RowTabs)
	if bfm_Settings.debug == "1" and not screen.bfm_dbgMouse then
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
		local k, _
		for _, k in ipairs(BFM_SETUP_BTNS) do
			local b = this.map_buttons and this.map_buttons[k]
			if b then
				b.bfm_flash = nil
				bfmenu_SetupLabel(this, k)
			end
		end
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
		if bfm_Settings.debug == "1" then
			if this.CurButton ~= this.bfm_dbgHot then
				this.bfm_dbgHot = this.CurButton
				print("bfm hot: " .. tostring(this.CurButton))
			end
			this.bfm_dbgFrames = (this.bfm_dbgFrames or 0) + 1
			if this.bfm_dbgFrames == 30 then pcall(bfmenu_DebugHotspots, this) end
		end
		local k, _
		for _, k in ipairs(BFM_SETUP_BTNS) do
			local b = this.map_buttons and this.map_buttons[k]
			if b and b.bfm_flash then
				b.bfm_flash = b.bfm_flash - (fDt or 0)
				if b.bfm_flash <= 0 then
					b.bfm_flash = nil
					bfmenu_SetupLabel(this, k)
				end
			end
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
