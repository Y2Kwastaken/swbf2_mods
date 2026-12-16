import GameState;
import menulib.Hooks;
import menulib.LuaValue;
import menulib.MenuFunctions;
import menulib.Screen;
import menulib.ScreenName;

class MultiplayerCards extends CardScreen {
	static inline final JOIN = "bfm_join";
	static inline final HOST = "bfm_host";

	/** What was picked before logging in. **/
	var afterLogin:Null<ScreenName>;

	public function new() {
		super("ifs_bfm_mp_home", [
			{
				tag: JOIN,
				icon: "bfm_icon_join",
				nameKey: "ifs.mp.tabs.join",
				description: "Browse servers and jump into a match",
				screen: JoinGame,
			},
			{
				tag: HOST,
				icon: "bfm_icon_host",
				nameKey: "ifs.mp.tabs.create",
				description: "Pick maps and rules and host your own game",
				screen: CreateGame,
			},
			{
				tag: "bfm_leader",
				icon: "bfm_icon_leader",
				nameKey: "ifs.mp.tabs.leaderboard",
				description: "See how players rank online",
				screen: Leaderboard,
			},
		], {tag: "bfm_account", nameKey: "ifs.mp.tabs.gamespy", screen: Login});

		// the menus are loaded again after each match, and the game still knows what that was
		if (GameState.ScriptCB_GetGameRules() == Multiplayer)
			lastPlayed = LuaValue.isTrue(GameState.ScriptCB_GetWasHost()) ? HOST : JOIN;
	}

	/** Like the game's own Multiplayer tab, but to the cards and not to the server list. Who is
		hosting still goes back to their lobby. **/
	public function show():Void {
		CardScreen.clearPlaylist();
		if (isLoggedIn() && LuaValue.isTrue(GameState.ScriptCB_GetAmHost())) {
			enterMultiplayer();
			Screen.open(CreateGame);
		} else {
			Screen.open(name);
		}
	}

	public function build():Void {
		buildCards({
			section: Multiplayer,
			tabs: MenuFunctions.gPCMultiPlayerTabsLayout,
			opening: enterMultiplayer,
		});
		Hooks.share("fnPCMainTabs_Multi", show);
		Hooks.redirect("ScriptCB_SetIFScreen", afterLoginScreen);
	}

	/** The player left without logging in. **/
	public function forgetPick():Void
		afterLogin = null;

	/** All pages but the account itself need a login first. **/
	function open(target:ScreenName):Void {
		if (target == Login || isLoggedIn()) {
			afterLogin = null;
			Screen.open(target);
			return;
		}
		afterLogin = target;
		final login = GameState.ifs_mpgs_login;
		if (login != null) login.logsInAlone = LuaValue.flag(true);
		Screen.open(Login);
	}

	function otherCards():CardScreen
		return ModernShell.singleplayer;

	/** The login screen always goes on to the server list: this makes it what was picked. **/
	function afterLoginScreen(next:ScreenName):ScreenName {
		if (afterLogin == null || next == Login) return next;
		final picked = afterLogin;
		afterLogin = null;
		return next == JoinGame && isLoggedIn() ? picked : next;
	}

	static function enterMultiplayer():Void {
		if (GameState.ifs_main != null) GameState.ifs_main.isMultiplayer = LuaValue.flag(true);
		GameState.ScriptCB_SetGameRules(GameRules.Multiplayer);
	}

	static inline function isLoggedIn():Bool
		return LuaValue.isTrue(GameState.ScriptCB_IsLoggedIn());
}
