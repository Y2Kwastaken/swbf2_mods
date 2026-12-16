package bf2lib;

/** One mission: the script that runs for one map, era and mode. Extend it and give it to
	a map of your `Addon`. All missions are made when the script starts, so call the
	game's functions in `init` and `postLoad`, not in `new`. **/
abstract class Mission {
	public function new() {}

	/** ScriptInit: load files, set up the teams, sounds and camera. **/
	public abstract function init():Void;

	/** ScriptPostLoad: the map is loaded; start the objective and hook events. **/
	public abstract function postLoad():Void;
}
