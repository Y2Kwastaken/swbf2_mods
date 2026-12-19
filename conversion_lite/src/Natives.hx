import ConversionNames;
import bf2lib.Army;
import bf2lib.LandMission.Locals;
import bf2lib.Types;
import bf2lib.names.*;
import bfxlib.names.BfxSides;

/** The people of some planets, who fight along as a team of their own. **/
class Natives {
	public static function wookiees(bfx:Bool):Locals return {
		name: "locals",
		count: 7,
		friends: [Republic, Alliance],
		units: [Army.slot(Native.wok_inf_warrior, 3, 3), Army.slot(Native.wok_inf_rocketeer, 2, 2), Army.slot(Native.wok_inf_mechanic, 2, 2)],
		load: () -> if (bfx) BfxSides.wok.load([], [wok_inf_basic]) else Sides.wok.load([], [wok_inf_basic]),
	};

	public static function geonosians(bfx:Bool):Locals return {
		name: "locals",
		count: 7,
		friends: [CIS],
		units: [Army.slot(Native.geo_inf_geonosian, 7, 7)],
		load: () -> if (bfx) BfxSides.geo.load([], [gen_inf_geonosian]) else Sides.geo.load([], [gen_inf_geonosian]),
	};

	/** Nobody's friends. **/
	public static function tuskens():Locals return {
		name: "Tuskens",
		count: 8,
		units: [Army.slot(Des.tat_inf_tuskenhunter, 4, 4), Army.slot(Des.tat_inf_tuskenraider, 4, 4)],
		load: () -> Sides.des.load([tat_inf_tuskenhunter, tat_inf_tuskenraider]),
	};

	public static function jawas():Locals return {
		name: "Jawas",
		count: 8,
		units: [Army.slot(Des.tat_inf_jawa, 8, 8)],
		load: () -> Sides.des.load([tat_inf_jawa]),
	};
}
