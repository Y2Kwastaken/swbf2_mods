package menulib;

/** A list that belongs to the game's scripts. Use it like an array: the first item is 0
	here, although it is 1 in Lua. **/
abstract LuaList<T>(Dynamic) {
	public var length(get, never):Int;

	/** A table that is a list as well as something else, such as a box of checkboxes. **/
	public static inline function of<T>(table:Null<{}>):LuaList<T>
		return untyped __lua__("({0} or {})", table);

	/** A new Lua list with these items, to give to the game. **/
	public static function from<T>(items:Array<T>):LuaList<T> {
		// Without a length in it, so Lua counts: the game adds to its lists by writing after
		// the last item, and a length (also the one table.insert keeps) would stay behind.
		final list:Dynamic = untyped __lua__("{}");
		for (i => item in items) untyped __lua__("{0}[{1}] = {2}", list, i + 1, item);
		return cast list;
	}

	inline function get_length():Int
		return untyped __lua__("_G.table.getn({0})", this);

	@:arrayAccess public inline function get(index:Int):T
		return untyped __lua__("{0}[{1}]", this, index + 1);

	/** Only for an item that is there already, see `push`. **/
	@:arrayAccess public inline function set(index:Int, item:T):Void
		untyped __lua__("{0}[{1}] = {2}", this, index + 1, item);

	/** Adds an item at the end. **/
	public function push(item:T):Void
		untyped __lua__("
			local count = _G.table.getn({0}) + 1
			{0}[count] = {1}
			if _G.table.getn({0}) ~= count then _G.table.setn({0}, count) end
		", this, item);

	public inline function iterator():LuaListIterator<T>
		return new LuaListIterator(this);
}

class LuaListIterator<T> {
	final list:Dynamic;
	final length:Int;
	var index = 0;

	public inline function new(list:Dynamic) {
		this.list = list;
		length = untyped __lua__("_G.table.getn({0})", list);
	}

	public inline function hasNext():Bool
		return index < length;

	public inline function next():T {
		index++;
		return untyped __lua__("{0}[{1}]", list, index);
	}
}
