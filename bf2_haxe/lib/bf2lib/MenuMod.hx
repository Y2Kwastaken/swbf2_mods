package bf2lib;

/**
	A mod that is the main menus' script, run by the 1.3 patch from `custom_gc_N.lvl` (`vanilla_plus_menus`). Make it first in
	`main`:

		new MenuMod("my_menus", {title: "My Menus", version: "1.0"});

	`build.py` makes `<id>.lvl` from the script and a loader for every number.
**/
class MenuMod {
	/** True while the build only asks what the script is: it must not set anything up then (`if (MenuMod.describing) return;`). **/
	public static var describing(get, never):Bool;

	static function get_describing():Bool
		return untyped __lua__("(rawget(_G, 'BF2HX_DESCRIBING') ~= nil)");

	/** `id` is the name of the data file: lower case letters, digits and `_`. **/
	public function new(id:String, ?options:MenuModOptions) {
		Hooks.mod = id; // (before anything is hooked)
		final title = options?.title ?? id;
		final version = options?.version ?? "1.0";
		final variable = options?.loaderVariable ?? "";
		final describe = (say:haxe.Constraints.Function) -> {
			untyped __lua__("{0}('menumod', {1}, {2}, {3}, {4})", say, id, title, version, variable);
		};
		untyped __lua__("_G.BF2HX_describe = {0}", describe);
	}
}

typedef MenuModOptions = {
	final ?title:String;
	final ?version:String;

	/** The global the loaders set to say which one loaded the mod. Without one: `<id>_LoaderSlot`. An installer finds its own
		loaders by this name. **/
	final ?loaderVariable:String;
}
