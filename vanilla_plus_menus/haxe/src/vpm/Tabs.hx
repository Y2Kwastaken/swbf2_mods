package vpm;

import bf2lib.LuaTools;
import menulib.Call;
import menulib.Hooks;
import menulib.LuaList;
import menulib.LuaMap;
import menulib.LuaValue;
import menulib.MenuFunctions;
import menulib.Text.Font;
import vpm.PatchMenus.TabLayout;

/** The game's two rows of tabs, over the full width on every screen. Without Buddies and
	Leaderboard, whose screens stay black, and with a page of our own in Options.

	Places are pixels of a 1920x1080 screen. The game spreads its tabs over the width, so this
	fits every other size too, 4:3 included. **/
class Tabs {
	/** The tag of our own page's tab. **/
	public static inline final OUR_TAB = "_tab_vpm";

	static inline final LEFT = 48;
	static inline final GAP = 8;
	static inline final TAB_WIDTH = 340;
	static inline final OPTIONS_WIDTH = 224;

	// the middles of both rows, and the game's own (in menu units) for 4:3, where the line
	// with the player's name is above them
	static inline final SECTIONS_Y = 33;
	static inline final PAGES_Y = 77;
	static inline final SECTIONS_Y_43 = 23;
	static inline final PAGES_Y_43 = 45;

	static inline final CORNER_WIDTH = 78;
	static final corner = ["_tab_mini" => 1708, "_tab_quit" => 1794];

	/** Pages that don't work any more. Their screens still look for the tabs. **/
	static final gone = ["_tab_friends", "_tab_leaderboard"];

	static final optionsOrder = ["_tab_general", "_tab_video", "_tab_sound", "_tab_controls", "_tab_mp", OUR_TAB];

	/** In 4:3 the longer names need more than the same width for all. **/
	static final widths43 = [
		"_tab_campaign" => 290, "_tab_gc" => 420, "_tab_instant" => 380, "_tab_career" => 290,
		"_tab_general" => 190, "_tab_video" => 200, "_tab_sound" => 200, "_tab_controls" => 250, "_tab_mp" => 220, OUR_TAB => 290,
	];

	/** The layouts that are done already: the game uses each for many screens. **/
	static final arranged:Array<LuaList<TabLayout>> = [];

	public static function start():Void
		Hooks.around("ifelem_tabmanager_DoCreateTabs", create);

	static function create(call:Call):Null<() -> Void> {
		final layout:Null<LuaList<TabLayout>> = call.arguments[0];
		if (layout == null) return null;
		final isSections = layout == Layouts.gPCMainTabsLayout || layout == Layouts.gPCMinimizeQuitTabsLayout;
		final isPages = layout == Layouts.gPCSinglePlayerTabsLayout || layout == Layouts.gPCMultiPlayerTabsLayout || layout == Layouts.gPCOptionsTabsLayout;
		if ((isSections || isPages) && !arranged.contains(layout)) {
			arranged.push(layout);
			if (layout == Layouts.gPCOptionsTabsLayout) addOurs(layout);
			arrange(layout, isPages);
		}

		// these two rows go over the full width on every screen; others are part of a screen
		final restore = [];
		if (isSections || isPages) restore.push(Widescreen.atFullWidth());
		if (layout == PatchMenus.gPCMultiPlayerSettingsTabsLayout && MapSelect.isBeingMade()) restore.push(SettingTabs.useColumn(layout));

		return () -> {
			for (f in restore) f();
			final row:Null<TabRow> = call.results[0];
			if (row == null) return;
			if (isSections || isPages) row.isFullWidth = LuaValue.flag(true);
			for (place in layout) {
				final label = row.tabs[place.tag]?.label;
				if (label == null) continue;
				if (LuaValue.isTrue(label.bHotspot)) {
					// (the game's own click area sits left of what is drawn)
					label.fHotspotX = 2.5;
					label.fHotspotY = 0;
				}
				if (place.tag == OUR_TAB) {
					label.key = null;
					label.text = MenuFunctions.ScriptCB_tounicode("VANILLA PLUS");
				}
			}
		};
	}

	static function addOurs(layout:LuaList<TabLayout>):Void {
		layout.push(cast LuaTools.plain({tag: OUR_TAB, string: "ifs.options.tabs.game", screen: SettingsPage.NAME}));
		final all = [for (tab in layout) tab];
		final sorted = [for (tag in optionsOrder) for (tab in all) if (tab.tag == tag) tab];
		for (tab in all) if (!sorted.contains(tab)) sorted.push(tab);
		for (i => tab in sorted) layout[i] = tab;
	}

	static function arrange(layout:LuaList<TabLayout>, isPages:Bool):Void {
		final isWide = Widescreen.isOn();
		if (isPages) (cast layout : TabRowLayout).font = Small;
		final row = isPages ? PAGES_Y : SECTIONS_Y;
		final row43 = isPages ? PAGES_Y_43 : SECTIONS_Y_43;
		var left = LEFT;
		for (tab in layout) {
			tab.yPos = isWide ? Places.h(row) : row43;
			if (gone.contains(tab.tag)) {
				tab.xPos = Places.GONE;
				continue;
			}
			if (corner.exists(tab.tag)) {
				place(tab, corner[tab.tag], CORNER_WIDTH);
				continue;
			}
			var width = layout == Layouts.gPCOptionsTabsLayout ? OPTIONS_WIDTH : TAB_WIDTH;
			if (!isWide) width = widths43[tab.tag] ?? width;
			place(tab, left, width);
			left += width + GAP;
		}
	}

	/** (The game takes the middle and the width as if the screen were 800 wide.) **/
	static function place(tab:TabLayout, left:Float, width:Float):Void {
		tab.width = width * 800 / 1920;
		tab.xPos = (left + width / 2) * 800 / 1920;
	}
}

@:native("_G")
private extern class Layouts {
	static final gPCMainTabsLayout:LuaList<TabLayout>;

	/** The two at the right, for the profile page before one is picked. **/
	static final gPCMinimizeQuitTabsLayout:LuaList<TabLayout>;

	static final gPCSinglePlayerTabsLayout:LuaList<TabLayout>;
	static final gPCMultiPlayerTabsLayout:LuaList<TabLayout>;
	static final gPCOptionsTabsLayout:LuaList<TabLayout>;
}

private extern class TabRowLayout {
	var font:Font;
}

/** The box with the tabs, which are in it by their tags. **/
private extern class TabRow extends Part {
	var tabs(get, never):LuaMap<menulib.Button>;

	private inline function get_tabs():LuaMap<menulib.Button>
		return cast this;
}
