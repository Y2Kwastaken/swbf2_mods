import menulib.Call;
import menulib.Hooks;
import menulib.Log;
import menulib.Screen;
import menulib.ScreenName;

/** Modern Shell UI, the main menus. (In a match: `InGame`.)

	The 1.3 patch runs this after the functions all menus are made with and before the first
	screen. It changes what those functions do, so that every screen looks different, and
	replaces none of the game's files. It can run again when the menus are loaded again. **/
class ModernShell {
	public static var singleplayer(default, null):SingleplayerCards;
	public static var multiplayer(default, null):MultiplayerCards;

	/** Online play runs on GOG Galaxy now, not GameSpy. **/
	static final textures = new Textures([
		"gamespy_logo_128x32l" => "bfm_gog_logo_l",
		"gamespy_logo_128x32r" => "bfm_gog_logo_r",
	]);

	static function main() {
		Log.print("modern_shell_ui (menu mod): Entered");
		Settings.start();
		Accent.start();
		SavedSetups.moveOld();
		singleplayer = new SingleplayerCards();
		multiplayer = new MultiplayerCards();

		Widescreen.start();
		MenuColors.set(Accent.current.text);
		Textures.change(texture, name -> Accent.texture(TopBar.pageTexture(name) ?? textures.replace(name)));
		TopBar.start();
		ButtonLists.start();
		MapGrid.start();
		MapSelect.start();
		Background.start();
		Hooks.around("AddIFScreen", addScreen);
		Log.print("modern_shell_ui (menu mod): Exited");
	}

	static function texture(name:String):String
		return Accent.texture(textures.replace(name));

	/** Changes each screen just before it is added. **/
	static function addScreen(call:Call):Null<() -> Void> {
		if (!call.arguments.isTable(0)) return null;
		final screen:Screen = call.arguments[0];
		final name:ScreenName = call.arguments[1];
		BackToCards.start(cast screen, name);
		Background.dim(cast screen);
		ScreenTweaks.apply(screen, name);

		final restore = Widescreen.prepare(cast screen);
		if (name == InstantAction || name == CreateGame) Hooks.attempt("changing map select", () -> {
			MapSelect.arrange(cast screen);
			RememberedPicks.start(cast screen, name == InstantAction ? "sp" : "mp");
			EraFilter.start();
			InstantActionMaps.start();
		});
		Widescreen.place(screen);

		return () -> {
			restore();
			Widescreen.makeOwn(() -> makeOwnScreens(name));
		};
	}

	/** Ours need the rows of tabs, which are there after one of the game's screens has used
		them. **/
	static function makeOwnScreens(added:ScreenName):Void
		switch added {
			case Campaign: singleplayer.build();
			case JoinGame: multiplayer.build();
			case "ifs_opt_general": SettingsPage.build();
			default:
		}
}
