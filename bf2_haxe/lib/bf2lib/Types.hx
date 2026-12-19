package bf2lib;

/** A team number. Which side is which is up to the map. **/
enum abstract Team(Int) from Int to Int {
	var Neutral = 0;
	var One = 1;
	var Two = 2;
	var Three = 3;
	var Four = 4;
}

/** The four factions the stock game has music, voices and icons for. **/
enum abstract Faction(String) to String {
	var Republic = "rep";
	var CIS = "cis";
	var Empire = "imp";
	var Alliance = "all";
}

/** The era letter in a mission's name. **/
enum abstract Era(String) to String {
	var CloneWars = "c";
	var CivilWar = "g";

	/** An era that a mod adds. **/
	public static inline function named(letter:String):Era
		return cast letter;
}

/** The last part of a mission's name. **/
enum abstract Mode(String) to String {
	var Conquest = "con";
	var CaptureTheFlag = "ctf";
	var OneFlag = "1flag";
	var TeamDeathmatch = "tdm";
	var Hunt = "hunt";
	var Assault = "ass";
	var HeroAssault = "eli";
	var XL = "xl";
}

/** A unit or vehicle class (ODF name). Comes from bf2lib.names.*; for a class that
	is not listed there use `UnitClass.named("my_class")`. **/
abstract UnitClass(String) to String {
	inline function new(name:String)
		this = name;

	public static inline function named(name:String):UnitClass
		return new UnitClass(name);
}

/** A side's .lvl file: its units, its parts (repaints, scenery, packs) and its weapons. A
	class cannot be read from the wrong file. **/
abstract SideFile<U, P, W>(String) to String {
	public inline function new(path:String)
		this = path;

	/** Read these from the file, units first. A repaint (in `parts`) changes a unit that has to be
		loaded before it, often from another file. **/
	public inline function load(units:Array<U>, ?parts:Array<P>):Void
		LuaTools.readLayers(this, parts == null ? cast units : (cast units : Array<String>).concat(cast parts));
}

/** For side files without any. **/
abstract NoUnits(String) {}

abstract NoParts(String) {}

abstract NoWeapons(String) {}

/** A soldier, vehicle, building or other object in the world. **/
extern class GameObject {}

/** A unit class as the game hands it out (compare with Game.FindEntityClass). **/
extern class ClassHandle {}

extern class Region {}
extern class Timer {}
extern class AIGoal {}
extern class Matrix {}

/** A player or bot. **/
abstract Character(Int) {}

/** Most functions take an object's name or the object itself. **/
abstract ObjectRef(Dynamic) from String from GameObject {}

abstract RegionRef(Dynamic) from String from Region {}
abstract TimerRef(Dynamic) from String from Timer {}

/** For SetProperty and SetClassProperty. **/
abstract PropertyValue(Dynamic) from String from Float from Int {
	@:from static inline function fromClass(c:UnitClass):PropertyValue
		return (c : String);
}

/** "true" or "false" as text, where the game wants that. **/
enum abstract Flag(String) to String {
	var Yes = "true";
	var No = "false";

	@:from static inline function fromBool(b:Bool):Flag
		return b ? Yes : No;
}

/** Orders for Game.AddAIGoal. **/
enum abstract GoalType(String) to String {
	var Deathmatch;
	var Conquest;
	var Destroy;
	var Defend;
	var Follow;
	var CTF;
	var CTFOffense;
	var CTFDefense;
}

/** A Color Expression **/
@:structInit class Color {
	public final red:Int;
	public final green:Int;
	public final blue:Int;
}
