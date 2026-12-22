package vpm;

import bf2lib.ModInfo;
import bf2lib.Call;
import bf2lib.Hooks;
import bf2lib.Log;
import bf2lib.MenuMod;
import menulib.Screen;
import menulib.ScreenName;

/** Vanilla Plus Menus: the game's own main menus, tidied up and made for widescreen.

	The 1.3 patch runs this after the functions all menus are made with and before the first
	screen. It changes what those functions do and moves the parts of each screen, and
	replaces none of the game's files. It can run again when the menus are loaded again. **/
class VanillaPlus {
	static function main() {
		new MenuMod("vanilla_plus_menus", {title: "Vanilla Plus Menus", version: ModInfo.version(), loaderVariable: "vpm_LoaderSlot"});
		if (MenuMod.describing) return;
		Settings.start();
		Widescreen.start();
		Tabs.start();
		MenuLists.start();
		MapGrid.start();
		MapSelect.start();
		Hooks.around("AddIFScreen", addScreen);
		Log.print("vanilla_plus_menus: ready");
	}

	/** Changes each screen just before it is added. **/
	static function addScreen(call:Call):Null<() -> Void> {
		if (!call.arguments.isTable(0)) return null;
		final screen:Screen = call.arguments[0];
		final name:ScreenName = call.arguments[1];

		final restore = Widescreen.prepare(cast screen);
		Hooks.attempt("changing " + (name : String), () -> change(screen, name));
		Widescreen.place(screen);

		return () -> {
			restore();
			// (it needs the row of tabs, which is there after one of the game's pages has used it)
			if (name == "ifs_opt_general") Widescreen.makeOwn(SettingsPage.build);
		};
	}

	static function change(screen:Screen, name:ScreenName):Void {
		Backgrounds.fit(cast screen);
		FirstPage.watch(screen, name);
		OtherPages.arrange(screen, name);
		PackVersion.show(screen, name);
		switch name {
			case "ifs_legal":
				Logos.watch(screen);
			case JoinGame:
				JoinPage.arrange(cast screen);
			case InstantAction, CreateGame:
				MapSelect.arrange(cast screen);
				RememberedPicks.start(cast screen, name == InstantAction ? "sp" : "mp");
				EraFilter.start();
				HiddenMaps.start();
			default:
		}
	}
}
