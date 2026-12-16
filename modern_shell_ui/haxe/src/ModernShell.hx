import menulib.Hooks;

/** Modern Shell UI's Haxe half. The rest is still src/scripts/custom_gc_11.lua, which
	loads this and calls the functions shared here. **/
class ModernShell {
	static function main() {
		Hooks.share("bfmenu_BuildRows", Rows.build);
		Hooks.share("bfmenu_LayoutRows", Rows.layout);
		Hooks.share("bfmenu_RowTabs", SettingTabs.layout);
		Hooks.share("bfmenu_SettingTabsRow", SettingTabs.useRow);
		Hooks.share("bfmenu_EraHook", EraFilter.start);
		Hooks.share("bfmenu_RowPlaces", RowPlaces.forLua);
	}
}
