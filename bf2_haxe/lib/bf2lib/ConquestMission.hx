package bf2lib;

import bf2lib.Types;

/**
	A complete Conquest mission: say which map and which two armies, the rest is done as in
	the stock missions (memory, sounds, music, teams, the objective).

		new ConquestMission(Maps.mine, StockArmies.empire(imp_hero_darthvader), StockArmies.alliance(all_hero_leia))

	For anything it does not cover, extend it and override `init` or `postLoad`; call
	`super.init()` there.
**/
class ConquestMission extends Mission {
	final map:ConquestMap;

	/** Team one. **/
	final attackers:Army;

	/** Team two. **/
	final defenders:Army;

	var loadVehicles:Null<() -> Void> = null;
	var twoLegged = 0;
	var sixLegged = 0;
	final spots:Array<{spot:String, side:Faction, vehicle:UnitClass}> = [];

	public function new(map:ConquestMap, attackers:Army, defenders:Army) {
		super();
		this.map = map;
		this.attackers = attackers;
		this.defenders = defenders;
	}

	/** Reads the side files with the map's vehicles. They appear on the spots where the map
		names them. Walkers need room: how many with two legs (AT-ST) and six (AT-TE). **/
	public function vehicles(load:() -> Void, twoLegged:Int = 0, sixLegged:Int = 0):ConquestMission {
		loadVehicles = load;
		this.twoLegged = twoLegged;
		this.sixLegged = sixLegged;
		return this;
	}

	/** Puts another vehicle on one of the map's vehicle spots, for when that side holds it. **/
	public function vehicleAt(spot:String, side:Faction, vehicle:UnitClass):ConquestMission {
		spots.push({spot: spot, side: side, vehicle: vehicle});
		return this;
	}

	/** More texts to read, such as unit names. **/
	function readTexts():Void {}

	/** Memory that has to be set before the side files are read. **/
	function makeRoom():Void Pools.combos(map.cloth ?? 20);

	public function init():Void {
		final files = map.files;
		// Republic or Alliance first, as in every stock mission
		final good = attackers.faction == Republic || attackers.faction == Alliance;
		final first = good ? attackers : defenders;
		final second = good ? defenders : attackers;
		final cloneWars = first.faction == Republic || first.faction == CIS;

		if (map.loadingScreen != null) files.read(map.loadingScreen);
		if (files != AddonFiles.game && files != AddonFiles.own) files.read("core.lvl"); // names of its command posts
		readTexts();
		Game.ReadDataFile("ingame.lvl");
		if (map.ceiling != null) {
			Game.SetMaxFlyHeight(map.ceiling);
			Game.SetMaxPlayerFlyHeight(map.ceiling);
		}
		makeRoom();

		final sounds = map.sounds ?? [];
		for (sound in sounds) files.readSound(sound.file, sound.bank);
		if (map.alsoPlanet != null) map.alsoPlanet.read(cloneWars);
		map.planet.read(cloneWars);

		first.load();
		second.load();
		if (map.load != null) map.load();
		if (loadVehicles != null) loadVehicles();
		final units = map.units ?? 20;
		final reinforcements = map.reinforcements ?? 150;
		first.join(teamOf(first), units, reinforcements);
		second.join(teamOf(second), units, reinforcements);

		Pools.walkers(cloneWars ? 4 : 0, twoLegged, 0, sixLegged);
		Pools.landMap(map.cloth ?? 41);
		if (sixLegged > 0) Game.SetMemoryPoolSize("CommandWalker", sixLegged);
		Game.SetSpawnDelay(10, 0.25);

		files.read(map.file, map.layer);
		readSky();
		if (map.birdsAndFish) {
			Game.SetNumBirdTypes(1);
			Game.SetBirdType(0, 1.0, "bird");
			Game.SetNumFishTypes(1);
			Game.SetFishType(0, 0.8, "fish");
		}

		Sounds.openVoices(first.faction, second.faction);
		for (sound in sounds) if (sound.stream != null) files.openStream(sound.file, sound.stream);
		// (twice, as in every stock mission: one for music, one for ambience)
		for (_ in 0...2) Game.OpenAudioStream(map.planet.file(), map.planet.stream());
		Sounds.team(first.faction, teamOf(first), teamOf(second), map.planet.code());
		Sounds.team(second.faction, teamOf(second), teamOf(first), map.planet.code());
		Sounds.interfaceSounds();
		map.camera();
	}

	public function postLoad():Void {
		Objectives.conquest({
			teamATT: One,
			teamDEF: Two,
			textATT: "game.modes.con",
			textDEF: "game.modes.con2",
			multiplayerRules: true,
		}, map.posts).Start();
		Game.EnableSPHeroRules();
		if (map.start != null) map.start();
		for (s in spots) {
			// such as ClassRepATK: what stands there when the Republic holds it as attacker
			final side = (s.side : String).charAt(0).toUpperCase() + (s.side : String).substr(1);
			Game.SetProperty(s.spot, "Class" + side + (s.side == attackers.faction ? "ATK" : "DEF"), (s.vehicle : String));
		}
	}

	function teamOf(army:Army):Team return army == attackers ? One : Two;

	function readSky():Void {
		var dense = false;
		if (map.skies != null && map.skies.length > 0) {
			final sky = map.skies[LuaTools.random(map.skies.length)];
			map.files.read(sky.file, sky.layer);
			dense = sky.dense ?? false;
			if (sky.wind) {
				Game.SetClassProperty("leaves", "WindSpeed", 55);
				Game.SetClassProperty("leaves", "WindDirection", "15, 25");
			}
		}
		Game.SetDenseEnvironment(dense);
	}
}

/** What a Conquest mission needs to know about its map. Write it once and use it for
	every era. **/
typedef ConquestMap = {
	/** Where the map is: `new AddonFiles("BDT")`, `AddonFiles.own` or `AddonFiles.game`. **/
	var files:AddonFiles;

	/** The map file, such as "TIS/TIS.lvl", and its Conquest layer. **/
	var file:String;

	var layer:String;

	/** Command posts, as named in the map. **/
	var posts:Array<String>;

	/** Stock planet whose unit sounds and music are used. **/
	var planet:Planet;

	/** Views for the spawn screen: one or more `Game.AddCameraShot`. **/
	var camera:() -> Void;

	/** Such as "Load/loadscreen.lvl". **/
	var ?loadingScreen:String;

	/** One is picked at random. Leave out if the map has its sky built in. **/
	var ?skies:Array<Sky>;

	/** The map's own sounds. **/
	var ?sounds:Array<SoundBank>;

	/** A second planet's unit sounds. **/
	var ?alsoPlanet:Planet;

	/** How high one can fly. **/
	var ?ceiling:Float;

	/** Units on the field per team; 20 if left out. **/
	var ?units:Int;

	/** 150 if left out. **/
	var ?reinforcements:Int;

	/** Reads more side files, such as the map's turrets. **/
	var ?load:() -> Void;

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

	public function read(cloneWars:Bool):Void Game.ReadDataFile(file() + ";" + this + (cloneWars ? "cw" : "gcw"));

	/** The ambience stream; most are named after the planet. **/
	public function stream():String return switch (cast this : Planet) {
		case Kashyyyk: "kas";
		case Endor: "end1gcw";
		case Hoth: "hot1gcw";
		case Geonosis: "geo1cw";
		case _: this;
	}
}
