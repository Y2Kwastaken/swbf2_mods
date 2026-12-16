import menulib.Hooks;

/** Modern Shell UI's Haxe half. The rest is still src/scripts/custom_gc_11.lua, which
	loads this and calls the functions shared here. **/
class ModernShell {
	public static var singleplayer(default, null):SingleplayerCards;
	public static var multiplayer(default, null):MultiplayerCards;

	static function main() {
		Settings.start();
		Accent.start();
		SavedSetups.moveOld();
		singleplayer = new SingleplayerCards();
		multiplayer = new MultiplayerCards();

		Hooks.share("bfm_GetSetting", Settings.get);
		Hooks.share("bfmenu_BuildSettings", SettingsPage.build);
		Hooks.share("bfmenu_AccentTex", Accent.texture);
		Hooks.share("bfmenu_AccentColor", Accent.textForLua);
		Hooks.share("bfmenu_BuildSPHome", singleplayer.build);
		Hooks.share("bfmenu_BuildMPHome", multiplayer.build);
		Hooks.share("bfmenu_GoSPHome", singleplayer.show);
		Hooks.share("bfmenu_GoMPHome", multiplayer.show);
		Hooks.share("bfmenu_WrapBack", BackToCards.start);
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
