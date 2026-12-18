package vpm;

import menulib.LuaValue;
import menulib.Screen;
import menulib.ScreenName;

/** The "First Page" setting: the game always starts on Campaign, also after a match, and this
	goes on from there.

	Campaign opens first all the same, because it sets up what the others count on. **/
class FirstPage {
	/** The setting's values. **/
	public static inline final CAMPAIGN = "campaign";

	public static inline final INSTANT_ACTION = "instant";
	public static inline final JOIN = "join";
	public static inline final LAST_USED = "last";

	/** What "Last Used" remembers. **/
	static final pages:Array<ScreenName> = [Campaign, GalacticConquest, InstantAction, Career, JoinGame, CreateGame];

	/** Until the first page has opened. (The menus start anew after each match.) **/
	static var isWaiting = true;

	/** Call this for each screen before it is added. **/
	public static function watch(screen:Screen, name:ScreenName):Void {
		if (!pages.contains(name)) return;
		var goes = false;
		screen.onEnter((_, _) -> {
			goes = name == Campaign && isWaiting && isFree();
			isWaiting = false;
			if (!goes && Settings.get(FirstPage) == LAST_USED && Settings.get(LastPage) != name) Settings.save(LastPage, name);
		});
		// (not while Campaign is still opening)
		if (name == Campaign) screen.onUpdate((screen:Screen, _) -> {
			if (!goes) return;
			goes = false;
			open(screen);
		});
	}

	static function open(screen:Screen):Void {
		final page:ScreenName = switch Settings.get(FirstPage) {
			case INSTANT_ACTION: InstantAction;
			case JOIN: JoinGame;
			case LAST_USED: Settings.get(LastPage) ?? Campaign;
			default: Campaign;
		}
		if (page == Campaign || !pages.contains(page)) return;
		if (page == JoinGame || page == CreateGame) GameState.fnPCMainTabs_Multi(screen, null);
		else Screen.open(page);
	}

	/** Campaign itself goes on with a training or a campaign that was under way. **/
	static function isFree():Bool
		return !LuaValue.isTrue(GameState.ScriptCB_GetInTrainingMission()) && !LuaValue.isTrue(GameState.ScriptCB_IsCampaignStateSaved());
}
