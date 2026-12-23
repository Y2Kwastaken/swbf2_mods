import bf2lib.Addon;
import bf2lib.AddonFiles;
import bf2lib.Army;
import bf2lib.Types;
import bf2lib.names.*;

/** The units in SIDE/dw.lvl of mods/DeathWatch, in the order they are in the file. Later ones use guns and pictures of earlier ones, so all of
	them are read, and in this order. **/
enum abstract DeathWatchUnit(String) to String {
	/** The hero, with the darksaber. **/
	var rep_inf_cw_vizsla;
	var rep_inf_cw_trooper;
	var rep_inf_cw_heavy;
	var rep_inf_cw_sniper;
	/** The engineer. **/
	var rep_inf_cw_pilot;
	var rep_inf_cw_captain;
	var rep_inf_cw_bokatan;

	@:to inline function toUnitClass():UnitClass return UnitClass.named(this);
}

class DeathWatchArmy {
	public static function deathWatch():Army return {
		faction: CIS,
		load: () -> {
			AddonFiles.own.read("sound/dw.lvl"); // the darksaber, and what the voices are for
			AddonFiles.own.openStream("sound/dw_voices.lvl", "dwt_vo"); // (played from the file: in memory they are too big, and the game drops them all)
			AddonFiles.own.readUnits("SIDE/dw.lvl", [
				rep_inf_cw_vizsla, rep_inf_cw_trooper, rep_inf_cw_heavy, rep_inf_cw_sniper, rep_inf_cw_pilot, rep_inf_cw_captain, rep_inf_cw_bokatan,
			]);
		},
		soldier: DeathWatchUnit.rep_inf_cw_trooper,
		assault: DeathWatchUnit.rep_inf_cw_heavy,
		engineer: DeathWatchUnit.rep_inf_cw_pilot,
		sniper: DeathWatchUnit.rep_inf_cw_sniper,
		officer: DeathWatchUnit.rep_inf_cw_captain,
		extra: [Army.slot(DeathWatchUnit.rep_inf_cw_bokatan, 0, 1)], // there is only one of her
		hero: DeathWatchUnit.rep_inf_cw_vizsla,
	};

	/** The clones of the map's own Clone Wars mission. **/
	public static function republic():Army return {
		faction: Republic,
		load: () -> Sides.rep.load([
			rep_inf_ep2_rifleman, rep_inf_ep2_rocketeer, rep_inf_ep2_engineer, rep_inf_ep2_sniper, rep_inf_ep3_officer, rep_inf_ep2_jettrooper,
			rep_hero_obiwan,
		]),
		soldier: Rep.rep_inf_ep2_rifleman,
		assault: Rep.rep_inf_ep2_rocketeer,
		engineer: Rep.rep_inf_ep2_engineer,
		sniper: Rep.rep_inf_ep2_sniper,
		officer: Rep.rep_inf_ep3_officer,
		special: Rep.rep_inf_ep2_jettrooper,
		hero: Rep.rep_hero_obiwan,
	};

	/** What the game calls the units and their weapons. **/
	public static function names(addon:Addon):Void {
		for (key => name in [
			"entity.rep.inf_cw_trooper" => "Death Watch Trooper",
			"entity.rep.inf_cw_heavy" => "Death Watch Heavy",
			"entity.rep.inf_cw_pilot" => "Death Watch Engineer",
			"entity.rep.inf_cw_sniper" => "Death Watch Sniper",
			"entity.rep.inf_cw_captain" => "Death Watch Captain",
			"entity.rep.inf_cw_bokatan" => "Bo-Katan Kryze",
			"entity.rep.inf_cw_vizsla" => "Pre Vizsla",
			"weapons.rep.weap.blasterrifle_B" => "Blaster Rifle",
			"weapons.rep.weap.pistol_A" => "Blaster Pistol",
			"weapons.rep.weap.pistol_bo" => "Twin Blaster Pistols",
			"weapons.rep.weap.sniperrifle_A" => "Sniper Rifle",
			"weapons.rep.weap.rocketlauncher" => "Rocket Launcher",
			"weapons.rep.weap.grenade_B" => "Thermal Detonator",
			"weapons.rep.weap.darksaber" => "Darksaber",
			"weapons.dwt.weap.whack" => "Melee",
			"weapons.dwt.weap.wrist_flamethrower" => "Wrist Flamethrower",
		])
			addon.text(key, name);
	}
}
