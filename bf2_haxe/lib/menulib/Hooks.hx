package menulib;

/** Adds to what the menus' own functions do, without replacing them. **/
class Hooks {
	static final added = new Map<String, Array<Dynamic>>();

	/** Calls `run` each time the global function `name` has finished, with the first thing
		it was given: for functions of a screen that is the screen. An error in `run` goes
		to the log and does not stop the menu. Doing this twice adds it only once. **/
	public static function after<T>(name:String, run:T->Void):Void {
		final ours = added[name] ?? [];
		added[name] = ours;
		if (!ours.contains(run)) ours.push(run);
		install(name, (first:Dynamic) -> for (f in ours) attempt("after " + name, () -> f(first)));
	}

	/** Makes a function callable from Lua under this name. **/
	public static function share(name:String, f:haxe.Constraints.Function):Void
		untyped __lua__("_G[{0}] = {1}", name, f);

	/** Runs `f`. An error in it goes to the log, with `what` in front. **/
	public static function attempt(what:String, f:() -> Void):Void
		untyped __lua__("local ok, problem = pcall({0}); if not ok then print('menulib: ' .. {1} .. ': ' .. tostring(problem)) end", f, what);

	// The menus can be loaded again while the game runs, and this script with them. The
	// game's functions are then either new, or still the ones hooked last time: those are
	// hooked afresh from the original, so nothing runs twice.
	static function install(name:String, run:Dynamic->Void):Void
		untyped __lua__("
			local name, run = {0}, {1}
			local all = _G.menulib_hooks or {}
			_G.menulib_hooks = all
			local now, last = _G[name], all[name]
			if type(now) ~= 'function' or (last and last.hook == now and last.owner == {2}) then return end
			local original = (last and last.hook == now) and last.original or now
			local hook = function(a, b, c, d, e, f)
				local r1, r2, r3 = original(a, b, c, d, e, f)
				run(a)
				return r1, r2, r3
			end
			all[name] = { hook = hook, original = original, owner = {2} }
			_G[name] = hook
		", name, run, added);
}
