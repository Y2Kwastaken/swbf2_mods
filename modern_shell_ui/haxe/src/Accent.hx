import bf2lib.Types;
import menulib.LuaList;
import menulib.LuaMap;

/** The accent color (Options > Modern UI): of selected text and titles, and of the textures
	that have some of it. Those come in one set per color, drawn by tools/make_textures.py. **/
class Accent {
	static inline final PLAIN = "bfm_";

	static final amber = new Accent(PLAIN, {red: 242, green: 184, blue: 75});

	/** By the value of the setting. **/
	static final all = [
		"amber" => amber,
		"blue" => new Accent("bfmb_", {red: 110, green: 180, blue: 250}),
		"green" => new Accent("bfmg_", {red: 120, green: 210, blue: 128}),
		"red" => new Accent("bfmr_", {red: 240, green: 110, blue: 98}),
	];

	/** The one in use. Most of it is set while the menus are built, so a change shows the next
		time the game starts. **/
	public static var current(default, null) = amber;

	public final text:Color;

	/** What its textures' names start with, instead of bfm_. **/
	final prefix:String;

	function new(prefix:String, text:Color) {
		this.prefix = prefix;
		this.text = text;
	}

	public static function start():Void
		current = all[Settings.get(AccentColor)] ?? amber;

	/** The name of one of our textures in this color. Other names stay as they are. **/
	public static function texture(name:String):String {
		if (current == amber || AccentTextures.BFM_ACCENT_TEX[name] == null) return name;
		return current.prefix + name.substr(PLAIN.length);
	}

	/** For the game's color variables, which are lists. **/
	public static function textForLua():LuaList<Int>
		return LuaList.from([current.text.red, current.text.green, current.text.blue]);
}

/** Filled in by build.sh, in custom_gc_11.lua. **/
@:native("_G")
private extern class AccentTextures {
	/** The textures that look different in other colors. **/
	static final BFM_ACCENT_TEX:LuaMap<Int>;
}
