import ConversionNames;
import bf2lib.ConquestMission;
import bf2lib.Game;
import bf2lib.LuaTools;
import bf2lib.Types;

using Lambda;

/** The vehicles a map has for one era. The map itself says where each one stands. **/
typedef Garage = {
	var rides:Array<Ride>;

	/** Room for walkers with two, four and six legs. **/
	var ?twoLegs:Int;

	var ?fourLegs:Int;
	var ?sixLegs:Int;

	/** Vehicles for spots where the map names none for this era. **/
	var ?at:Array<{spot:String, ?republic:Ride, ?cis:Ride, ?alliance:Ride, ?empire:Ride}>;
}

class Rides {
	/** Not in BFX, which then uses the game's. **/
	static final STOCK_ONLY:Array<Ride> = [rep_fly_gunship, gun_walk_kaadu];

	/** Made for space, so they are slowed down for the land: to the speed the pack gave its own.
		(BFX's are twice as fast.) **/
	static final SPACE_FIGHTERS:Array<Ride> = [
		all_fly_awing, all_fly_xwing_sc, all_fly_ywing_sc, cis_fly_droidfighter_sc, cis_fly_greviousfighter, cis_fly_tridroidfighter,
		imp_fly_tiebomber_sc, imp_fly_tiefighter_sc, imp_fly_tieinterceptor, rep_fly_anakinstarfighter_sc, rep_fly_arc170fighter_sc,
		rep_fly_vwing,
	];

	/** Gives a mission these vehicles. **/
	public static function equip(mission:ConquestMission, garage:Garage, bfx:Bool):Void {
		mission.vehicles(() -> load(garage.rides, bfx), garage.twoLegs ?? 0, garage.sixLegs ?? 0, garage.fourLegs ?? 0);
		for (a in garage.at ?? []) {
			function put(side:Faction, ride:Null<Ride>) if (ride != null) mission.vehicleAt(a.spot, side, ride);
			put(Republic, a.republic);
			put(CIS, a.cis);
			put(Alliance, a.alliance);
			put(Empire, a.empire);
		}
	}

	static function load(rides:Array<Ride>, bfx:Bool):Void {
		if (rides.exists(ride -> SPACE_FIGHTERS.contains(ride))) {
			final cloneWars = rides.exists(ride -> (ride : String).substr(0, 3) == "rep");
			Game.ReadDataFile("sound\\spa.lvl;" + (cloneWars ? "spa2cw" : "spa1gcw")); // what they sound like
		}
		for (side in ["all", "imp", "rep", "cis", "gun"]) {
			final mine = rides.filter(ride -> (ride : String).substr(0, 3) == side);
			final stock = bfx ? mine.filter(ride -> STOCK_ONLY.contains(ride)) : mine;
			final theirs = bfx ? mine.filter(ride -> !STOCK_ONLY.contains(ride)) : [];
			if (stock.length > 0) LuaTools.readLayers('SIDE\\$side.lvl', cast stock);
			if (theirs.length > 0) LuaTools.readLayers('SIDE\\BFX\\$side.lvl', cast theirs);
		}
		for (ride in rides) if (SPACE_FIGHTERS.contains(ride)) {
			Game.SetClassProperty(ride, "MinSpeed", 20);
			Game.SetClassProperty(ride, "MidSpeed", 45);
			Game.SetClassProperty(ride, "MaxSpeed", 75);
			Game.SetClassProperty(ride, "BoostSpeed", 95);
		}
	}

	/** Concord Dawn, Clone Wars: each side its own kind on every spot. (Written here, not in the list of maps: a function there may only have 100 locals.) **/
	public static function concordDawnCloneWars():Array<{spot:String, ?republic:Ride, ?cis:Ride, ?alliance:Ride, ?empire:Ride}> {
		final hover = [for (i in [2, 3, 4, 5]) {spot: 'com_item_vehicle_spawn$i', republic: Ride.rep_hover_barcspeeder, cis: Ride.cis_hover_stap}];
		final tanks = [for (i in [8, 9]) {spot: 'com_item_vehicle_spawn$i', republic: Ride.rep_hover_fightertank, cis: Ride.cis_hover_aat}];
		final fighters = [for (i in [6, 7, 10, 11]) {spot: 'com_item_vehicle_spawn$i', republic: Ride.rep_fly_arc170fighter_sc, cis: Ride.cis_fly_droidfighter_sc}];
		final walkers = [for (i in ["", "1"]) {spot: 'com_item_vehicle_spawn$i', republic: Ride.rep_walk_atte, cis: Ride.cis_walk_spider}];
		return hover.concat(tanks).concat(fighters).concat(walkers);
	}

	/** Concord Dawn, Civil War. The map came with one vehicle per spot for both sides (the Empire's post held the snowspeeders and X-wings,
		the rebels' the AT-ATs). Here each side gets its own kind on every spot, whoever holds it. **/
	public static function concordDawnCivilWar():Array<{spot:String, ?republic:Ride, ?cis:Ride, ?alliance:Ride, ?empire:Ride}> {
		final speeders = [for (i in [2, 3, 4]) {spot: 'com_item_vehicle_spawn$i', alliance: Ride.all_fly_snowspeeder, empire: Ride.imp_hover_speederbike}];
		speeders.push({spot: "com_item_vehicle_spawn5", alliance: Ride.all_hover_combatspeeder, empire: Ride.imp_hover_speederbike});
		final tanks = [for (i in [8, 9]) {spot: 'com_item_vehicle_spawn$i', alliance: Ride.all_hover_combatspeeder, empire: Ride.imp_hover_fightertank}];
		final fighters = [for (i in [6, 7, 10, 11]) {spot: 'com_item_vehicle_spawn$i', alliance: Ride.all_fly_xwing_sc, empire: Ride.imp_fly_tiefighter_sc}];
		final walkers = [for (i in ["", "1"]) {spot: 'com_item_vehicle_spawn$i', alliance: Ride.all_hover_combatspeeder, empire: Ride.imp_walk_atat}];
		return speeders.concat(tanks).concat(fighters).concat(walkers);
	}
}
