package menulib;

/** What a function is given or gives back, however many that are. The first one is 0. **/
abstract LuaValues(Dynamic) {
	public var length(get, never):Int;

	public static inline function none():LuaValues
		return untyped __lua__("{ n = 0 }");

	inline function get_length():Int
		return untyped __lua__("{0}.n", this);

	@:arrayAccess public inline function get(index:Int):Dynamic
		return untyped __lua__("{0}[{1}]", this, index + 1);

	@:arrayAccess public function set(index:Int, value:Dynamic):Void {
		untyped __lua__("{0}[{1}] = {2}", this, index + 1, value);
		if (index >= length) untyped __lua__("{0}.n = {1}", this, index + 1);
	}

	public inline function isNumber(index:Int):Bool
		return untyped __lua__("(type({0}[{1}]) == 'number')", this, index + 1);

	public inline function isText(index:Int):Bool
		return untyped __lua__("(type({0}[{1}]) == 'string')", this, index + 1);

	public inline function isTable(index:Int):Bool
		return untyped __lua__("(type({0}[{1}]) == 'table')", this, index + 1);
}
