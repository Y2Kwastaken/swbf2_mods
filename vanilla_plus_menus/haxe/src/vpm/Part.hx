package vpm;

import menulib.Element;
import menulib.LuaValue;
import menulib.Screen;

/** Any part of any screen, with what we have to know or note down about it. **/
extern class Part extends Element {
	/** "image", "text", "border", "container", "screen"... **/
	final type:Null<String>;

	// the rectangle of an image or border
	@:native("localpos_l") final left:Null<Float>;
	@:native("localpos_r") final right:Null<Float>;

	/** Ours: its place counts from the whole screen, not from the 4:3 part of it. **/
	@:native("vpm_wide") var isFullWidth:LuaValue;

	/** All parts of a screen by their names. **/
	static inline function of(screen:Screen):Map<String, Part>
		return Parts.of(screen);
}

private class Parts {
	public static function of(screen:Screen):Map<String, Part> {
		final parts = new Map<String, Part>();
		untyped __lua__("for name, part in pairs({0}) do if type(part) == 'table' and type(name) == 'string' then ({1})(name, part) end end",
			screen, (name:String, part:Part) -> parts[name] = part);
		return parts;
	}
}
