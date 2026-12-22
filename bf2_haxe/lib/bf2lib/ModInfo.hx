package bf2lib;

#if macro
import haxe.macro.Context;
import sys.FileSystem;
import sys.io.File;
#end

/** What a mod's `mod.json` says, read while the mod is compiled. **/
class ModInfo {
	/** The mod's version, so it is written in one place only. **/
	public static macro function version() {
		// (the menus' Haxe project is a folder inside the mod's)
		for (path in ["mod.json", "../mod.json"]) {
			if (!FileSystem.exists(path)) continue;
			Context.registerModuleDependency(Context.getLocalModule(), path);
			final info: {version: String} = haxe.Json.parse(File.getContent(path));
			return macro $v{info.version};
		}
		return Context.error("There is no mod.json beside build.hxml", Context.currentPos());
	}
}
