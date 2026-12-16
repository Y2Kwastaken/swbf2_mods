import GameState;
import menulib.Hooks;
import menulib.LuaValue;
import menulib.MenuFunctions;
import menulib.Screen;
import menulib.ScreenName;

class SingleplayerCards extends CardScreen {
	static inline final INSTANT_ACTION = "bfm_instant";
	static inline final GALACTIC_CONQUEST = "bfm_gc";
	static inline final CAMPAIGN = "bfm_campaign";

	/** Set when the game starts with Settings > Start screen on Instant Action. **/
	var skipsCards = false;

	public function new() {
		super("ifs_bfm_sp_home", [
			{
				tag: INSTANT_ACTION,
				icon: "bfm_icon_instant",
				nameKey: "ifs.instant.title",
				description: "Any map, era and mode, with your own rules",
				screen: InstantAction,
			},
			{
				tag: GALACTIC_CONQUEST,
				icon: "bfm_icon_gc",
				nameKey: "ifs.meta.title",
				description: "Take the galaxy one planet at a time",
				screen: GalacticConquest,
			},
			{
				tag: CAMPAIGN,
				icon: "bfm_icon_campaign",
				nameKey: "ifs.sp.campaign",
				description: "Story missions, training and saved games",
				screen: Campaign,
			},
		], {tag: "bfm_career", nameKey: "ifs.main.career", screen: Career});

		// the menus are loaded again after each match, and the game still knows what that was
		lastPlayed = switch GameState.ScriptCB_GetGameRules() {
			case GameRules.InstantAction: INSTANT_ACTION;
			case GameRules.GalacticConquest: GALACTIC_CONQUEST;
			case GameRules.Campaign: CAMPAIGN;
			default: null;
		};
	}

	public function show():Void {
		CardScreen.clearPlaylist();
		Screen.open(name);
	}

	public function build():Void {
		final screen = buildCards({
			section: Singleplayer,
			tabs: MenuFunctions.gPCSinglePlayerTabsLayout,
			background: "single_player_campaign",
			opening: leaveMultiplayer,
		});
		screen.onUpdate((screen:Screen, _) -> {
			if (!skipsCards) return;
			skipsCards = false;
			pick(screen, INSTANT_ACTION);
		});
		Hooks.share("fnPCMainTabs_Single", show);
		Hooks.redirect("ifs_movietrans_PushScreen", firstScreen);
	}

	function open(target:ScreenName):Void
		Screen.open(target);

	function otherCards():CardScreen
		return ModernShell.multiplayer;

	/** At the start and after a match the game goes to the Campaign screen: the cards take its
		place. Not after training or in the middle of a campaign, Campaign handles those. **/
	function firstScreen(next:Screen):Screen {
		if (next != GameState.ifs_sp_campaign) return next;
		if (LuaValue.isTrue(GameState.ScriptCB_GetInTrainingMission())) return next;
		if (LuaValue.isTrue(GameState.ScriptCB_IsCampaignStateSaved())) return next;
		if (Settings.get(StartScreen) == "instant") skipsCards = true;
		return screen;
	}

	/** The same as the game's Campaign screen does. **/
	static function leaveMultiplayer():Void {
		final no = LuaValue.flag(false);
		GameState.ScriptCB_SetConnectType("wan");
		GameState.ScriptCB_CancelLogin();
		GameState.ScriptCB_SetConnectType("lan");
		if (GameState.ifs_sp != null) GameState.ifs_sp.isSplitScreen = no;
		GameState.ScriptCB_SetSplitscreen(no);
		GameState.ScriptCB_CancelLogin();
		GameState.ScriptCB_CloseNetShell(LuaValue.flag(true));
		GameState.ScriptCB_SetInNetGame(no);
		GameState.ScriptCB_SetGameRules(GameRules.InstantAction);
	}
}
