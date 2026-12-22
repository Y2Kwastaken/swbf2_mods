package vpm;

import bf2lib.Hooks;
import menulib.LuaValue;
import menulib.Screen;
import menulib.ScreenName;
import menulib.Text;

/** "Battlefront Plus 0.2.4" in the bottom right corner of the main pages: online everyone needs the same version, so players can
	compare. It is the version the pack's installer wrote down, so it is right after a patch too, and there is no text when these menus were
	installed by themselves. **/
class PackVersion {
	static final pages:Array<ScreenName> = [Campaign, GalacticConquest, InstantAction, Career, JoinGame, CreateGame];

	static inline final WIDTH = 200;
	static inline final HEIGHT = 20;

	// from the corner of the game's safe area, which ends 5% before each edge of the screen: under the Launch button
	static inline final RIGHT = 30;
	static inline final BELOW = 11;

	/** Call this for each screen before it is added. **/
	public static function show(screen:Screen, name:ScreenName):Void {
		if (!pages.contains(name)) return;
		if (!Widescreen.isOn() && (name == InstantAction || name == CreateGame)) return; // (in 4:3 the box with the map's description is there)
		final version = installed();
		if (version == "") return;
		final restore = Widescreen.atFullWidth();
		final text = Text.create({
			text: "Battlefront Plus " + version,
			x: RIGHT - WIDTH,
			y: BELOW,
			width: WIDTH,
			height: HEIGHT,
			align: Right,
			valign: Top,
			font: Tiny,
			animated: false,
			color: {red: 160, green: 160, blue: 160},
		});
		text.screenX = 1;
		text.screenY = 1;
		restore();
		(cast text : Part).isFullWidth = LuaValue.flag(true);
		untyped screen.vpm_pack_version = text;
	}

	/** "" if the pack is not there, or its dinput8.dll. **/
	static function installed():String {
		var version = "";
		Hooks.attempt("asking for the pack's version", () -> if (Installer.vpm_PackVersion != null) version = Installer.vpm_PackVersion() ?? "");
		return version;
	}
}

/** What dinput8.dll adds. Null without it, or with one from before pack 0.2.4. **/
@:native("_G")
private extern class Installer {
	static final vpm_PackVersion:Null<() -> Null<String>>;
}
