package bf2lib;

#if macro
import haxe.io.Path;
import haxe.macro.Context;
import sys.FileSystem;
import sys.io.File;
#end

/** What a mod's `mod.json` says, read while the mod is compiled. **/
class ModInfo {
	/** The mod's version, so it is written in one place only. **/
	public static macro function version() {
		// From the source file up, not from the current folder: the editor compiles every mod at once from bf2_haxe
		final source = Context.getPosInfos(Context.currentPos()).file;
		var folder = Path.directory(FileSystem.absolutePath(source));
		while (folder != "" && folder != Path.directory(folder)) {
			final path = Path.join([folder, "mod.json"]);
			if (FileSystem.exists(path)) {
				Context.registerModuleDependency(Context.getLocalModule(), path);
				final info: {version: String} = haxe.Json.parse(File.getContent(path));
				return macro $v{info.version};
			}
			folder = Path.directory(folder);
		}
		return Context.error('There is no mod.json in the folders above $source', Context.currentPos());
	}
}
