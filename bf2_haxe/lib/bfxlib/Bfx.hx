package bfxlib;

import bf2lib.AddonFiles;
import bf2lib.Game;
import bf2lib.Pools;

/** What a mission needs to use units of Battlefront Extreme 2.2. **/
class Bfx {
	public static inline final ADDON = "BFX";

	/** BFX's own addon folder. Its side files are in `BfxSides`. **/
	public static final files = new AddonFiles(ADDON);

	/** The names of BFX's units. Call early in `init`. **/
	public static function readUnitNames():Void files.read("core.lvl");

	/** Room for BFX's animations and lightsaber combos. Call before reading sides. **/
	public static function animationPools(cloth:Int = 20):Void {
		Game.SetMemoryPoolSize("SoldierAnimation", 1800);
		Pools.combos(cloth);
	}
}
