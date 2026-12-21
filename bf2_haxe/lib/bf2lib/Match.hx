package bf2lib;

import bf2lib.Types;

/** For a script that runs in every match, such as the 1.3 patch's `user_script_N`. It runs
	before the mission has read anything, so it has to wait for the units, and it learns what the
	mission reads by watching `ReadDataFile`.

	```haxe
	Match.whenUnitsLoaded(() -> {
		if (Match.wasRead(BfxSides.rep, BfxRep.rep_inf_ep3_rifleman)) ...
	});
	```

	Missions do not read everything: a script that changes a class has to know that the class is
	in the match (see `wasRead`), or it asks the game for what is not there. **/
class Match {
	/** What a read without names is written down as. **/
	static inline final ALL = "*";

	static var started = false;
	static var done = false;
	static var read:Array<String> = [];
	static final waiting:Array<() -> Void> = [];

	/** Runs `run` once in each match, when its first team gets a unit class. By then the mission has read
		the side files, and has not yet set anything up with them. **/
	public static function whenUnitsLoaded(run:() -> Void):Void {
		waiting.push(run);
		if (started) return;
		started = true;
		Hooks.around("ReadDataFile", watch);
		if (!untyped __lua__("(type(_G.AddUnitClass) == 'function')")) Log.print("Match: AddUnitClass does not exist (yet), nothing will run");
		Hooks.around("AddUnitClass", ready);
	}

	/** Did this match read `unit` from `file`? (`wasRead(Sides.rep, Rep.rep_inf_ep3_rifleman)`) **/
	public static function wasRead<U, P, W>(file:SideFile<U, P, W>, unit:U):Bool
		return wasReadNamed(file, cast unit);

	/** The same for a layer or class with a name that the game's files do not list. A file read
		without names counts as every name. **/
	public static function wasReadNamed(file:String, name:String):Bool
		return read.contains(key(file, name)) || read.contains(key(file, ALL));

	static function watch(call:Call):Null<() -> Void> {
		if (!call.arguments.isText(0)) return null;
		final path = normal(call.arguments[0]);
		if (path == "ingame.lvl") { // every mission starts with this: a new match
			read = [];
			done = false;
			// (what map this is, is not asked: the mission knows, and a patch of the mission says so. See `ScriptMod.missions`)
		} else if (contains(path, "side\\")) {
			var named = false;
			for (i in 1...call.arguments.length)
				if (call.arguments.isText(i)) {
					read.push(key(path, call.arguments[i]));
					named = true;
				}
			if (!named) read.push(key(path, ALL));
		}
		return null;
	}

	static function ready(call:Call):Null<() -> Void> {
		if (done) return null;
		done = true;
		for (run in waiting) Hooks.attempt("Match", run);
		return null;
	}

	static function key(file:String, name:String):String
		return normal(file) + "|" + lower(name);

	static inline function lower(s:String):String
		return untyped __lua__("string.lower({0})", s);

	static inline function contains(s:String, part:String):Bool
		return untyped __lua__("(string.find({0}, {1}, 1, true) ~= nil)", s, part);

	/** "SIDE/BFX\\rep.lvl" and "side\\bfx\\rep.lvl" are the same file. **/
	static inline function normal(path:String):String
		return untyped __lua__("string.lower((string.gsub({0}, '/', '\\\\')))", path);
}
