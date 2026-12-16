package menulib;

/** Lua's yes and no: in the game's scripts 1 (or anything else) is yes, nil is no. **/
abstract LuaValue(Dynamic) {
	public static inline function isTrue(value:LuaValue):Bool
		return untyped __lua__("(not not {0})", value);

	/** 1 or nil **/
	public static inline function flag(value:Bool):LuaValue
		return untyped __lua__("({0} and 1 or nil)", value);
}
