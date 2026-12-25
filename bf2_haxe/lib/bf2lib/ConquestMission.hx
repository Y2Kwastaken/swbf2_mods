package bf2lib;

import bf2lib.Types;

/**
	A complete Conquest mission: say which map and which two armies, the rest is done as in
	the stock missions (memory, sounds, music, teams, the objective).

		new ConquestMission(Maps.mine, StockArmies.empire(imp_hero_darthvader), StockArmies.alliance(all_hero_leia))

	For anything it does not cover, extend it and override `init` or `postLoad`; call
	`super.init()` there.
**/
class ConquestMission extends LandMission {
	function begin():Void Objectives.conquest({
		teamATT: One,
		teamDEF: Two,
		textATT: "game.modes.con",
		textDEF: "game.modes.con2",
		multiplayerRules: true,
	}, map.posts).Start();
}

/** What a Conquest mission needs to know about its map. Write it once and use it for
	every era. **/
typedef ConquestMap = {
	/** Where the map is: `new AddonFiles("BDT")`, `AddonFiles.own` or `AddonFiles.game`. **/
	var files:AddonFiles;

	/** The map file, such as "TIS/TIS.lvl", and its Conquest layer, if that is one. **/
	var file:String;

	var ?layer:String;

	/** Command posts, as named in the map. **/
	var posts:Array<String>;

	/** Stock planet whose unit sounds and music are used. **/
	var planet:Planet;

	/** Another one for the Galactic Civil War, where a planet only has one era. **/
	var ?civilWarPlanet:Planet;

	/** Views for the spawn screen: one or more `Game.AddCameraShot`. **/
	var camera:() -> Void;

	/** Such as "Load/loadscreen.lvl". **/
	var ?loadingScreen:String;

	/** One is picked at random. Leave out if the map has its sky built in. **/
	var ?skies:Array<Sky>;

	/** The map's own sounds. **/
	var ?sounds:Array<SoundBank>;

	/** More planets' sounds, for vehicles and natives that the map's own planet does not have: without them those make no sound.
		`lab drill` names what is missing. Only small tables: the sounds themselves are in one file for all. **/
	var ?also:{?cloneWars:Array<Planet>, ?civilWar:Array<Planet>};

	/** How high one can fly. **/
	var ?ceiling:Float;

	/** Units on the field per team; 20 if left out. **/
	var ?units:Int;

	/** 150 if left out. **/
	var ?reinforcements:Int;

	/** Changes to the memory the game sets aside, after the usual `Pools.landMap`. **/
	var ?pools:() -> Void;

	/** Reads more side files, such as the map's turrets. **/
	var ?load:() -> Void;

	/** Places that one can fall into and never leave. Whoever is there for ten seconds dies; see `FallNet`. **/
	var ?pits:Array<bf2lib.FallNet.Pit>;

	/** Runs once the battle starts: doors, teleporters, ... **/
	var ?start:() -> Void;

	var ?birdsAndFish:Bool;

	/** Room for flags and capes, for a map with very many. **/
	var ?cloth:Int;
}

typedef Sky = {
	var file:String;
	var layer:String;
	var ?dense:Bool;

	/** Makes leaves blow. **/
	var ?wind:Bool;

	/** A layer of the map that goes with this sky, such as its light and rain. **/
	var ?mapLayer:String;
}

typedef SoundBank = {
	/** Such as "sound/itt.lvl". **/
	var file:String;

	var bank:String;
	var ?stream:String;
}

/** The sound banks of the stock planets. A few only have one era. **/
enum abstract Planet(String) {
	/** Only Galactic Civil War. **/
	var Bespin = "bes2";
	var Coruscant = "cor1";
	var Dagobah = "dag1";
	var DeathStar = "dea1";
	/** Only Galactic Civil War. **/
	var Endor = "end1";
	var Felucia = "fel1";
	/** Only Clone Wars. **/
	var Geonosis = "geo1";
	/** Only Galactic Civil War. **/
	var Hoth = "hot1";
	var JabbasPalace = "tat3";
	var Kamino = "kam1";
	var Kashyyyk = "kas2";
	var MosEisley = "tat2";
	var Mustafar = "mus1";
	var Mygeeto = "myg1";
	var Naboo = "nab2";
	var PolisMassa = "pol1";
	var RhenVar = "rhn2";
	var TantiveIV = "tan1";
	var Utapau = "uta1";
	var Yavin = "yav1";

	/** "cor1" -> "cor", as in the names of its music. **/
	public inline function code():String return this.substr(0, 3);

	public inline function file():String return "sound\\" + code() + ".lvl";

	public function read(cloneWars:Bool):Void {
		final only:Null<Bool> = switch (cast this : Planet) {
			case Geonosis: true;
			case Bespin | Endor | Hoth: false;
			case _: null;
		}
		Game.ReadDataFile(file() + ";" + this + ((only == null ? cloneWars : only) ? "cw" : "gcw"));
	}

	/** The ambience stream; most are named after the planet. **/
	public function stream():String return switch (cast this : Planet) {
		case Kashyyyk: "kas";
		case Endor: "end1gcw";
		case Hoth: "hot1gcw";
		case Geonosis: "geo1cw";
		case _: this;
	}
}
