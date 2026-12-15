package bf2;

import bf2.Types;

/** Hands Haxe values to the game as plain Lua tables (see tools/shim.lua). **/
class LuaTools {
	/** ReadDataFile(path, names[0], names[1], ...) **/
	public static function readLayers(path:String, names:Array<String>):Void
		untyped __lua__("ReadDataFile({0}, unpack(BF2HX_list({1})))", path, names);

	/** A Haxe array as a Lua list that starts at 1. **/
	public static inline function list<T>(items:Array<T>):lua.Table<Int, T>
		return untyped __lua__("BF2HX_list({0})", items);

	/** A Haxe { ... } as a Lua table without Haxe's extra field. **/
	public static inline function plain<T:{}>(object:T):T
		return untyped __lua__("BF2HX_plain({0})", object);

	/** The game's random whole number, 0 up to but not including `n`. **/
	public static inline function random(n:Int):Int
		return (untyped __lua__("math.random({0})", n) : Int) - 1;
}
