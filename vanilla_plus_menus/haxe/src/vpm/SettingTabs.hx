package vpm;

import menulib.LuaList;
import vpm.PatchMenus;

/** The settings tabs (Session, Global, Host, ...) of the map select screens, in a column at the
	left. **/
class SettingTabs {
	/** Only there when you host online. **/
	static inline final HOST_TAB = "_opt_host";

	/** Changes the tabs' layout to our column, for the moment they are made. The screens behind
		them use the same layout, so call what you get back to undo it. **/
	public static function useColumn(tabs:LuaList<TabLayout>):() -> Void {
		final before = [for (tab in tabs) {tab: tab, x: tab.xPos, y: tab.yPos, width: tab.width}];
		final top = MapSelectPlaces.top(Widescreen.script == MapSelect.CREATE_SCRIPT);
		for (i => b in before) {
			b.tab.width = Places.w(MapSelectPlaces.LEFT_WIDTH);
			b.tab.xPos = middleX();
			b.tab.yPos = middleY(top, i);
		}
		return () -> for (b in before) {
			b.tab.xPos = b.x;
			b.tab.yPos = b.y;
			b.tab.width = b.width;
		};
	}

	/** Closes the gap when the Host tab is hidden. **/
	public static function layout(screen:MapSelectScreen):Void {
		final tabs = screen.settingTabs;
		final all = PatchMenus.gPCMultiPlayerSettingsTabsLayout;
		if (screen.wide == null || tabs == null || all == null) return;
		var i = 0;
		for (place in all) {
			final tab = tabs[place.tag];
			if (tab == null || place.tag == HOST_TAB && !tab.visible) continue;
			tab.moveTo(middleX(), middleY(screen.wide.tabsTop, i));
			i++;
		}
	}

	static inline function middleX():Float
		return Places.x(MapSelectPlaces.LEFT + MapSelectPlaces.LEFT_WIDTH / 2);

	static inline function middleY(top:Float, i:Int):Float
		return Places.y(top + i * MapSelectPlaces.TAB_STEP + MapSelectPlaces.TAB_HEIGHT / 2);
}
