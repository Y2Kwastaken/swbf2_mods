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
}
