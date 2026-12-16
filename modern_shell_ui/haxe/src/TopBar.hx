import PatchMenus.TabLayout;
import menulib.Call;
import menulib.Element;
import menulib.Hooks;
import menulib.LuaList;
import menulib.LuaMap;
import menulib.LuaValue;
import menulib.MenuFunctions;
import menulib.Screen;

/** The tabs at the top: one compact row with the sections, and the pages of Options as a slim
	row of underlined words below it. **/
class TopBar {
	static inline final SECTIONS_Y = 20;
	static inline final SECTION_WIDTH = 150;
	static inline final PAGES_Y = 40;
	static inline final PAGES_LEFT = 12;
	static inline final PAGE_GAP = 6;

	static final sectionMiddles = [87, 243, 399, 555];

	/** The words' widths in English and 12 on each side, so that the gaps look the same. **/
	static final pageWidths = [
		"_tab_campaign" => 108, "_tab_gc" => 193, "_tab_instant" => 157, "_tab_career" => 88,
		"_tab_general" => 68, "_tab_video" => 72, "_tab_sound" => 73, "_tab_controls" => 107, "_tab_mp" => 81, OUR_PAGE => 118,
		"_tab_join" => 65, "_tab_create" => 86, "_tab_gamespy" => 96, "_tab_friends" => 96, "_tab_leaderboard" => 137,
	];

	static final optionsOrder = ["_tab_video", "_tab_controls", "_tab_general", "_tab_sound", "_tab_mp", OUR_PAGE];

	static inline final OUR_PAGE = SettingsPage.TAB;
	static inline final SINGLEPLAYER = "_tab_single";
	static inline final MULTIPLAYER = "_tab_multi";
	static inline final NOT_PICKED = "_highlighted";

	/** The layouts that are done already: the game uses each for many screens. **/
	static final arranged:Array<LuaList<TabLayout>> = [];

	/** Whether the textures that are set now are for a row of pages. **/
	static var isSettingPages = false;

	public static function start():Void {
		Hooks.around("ifelem_tabmanager_DoCreateTabs", create);
		Hooks.around("ifelem_tabmanager_SetSelected", select);
	}

	/** The texture of a tab in a row of pages, or null if it is not for one. **/
	public static function pageTexture(name:String):Null<String> {
		final tab = "headerbutton";
		final lower = name.toLowerCase();
		return isSettingPages && StringTools.startsWith(lower, tab) ? "bfm_subtab_" + lower.substr(tab.length) : null;
	}

	static function create(call:Call):Null<() -> Void> {
		final layout:Null<LuaList<TabLayout>> = call.arguments[0];
		if (layout == null) return null;
		final isSections = layout == Tabs.gPCMainTabsLayout || layout == Tabs.gPCMinimizeQuitTabsLayout;
		final isPages = isPageRow(layout);
		if (!arranged.contains(layout)) {
			arranged.push(layout);
			if (isSections) arrangeSections(layout);
			if (isPages) arrangePages(layout);
		}

		// these two rows go over the full width on every screen; others are part of a screen
		final restore = [];
		if (isSections || isPages) restore.push(Widescreen.atFullWidth());
		if (layout == PatchMenus.gPCMultiPlayerSettingsTabsLayout && MapSelect.isBeingMade()) restore.push(SettingTabs.useRow(layout));

		return () -> {
			for (f in restore) f();
			final tabs:Null<TabRow> = call.results[0];
			if (tabs == null) return;
			if (isSections || isPages) tabs.isFullWidth = LuaValue.flag(true);
			for (place in layout) {
				final tab = tabs.tabs[place.tag];
				if (tab == null || tab.label == null) continue;
				final label = tab.label;
				if (LuaValue.isTrue(label.bHotspot) && label.fHotspotW != null && label.fHotspotH != null) {
					// (the game's own sits left of what is drawn; measured in the game)
					label.fHotspotX = 2.5;
					label.fHotspotY = 0;
				}
				if (place.tag == OUR_PAGE) {
					label.key = null;
					label.text = MenuFunctions.ScriptCB_tounicode("MODERN UI");
				}
				if (isPages) {
					// none is picked until the screen opens
					label.backgroundLeft = "bfm_subtab_left" + NOT_PICKED;
					label.backgroundMiddle = "bfm_subtab_mid" + NOT_PICKED;
					label.backgroundRight = "bfm_subtab_right" + NOT_PICKED;
				}
			}
			// Singleplayer and Multiplayer have cards to pick a page, and Esc to go back to them.
			// Their screens still need the row, so it goes far above the screen.
			if (layout == Tabs.gPCSinglePlayerTabsLayout || layout == Tabs.gPCMultiPlayerTabsLayout) tabs.y = -2000;
		};
	}

	static function select(call:Call):() -> Void {
		final screen:ScreenWithTabs = call.arguments[0];
		final layout:LuaList<TabLayout> = call.arguments[1];
		final picked:Null<String> = call.arguments[2];
		final row:Null<Int> = call.arguments[3];
		isSettingPages = isPageRow(layout);

		return () -> {
			isSettingPages = false;
			// on a page of these sections their tab still works: it goes back to the cards
			if (layout == Tabs.gPCMainTabsLayout && screen.sections != null) {
				final sp = ModernShell.singleplayer.screen;
				final mp = ModernShell.multiplayer.screen;
				if (picked == SINGLEPLAYER && screen != sp) allowPicking(screen.sections.tabs[picked]);
				if (picked == MULTIPLAYER && mp != null && screen != mp) allowPicking(screen.sections.tabs[picked]);
			}
			final tabs = switch row {
				case 1: screen.row1;
				case 2: screen.row2;
				case 3: screen.row3;
				default: screen.sections;
			};
			if (tabs == null) return;
			// the game has its own grays for these
			final color = MenuColors.gSelectedTextColor;
			for (place in layout) {
				final tab = tabs.tabs[place.tag];
				if (tab == null || tab.label == null) continue;
				if (place.tag == picked) tab.label.setColor(color[0], color[1], color[2]) else tab.label.setColor(200, 194, 186);
			}
		};
	}

	static function allowPicking(tab:Null<Tab>):Void
		if (tab != null) tab.isPicked = LuaValue.flag(false);

	static function isPageRow(layout:Null<LuaList<TabLayout>>):Bool
		return layout != null
			&& (layout == Tabs.gPCSinglePlayerTabsLayout || layout == Tabs.gPCMultiPlayerTabsLayout || layout == Tabs.gPCOptionsTabsLayout);

	static function arrangeSections(layout:LuaList<TabLayout>):Void {
		var sections = 0;
		for (tab in layout) {
			tab.yPos = SECTIONS_Y;
			switch tab.tag {
				case SINGLEPLAYER:
					tab.callback = ModernShell.singleplayer.show;
					tab.screen = ModernShell.singleplayer.name;
				case MULTIPLAYER:
					tab.callback = ModernShell.multiplayer.show;
					tab.screen = ModernShell.multiplayer.name;
				case "_tab_options":
					tab.screen = "ifs_opt_pcvideo";
				default:
			}
			switch tab.tag {
				case "_tab_mini":
					tab.xPos = 738;
					tab.width = 34;
				case "_tab_quit":
					tab.xPos = 776;
					tab.width = 34;
				default:
					if (sections < sectionMiddles.length) {
						tab.xPos = sectionMiddles[sections];
						tab.width = SECTION_WIDTH;
					}
					sections++;
			}
		}
	}

	static function arrangePages(layout:LuaList<TabLayout>):Void {
		if (layout == Tabs.gPCOptionsTabsLayout) {
			layout.push(cast bf2lib.LuaTools.plain({tag: OUR_PAGE, string: "ifs.options.tabs.game", screen: SettingsPage.NAME}));
			sort(layout, optionsOrder);
		}
		(cast layout : TabRowLayout).font = Small;
		var x = PAGES_LEFT;
		for (tab in layout) {
			final width = pageWidths[tab.tag] ?? 120;
			tab.width = width;
			tab.xPos = x + width / 2;
			tab.yPos = PAGES_Y;
			x += width + PAGE_GAP;
		}
	}

	/** Puts the tabs in this order, and others after them. **/
	static function sort(layout:LuaList<TabLayout>, order:Array<String>):Void {
		final all = [for (tab in layout) tab];
		final sorted = [for (tag in order) for (tab in all) if (tab.tag == tag) tab];
		for (tab in all) if (!order.contains(tab.tag)) sorted.push(tab);
		for (i => tab in sorted) layout[i] = tab;
	}
}

@:native("_G")
private extern class Tabs {
	static final gPCMainTabsLayout:LuaList<TabLayout>;

	/** The two at the right. **/
	static final gPCMinimizeQuitTabsLayout:LuaList<TabLayout>;

	static final gPCSinglePlayerTabsLayout:LuaList<TabLayout>;
	static final gPCMultiPlayerTabsLayout:LuaList<TabLayout>;
	static final gPCOptionsTabsLayout:LuaList<TabLayout>;
}

private extern class TabRowLayout {
	var font:menulib.Text.Font;
}

private extern class ScreenWithTabs extends Screen {
	@:native("_Tabs") final sections:Null<TabRow>;
	@:native("_Tabs1") final row1:Null<TabRow>;
	@:native("_Tabs2") final row2:Null<TabRow>;
	@:native("_Tabs3") final row3:Null<TabRow>;
}

/** The box with the tabs, which are in it by their tags. **/
private extern class TabRow extends Part {
	var tabs(get, never):LuaMap<Tab>;

	private inline function get_tabs():LuaMap<Tab>
		return cast this;
}

private extern class Tab extends menulib.Button {
	/** A picked tab cannot be clicked. **/
	@:native("bSelected") var isPicked:LuaValue;
}
