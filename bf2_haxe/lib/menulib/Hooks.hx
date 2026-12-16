package menulib;

/** Adds to what the menus' own functions do, without replacing them. An error in what you
	add goes to the log and does not stop the menu. **/
class Hooks {
	static final added = new Map<String, Added>();

	/** Calls `run` each time the global function `name` has finished, with the first thing
		it was given: for functions of a screen that is the screen. Doing this twice adds it
		only once. **/
	public static function after<T>(name:String, run:T->Void):Void {
		final ours = hook(name);
		if (!ours.after.contains(run)) ours.after.push(run);
	}

	/** Lets `change` replace the first thing the global function `name` is given, each time
		before it runs: `Hooks.redirect("ScriptCB_SetIFScreen", name -> otherName)`. **/
	public static function redirect<T>(name:String, change:T->T):Void {
		final ours = hook(name);
		if (!ours.before.contains(change)) ours.before.push(change);
	}

	/** Makes a function callable from Lua under this name. **/
	public static function share(name:String, f:haxe.Constraints.Function):Void
		untyped __lua__("_G[{0}] = {1}", name, f);

	/** Runs `f`. An error in it goes to the log, with `what` in front. **/
	public static function attempt(what:String, f:() -> Void):Void
		untyped __lua__("local ok, problem = pcall({0}); if not ok then print('menulib: ' .. {1} .. ': ' .. tostring(problem)) end", f, what);

	static function hook(name:String):Added {
		final ours = added[name] ?? {before: [], after: []};
		added[name] = ours;
		install(name, (first:Dynamic) -> {
			for (change in ours.before) attempt("before " + name, () -> first = change(first));
			return first;
		}, (first:Dynamic) -> for (f in ours.after) attempt("after " + name, () -> f(first)));
		return ours;
	}

	// The menus can be loaded again while the game runs, and this script with them. The
	// game's functions are then either new, or still the ones hooked last time: those are
	// hooked afresh from the original, so nothing runs twice.
	static function install(name:String, before:Dynamic->Dynamic, after:Dynamic->Void):Void
		untyped __lua__("
			local name, before, after = {0}, {1}, {2}
			local all = _G.menulib_hooks or {}
			_G.menulib_hooks = all
			local now, last = _G[name], all[name]
			if type(now) ~= 'function' or (last and last.hook == now and last.owner == {3}) then return end
			local original = (last and last.hook == now) and last.original or now
			local hook = function(...)
				arg[1] = before(arg[1])
				local r1, r2, r3 = original(unpack(arg))
				after(arg[1])
				return r1, r2, r3
			end
			all[name] = { hook = hook, original = original, owner = {3} }
			_G[name] = hook
		", name, before, after, added);
}

private typedef Added = {
	final before:Array<Dynamic>;
	final after:Array<Dynamic>;
}
