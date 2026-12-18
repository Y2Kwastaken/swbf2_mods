/** The names in the settings file. **/
enum abstract Setting(String) to String {
	var Version = "version";
	var AccentColor = "accent";
	var StartScreen = "start";
	var Background = "background";
	var RememberPicks = "remember";
	var InstantActionSpace = "ia_space";

	/** Those that are hidden, see `HiddenEras`. **/
	var InstantActionEras = "ia_eras_hidden";

	// (dinput8.dll reads these two itself)
	var HudSize = "hud";
	var HudPanels = "hudbg";

	/** "1" logs what the mouse is on, see `DebugMouse`. Only by hand in the file. **/
	var Debug = "debug";

	/** The number of the setup last saved or loaded. **/
	var LastSetup = "setup_slot";

	/** v1.2's only setup. **/
	var OldSetup = "setup";

	/** Both are `Picks`. `section` is "sp" or "mp", setups count from 1. **/
	public static inline function lastPicks(section:String):Setting
		return cast section + "_last";

	public static inline function setup(number:Int):Setting
		return cast "setup" + number;

	public static inline function setupName(number:Int):Setting
		return cast 'setup${number}_name';
}
