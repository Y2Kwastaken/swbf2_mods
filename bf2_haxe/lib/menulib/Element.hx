package menulib;

/** Anything on a menu screen: a text, an image, a box with others in it. The game keeps
	them as Lua tables; these classes only describe those, so they also fit the elements
	of the game's and other mods' screens. Extend one to name the parts it holds. **/
extern class Element {
	/** Where it goes when the screen is built. Once it is on screen use `moveTo`. **/
	var x:Float;

	var y:Float;

	/** The part of the screen x and y count from: 0 is the left edge, 1 the right one. Null in
		a group. **/
	@:native("ScreenRelativeX") var screenX:Null<Float>;

	/** 0 is the top, 1 the bottom. **/
	@:native("ScreenRelativeY") var screenY:Null<Float>;

	/** The game's own object, or null until the screen is shown for the first time. **/
	@:native("cp") final handle:Null<Handle>;

	var visible(get, set):Bool;

	extern inline function moveTo(x:Float, y:Float):Void
		MenuFunctions.IFObj_fnSetPos(this, x, y);

	/** From 0 to 255 each. **/
	extern inline function setColor(red:Float, green:Float, blue:Float):Void
		MenuFunctions.IFObj_fnSetColor(this, red, green, blue);

	/** The part that reacts to the mouse, counted from the element's own position. Does
		nothing until the element is on screen. **/
	extern inline function setClickArea(left:Float, top:Float, right:Float, bottom:Float):Void
		if (handle != null) {
			MenuFunctions.ScriptCB_IFObj_RemoveHotSpot(handle);
			MenuFunctions.ScriptCB_IFObj_CreateHotSpot(handle, left, top, right, bottom);
		}

	private extern inline function get_visible():Bool
		return LuaValue.isTrue(MenuFunctions.IFObj_fnGetVis(this));

	private extern inline function set_visible(value:Bool):Bool {
		MenuFunctions.IFObj_fnSetVis(this, LuaValue.flag(value));
		return value;
	}
}

/** The game's side of an element. **/
extern class Handle {}
