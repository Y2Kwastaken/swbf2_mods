package bf2lib;

import bf2lib.Types;

/**
	The files of an installed addon (its data folder). Write paths with `/`.

		static final darkTimes = new AddonFiles("BDT");
		darkTimes.read("TIS/TIS.lvl", "TIS_conquest");

	The game has no way to ask where an addon is, so this goes by its folder name, as
	every addon does. List each folder under `needs` in your `Addon`: the build checks
	that, and the map stays out of the menu for players who do not have it.
**/
abstract AddonFiles(String) {
	public inline function new(folder:String) this = "..\\..\\addon\\" + folder + "\\data\\_LVL_PC\\";

	/** The addon this mission is in. **/
	public static var own(get, never):AddonFiles;

	static inline function get_own():AddonFiles return cast "dc:";

	/** The game's own files: `AddonFiles.game.read("TAT/tat2.lvl", "tat2_con")`. **/
	public static var game(get, never):AddonFiles;

	static inline function get_game():AddonFiles return cast "";

	/** The full path, for the functions in Game. **/
	public inline function path(file:String):String return this + StringTools.replace(file, "/", "\\");

	public function read(file:String, ?layer:String):Void {
		if (layer == null) Game.ReadDataFile(path(file)) else Game.ReadDataFile(path(file), layer);
	}

	/** Several layers at once: a second `read` would bring all that is outside of the layers again. **/
	public function readLayers(file:String, layers:Array<String>):Void
		LuaTools.readLayers(path(file), layers);

	/** Units from a side file of that addon. **/
	public function readUnits(file:String, units:Array<UnitClass>):Void
		LuaTools.readLayers(path(file), cast units);

	/** One bank of a sound file. **/
	public function readSound(file:String, bank:String):Void Game.ReadDataFile(path(file) + ";" + bank);

	public function openStream(file:String, stream:String):Int return Game.OpenAudioStream(path(file), stream);
}
