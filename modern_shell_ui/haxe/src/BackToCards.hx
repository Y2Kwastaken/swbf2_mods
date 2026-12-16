import GameState;
import menulib.LuaValue;
import menulib.MenuFunctions;
import menulib.Popup;
import menulib.Screen;
import menulib.ScreenName;

/** Esc on a Singleplayer or Multiplayer page goes back to the cards. Only from the page itself:
	in a pop-up, a password box or the second page of map select, Esc does what it always did. **/
class BackToCards {
	/** Call this for each screen before it is added; the others are left alone. **/
	public static function start(screen:PageScreen, name:ScreenName):Void {
		final cards:Null<CardScreen> = switch name {
			case Campaign | GalacticConquest | InstantAction | Career: ModernShell.singleplayer;
			case JoinGame | CreateGame | Login | Friends | Leaderboard: ModernShell.multiplayer;
			default: null;
		};
		if (cards == null || LuaValue.isTrue(screen.hasEsc)) return;
		screen.hasEsc = LuaValue.flag(true);
		// (on PC, Esc is an ordinary key and does not call Input_Back)
		screen.onKey((screen:PageScreen, key) -> {
			if (key != Key.Escape || Popup.isAnyOpen() || cards.screen == null || !isAtTop(screen, name)) return false;
			if (cards == ModernShell.multiplayer) ModernShell.multiplayer.forgetPick();
			saveProfile(() -> Screen.open(cards.name));
			return true;
		});
	}

	static function isAtTop(screen:PageScreen, name:ScreenName):Bool
		return switch name {
			case InstantAction | CreateGame: (screen.page ?? 0) == 0;
			case JoinGame: !LuaValue.isTrue(screen.asksServerPassword);
			case Login: !LuaValue.isTrue(screen.asksLoginPassword);
			default: true;
		};

	/** Saves the profile if it changed, as the pages do when you leave them, and then goes
		on. **/
	static function saveProfile(then:() -> Void):Void {
		MenuFunctions.ifelm_shellscreen_fnPlaySound("shell_menu_exit");
		final save = GameState.ifs_saveop;
		if (save == null || !LuaValue.isTrue(GameState.ScriptCB_IsCurProfileDirty())) {
			then();
			return;
		}
		final profile = 1 + GameState.ScriptCB_GetPrimaryController();
		save.task = "SaveProfile";
		save.onSaved = then;
		save.onCanceled = then;
		save.name = GameState.ScriptCB_GetProfileName(profile);
		save.number = profile;
		MenuFunctions.ifs_movietrans_PushScreen(save);
	}
}

/** Each of these is only on some of the pages. **/
extern class PageScreen extends Screen {
	@:native("iPage") final page:Null<Int>;
	@:native("bPasswordMode") final asksServerPassword:LuaValue;
	@:native("bPasswordState") final asksLoginPassword:LuaValue;

	/** Ours. **/
	@:native("bfmenu_back") var hasEsc:LuaValue;
}
