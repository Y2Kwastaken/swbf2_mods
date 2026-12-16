package menulib;

/** A table of the game's scripts with names as keys: `tabs["_opt_host"]`. **/
abstract LuaMap<T>(Dynamic) {
	@:arrayAccess public inline function get(name:String):Null<T>
		return untyped __lua__("{0}[{1}]", this, name);

	/** Null takes the name out of the table. **/
	@:arrayAccess public inline function set(name:String, value:Null<T>):Void
		untyped __lua__("{0}[{1}] = {2}", this, name, value);
}
