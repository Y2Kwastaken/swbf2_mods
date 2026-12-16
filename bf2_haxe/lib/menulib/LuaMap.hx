package menulib;

/** A table of the game's scripts with names as keys: `tabs["_opt_host"]`. **/
abstract LuaMap<T>(Dynamic) {
	@:arrayAccess public inline function get(name:String):Null<T>
		return untyped __lua__("{0}[{1}]", this, name);
}
