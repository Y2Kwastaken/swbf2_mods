import PatchMenus;
import menulib.LuaList;

/** The settings tabs (Session, Global, Host, ...) as a row under the Mode and Era rows. The
	patch has them in a column. **/
class SettingTabs {
	/** Only there when you host online. **/
	static inline final HOST_TAB = "_opt_host";

	/** Changes the tabs' layout to a row, for the moment they are made. The options screen
		uses the same layout, so call what you get back to undo it. **/
	public static function useRow(tabs:LuaList<TabLayout>):() -> Void {
		final before = [for (tab in tabs) {tab: tab, x: tab.xPos, y: tab.yPos, width: tab.width}];
		var left = RowPlaces.ROW_X;
		for (tab in tabs) {
			tab.width = RowPlaces.TAB_WIDTH;
			tab.xPos = middle(left);
			tab.yPos = RowPlaces.SETTINGS_Y;
			if (tab.tag != HOST_TAB) left += RowPlaces.TAB_WIDTH + RowPlaces.TAB_GAP;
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
		var left = RowPlaces.ROW_X;
		for (place in all) {
			final tab = tabs[place.tag];
			if (tab != null && (place.tag != HOST_TAB || tab.visible)) {
				tab.moveTo(middle(left), RowPlaces.SETTINGS_Y);
				left += RowPlaces.TAB_WIDTH + RowPlaces.TAB_GAP;
			}
		}
	}

	static inline function middle(left:Int):Float
		return left + RowPlaces.TAB_WIDTH * 0.5;
}
