import bf2lib.Types;
import menulib.LuaList;

/** The colors of the game's menus: it reads these each time something is picked or let go, so
	they count for every screen. **/
@:native("_G")
extern class MenuColors {
	static var gSelectedTextColor:LuaList<Int>;
	static var gSelectedTextAlpha:Float;
	static var gUnselectedTextColor:LuaList<Int>;
	static var gUnselectedTextAlpha:Float;
	static var gTitleTextColor:LuaList<Int>;
	static var gTitleTextAlpha:Float;

	/** How far the picked button fades in and out. **/
	static var gButton_MinHilightAlpha:Float;

	static var gButton_MaxHilightAlpha:Float;

	static inline function set(accent:Color):Void
		MenuColorSetter.set(accent);
}

private class MenuColorSetter {
	public static function set(accent:Color):Void {
		MenuColors.gSelectedTextColor = list(accent);
		MenuColors.gSelectedTextAlpha = 1;
		MenuColors.gUnselectedTextColor = list({red: 243, green: 237, blue: 228}); // soft white
		MenuColors.gUnselectedTextAlpha = 0.85;
		MenuColors.gTitleTextColor = list(accent);
		MenuColors.gTitleTextAlpha = 1;
		MenuColors.gButton_MinHilightAlpha = 0.75;
		MenuColors.gButton_MaxHilightAlpha = 1;
	}

	static function list(color:Color):LuaList<Int>
		return LuaList.from([color.red, color.green, color.blue]);
}
