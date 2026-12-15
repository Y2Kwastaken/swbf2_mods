package bf2;

#if macro
import haxe.macro.Compiler;
import haxe.macro.Context;
import haxe.macro.Expr;
#end

/** One mission. Extend it and list it in Main with `Missions.add`. **/
#if !macro
abstract class Mission {
	public function new() {}

	/** ScriptInit: load files, set up the teams, sounds and camera. **/
	public abstract function init():Void;

	/** ScriptPostLoad: the map is loaded; start the objective and hook events. **/
	public abstract function postLoad():Void;
}
#end

class Missions {
	#if macro
	static final names:Array<String> = [];
	#else
	static final makers:Map<String, () -> Mission> = [];

	@:noCompletion public static function register(name:String, make:() -> Mission):Void
		makers[name.toLowerCase()] = make;

	/** Called by the small script the build writes for each mission. **/
	static function start(name:String):Void {
		final make = makers[name.toLowerCase()];
		if (make == null) throw 'no mission called $name';
		final mission = make();
		// (plain functions: the game calls these two globals itself)
		final init = () -> mission.init();
		final postLoad = () -> mission.postLoad();
		untyped __lua__("_G.ScriptInit = {0}", init);
		untyped __lua__("_G.ScriptPostLoad = {0}", postLoad);
	}

	/** Call last in main(). **/
	public static function ready():Void untyped __lua__("_G.BF2HX_start = {0}", start);
	#end

	/** `Missions.add("TISa_con", new MyMission())`: map, era letter, mode. The name has
		to match the addon.json of the project; the build checks that. **/
	public static macro function add(name:ExprOf<String>, mission:Expr):Expr {
		switch name.expr {
			case EConst(CString(s)):
				if (names.contains(s)) Context.error('Mission $s is added twice', name.pos);
				if (names.length == 0) Context.onAfterGenerate(() -> {
					final out = Context.definedValue("bf2-missions");
					if (out != null) sys.io.File.saveContent(out, names.join("\n") + "\n");
				});
				names.push(s);
			case _: Context.error("The mission name has to be written out as text", name.pos);
		}
		return macro bf2.Mission.Missions.register($name, () -> $mission);
	}
}
