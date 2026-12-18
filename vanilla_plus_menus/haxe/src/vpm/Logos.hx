package vpm;

import menulib.LuaList;
import menulib.Screen;

/** The "Skip Logos" setting: no pages before the menus, not even the first one with the legal
	text, which a click does not skip. **/
class Logos {
	/** Call this for the screen with the logos before it is added. **/
	public static function watch(screen:Screen):Void
		screen.onEnter((screen:LogoScreen, _) -> {
			// it goes to the menus by itself after its last page
			if (Settings.get(SkipLogos) == "on") screen.page = LogoPages.gLegalScreenList.length;
		});
}

private extern class LogoScreen extends Screen {
	/** Which page it shows, from 1. **/
	@:native("iOnPage") var page:Int;
}

@:native("_G")
private extern class LogoPages {
	static final gLegalScreenList:LuaList<{}>;
}
