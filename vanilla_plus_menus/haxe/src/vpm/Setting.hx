package vpm;

/** The names in the settings file. The defaults are in `Settings`: all as in the stock game. **/
enum abstract Setting(String) to String {
	var Version = "version";
	var RememberPicks = "remember";

	/** "show" or "hide" **/
	var SpaceMaps = "space";

	/** The letters of those that are hidden: "a,1", see `HiddenEras`. **/
	var ErasHidden = "eras_hidden";

	/** Where those two count: "ia" is Instant Action, "both" also Create. **/
	var HideIn = "hide_in";

	/** One of `FirstPage`'s. **/
	var FirstPage = "first_page";

	var SkipLogos = "skip_logos";

	// (dinput8.dll reads these two itself)
	var HudSize = "hud";
	var HudPanels = "hudbg";

	/** The page that was open last, for `FirstPage`. **/
	var LastPage = "last_page";

	/** The number of the setup last saved or loaded. **/
	var LastSetup = "setup_slot";

	/** Both are `Picks`. `section` is "sp" or "mp", setups count from 1. **/
	public static inline function lastPicks(section:String):Setting
		return cast section + "_last";

	public static inline function setup(number:Int):Setting
		return cast "setup" + number;

	public static inline function setupName(number:Int):Setting
		return cast 'setup${number}_name';
}
