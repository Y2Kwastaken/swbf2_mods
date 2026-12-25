package bf2lib;

import bf2lib.ConquestMission;
import bf2lib.Types;

/** What the missions of every mode have in common: a map, two armies, vehicles, sounds.
	The mode comes from a class on top, such as `ConquestMission`. **/
abstract class LandMission extends Mission {
	final map:ConquestMap;

	/** Team one. **/
	final attackers:Army;

	/** Team two. **/
	final defenders:Army;

	var loadVehicles:Null<() -> Void> = null;
	var twoLegged = 0;
	var fourLegged = 0;
	var sixLegged = 0;
	final natives:Array<Locals> = [];
	final spots:Array<{spot:String, side:Faction, vehicle:UnitClass}> = [];

	public function new(map:ConquestMap, attackers:Army, defenders:Army) {
		super();
		this.map = map;
		this.attackers = attackers;
		this.defenders = defenders;
	}

	/** Reads the side files with the map's vehicles. They appear on the spots where the map
		names them. Walkers need room: how many with two legs (AT-ST), six (AT-TE) and four
		(AT-AT, spider walker). **/
	public function vehicles(load:() -> Void, twoLegged:Int = 0, sixLegged:Int = 0, fourLegged:Int = 0):LandMission {
		loadVehicles = load;
		this.twoLegged = twoLegged;
		this.sixLegged = sixLegged;
		this.fourLegged = fourLegged;
		return this;
	}

	/** Puts another vehicle on one of the map's vehicle spots, for when that side holds it. **/
	public function vehicleAt(spot:String, side:Faction, vehicle:UnitClass):LandMission {
		spots.push({spot: spot, side: side, vehicle: vehicle});
		return this;
	}

	/** A third or fourth side that lives here, such as Wookiees. **/
	public function locals(who:Locals):LandMission {
		natives.push(who);
		return this;
	}

	/** Starts the mode's objective; everything is loaded by then. **/
	abstract function begin():Void;

	/** The map's layer for this mode. **/
	function layer():Null<String> return map.layer;

	/** Units on the field per team. **/
	function units():Int return map.units ?? 20;

	/** -1 for modes without. **/
	function reinforcements():Int return map.reinforcements ?? 150;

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
		final also = cloneWars ? map.also?.cloneWars : map.also?.civilWar;
		if (also != null) for (more in also) more.read(cloneWars);
		final planet = cloneWars ? map.planet : map.civilWarPlanet ?? map.planet;
		planet.read(cloneWars);

		first.load();
		second.load();
		if (map.load != null) map.load();
		if (loadVehicles != null) loadVehicles();
		for (group in natives) group.load();
		first.join(teamOf(first), units(), reinforcements());
		second.join(teamOf(second), units(), reinforcements());
		for (i => group in natives) settle(group, i == 0 ? Three : Four);

		Pools.walkers(cloneWars ? 4 : 0, twoLegged, fourLegged, sixLegged);
		Pools.landMap(map.cloth ?? 41);
		if (map.pools != null) map.pools();
		// AT-TEs and AT-ATs are command walkers: the stock missions (hot1g, fel1c) give them this pool next to their walker type
		final commandWalkers = sixLegged + (cloneWars ? 0 : fourLegged);
		if (commandWalkers > 0) Game.SetMemoryPoolSize("CommandWalker", commandWalkers);
		Game.SetSpawnDelay(10, 0.25);

		final sky = map.skies == null || map.skies.length == 0 ? null : map.skies[LuaTools.random(map.skies.length)];
		final mode = layer();
		if (sky?.mapLayer == null || mode == null) files.read(map.file, mode) else files.readLayers(map.file, [mode, sky.mapLayer]);
		readSky(sky);
		if (map.birdsAndFish) birdsAndFish();

		Sounds.openVoices(first.faction, second.faction);
		for (sound in sounds) if (sound.stream != null) files.openStream(sound.file, sound.stream);
		// (twice, as in every stock mission: one for music, one for ambience)
		for (_ in 0...2) Game.OpenAudioStream(planet.file(), planet.stream());
		Sounds.team(first.faction, teamOf(first), teamOf(second), planet.code());
		Sounds.team(second.faction, teamOf(second), teamOf(first), planet.code());
		Sounds.interfaceSounds();
		map.camera();
	}

	public function postLoad():Void {
		begin();
		Game.EnableSPHeroRules();
		if (map.pits != null) FallNet.start(map.pits);
		if (map.start != null) map.start();
		for (s in spots)
			Game.SetProperty(s.spot, spotProperty(s.side, s.side == attackers.faction), (s.vehicle : String));
	}

	/** Such as ClassRepATK: what stands on a spot when the Republic holds it as attacker. **/
	public static function spotProperty(side:Faction, attacking:Bool):String return switch side {
		case Republic: attacking ? "ClassRepATK" : "ClassRepDEF";
		case CIS: attacking ? "ClassCISATK" : "ClassCISDEF";
		case Alliance: attacking ? "ClassAllATK" : "ClassAllDEF";
		case Empire: attacking ? "ClassImpATK" : "ClassImpDEF";
	}

	static function birdsAndFish():Void {
		Game.SetNumBirdTypes(1);
		Game.SetBirdType(0, 1.0, "bird");
		Game.SetNumFishTypes(1);
		Game.SetFishType(0, 0.8, "fish");
	}

	function settle(group:Locals, team:Team):Void {
		Game.SetTeamName(team, group.name);
		Game.SetTeamIcon(team, "all_icon"); // (there is none for them)
		for (unit in group.units) Game.AddUnitClass(team, unit.unit, unit.min, unit.max);
		Game.SetUnitCount(team, group.count);
		Game.AddAIGoal(team, Deathmatch, 100);
		for (army in [attackers, defenders]) {
			if (group.friends != null && group.friends.contains(army.faction)) {
				Game.SetTeamAsFriend(teamOf(army), team);
				Game.SetTeamAsFriend(team, teamOf(army));
			} else {
				Game.SetTeamAsEnemy(teamOf(army), team);
				Game.SetTeamAsEnemy(team, teamOf(army));
			}
		}
		if (team == Four) {
			Game.SetTeamAsEnemy(Three, Four);
			Game.SetTeamAsEnemy(Four, Three);
		}
	}

	function teamOf(army:Army):Team return army == attackers ? One : Two;

	function readSky(sky:Null<Sky>):Void {
		if (sky != null) {
			map.files.read(sky.file, sky.layer);
			if (sky.wind) {
				Game.SetClassProperty("leaves", "WindSpeed", 55);
				Game.SetClassProperty("leaves", "WindDirection", "15, 25");
			}
		}
		Game.SetDenseEnvironment(sky?.dense ?? false);
	}
}

/** People of a planet who fight along, as a team of their own. **/
typedef Locals = {
	/** A team name the game has a text for: "locals", "tusken", "jawa"... **/
	var name:String;

	var units:Array<Army.Slot>;

	/** How many are on the field at once. **/
	var count:Int;

	/** Reads their side file. **/
	var load:() -> Void;

	/** They fight for these, if one of them is here, and against everyone else. **/
	var ?friends:Array<Faction>;
}
