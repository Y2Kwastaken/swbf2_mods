import menulib.Hooks;

/** Modern Shell UI's Haxe half. The rest is still src/scripts/custom_gc_11.lua, which
	loads this and calls the functions shared here. **/
class ModernShell {
	static function main() {
		Settings.start();
		Accent.start();
		SavedSetups.moveOld();

		Hooks.share("bfm_GetSetting", Settings.get);
		Hooks.share("bfm_SetSetting", Settings.save);
		Hooks.share("bfm_CanSaveSettings", Settings.canSave);
		Hooks.share("bfmenu_AccentTex", Accent.texture);
		Hooks.share("bfmenu_AccentColor", Accent.textForLua);
		Hooks.share("bfmenu_BuildRows", Rows.build);
		Hooks.share("bfmenu_LayoutRows", Rows.layout);
		Hooks.share("bfmenu_RowTabs", SettingTabs.layout);
		Hooks.share("bfmenu_SettingTabsRow", SettingTabs.useRow);
		Hooks.share("bfmenu_EraHook", EraFilter.start);
		Hooks.share("bfmenu_RowPlaces", RowPlaces.forLua);
		Hooks.share("bfmenu_MakePopups", SetupButtons.makePopups);
		Hooks.share("bfmenu_SetupButtons", SetupButtons.build);
		Hooks.share("bfmenu_PicksHook", RememberedPicks.start);
	}
}
