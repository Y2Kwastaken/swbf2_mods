package bf2lib;

/** Adds to what the menus' own functions do, without replacing them. An error in what you
	add goes to the log and does not stop the menu.

	A function has to exist already. Many are made by a script that loads later: hook those
	when that script has run, or try again before each script. Doing the same twice adds it
	only once. **/
class Hooks {
	static final hooked = new Map<String, Array<Addition>>();

	/** Calls `run` each time the global function `name` has finished, with the first thing
		it was given: for functions of a screen that is the screen. **/
	public static function after<T>(name:String, run:T->Void):Void
		add(name, run, call -> () -> run(call.arguments[0]));

	/** Lets `change` replace the first thing the global function `name` is given, each time
		before it runs: `Hooks.redirect("ScriptCB_SetIFScreen", name -> otherName)`. **/
	public static function redirect<T>(name:String, change:T->T):Void
		add(name, change, call -> {
			call.arguments[0] = change(call.arguments[0]);
			return null;
		});

	/** Calls `run` each time before the global function `name` runs, with all it was given.
		Give back a function to run afterwards, or null. **/
	public static function around(name:String, run:Call->Null<() -> Void>):Void
		add(name, run, run);

	/** Makes a function callable from Lua under this name. **/
	public static function share(name:String, f:haxe.Constraints.Function):Void
		untyped __lua__("_G[{0}] = {1}", name, f);

	/** Runs `f`. An error in it goes to the log, with `what` in front. **/
	public static function attempt(what:String, f:() -> Void):Void
		untyped __lua__("local ok, problem = pcall({0}); if not ok then print('bf2lib: ' .. {1} .. ': ' .. tostring(problem)) end", f, what);

	static function add(name:String, what:Dynamic, run:Call->Null<() -> Void>):Void {
		final additions = hooked[name] ?? [];
		hooked[name] = additions;
		if (!Lambda.exists(additions, addition -> addition.what == what)) additions.push({what: what, run: run});
		install(name, arguments -> before(name, additions, arguments), call -> finish(name, call));
	}

	static function before(name:String, additions:Array<Addition>, arguments:LuaValues):Call {
		final call = new Call(arguments);
		for (addition in additions)
			attempt("before " + name, () -> {
				final after = addition.run(call);
				if (after != null) call.after.push(after);
			});
		return call;
	}

	static function finish(name:String, call:Call):Void
		for (after in call.after) attempt("after " + name, after);

	/** Whose hooks these are. `ScriptMod` and `MenuMod` set it to the mod's id. Several mods run in the same match, each with its own copy of this
		class: the id tells another mod's hook, which stays, from the ones this mod left when it was loaded before. **/
	public static var mod = "";

	// The menus can be loaded again while the game runs, and this script with them. The game's functions are then either new, or
	// still have this mod's hook on them, maybe under another mod's: that one is found and does the new work from then on, so
	// nothing runs twice. Everything else that is there, another mod's hook too, is called as the original.
	static function install(name:String, before:LuaValues->Call, after:Call->Void):Void
		untyped __lua__("
			local name, before, after, mod = {0}, {1}, {2}, {3}
			local all = _G.bf2lib_hook_chain or {}
			_G.bf2lib_hook_chain = all
			local now = _G[name]
			if type(now) ~= 'function' then return end
			local entry = all[now]
			while entry do
				if entry.mod == mod then
					entry.before, entry.after = before, after
					return
				end
				entry = all[entry.original]
			end
			local mine = { mod = mod, original = now, before = before, after = after }
			local collect = function(...) return arg end
			local hook = function(...)
				local after = mine.after
				local call = mine.before(arg)
				if not call.skipped then call.results = collect(mine.original(unpack(arg))) end
				after(call)
				return unpack(call.results)
			end
			all[hook] = mine
			_G[name] = hook
		", name, before, after, mod);
}

private typedef Addition = {
	/** To find it again: what was given to `after`, `redirect` or `around`. **/
	final what:Dynamic;

	final run:Call->Null<() -> Void>;
}
