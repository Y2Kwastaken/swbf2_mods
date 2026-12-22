package bfxlib;

import bf2lib.Game;
import bf2lib.Log;
import bf2lib.Types;

/** The units of BFX CIS Plus's own file (`bfx_cis_plus_bx.lvl`): droids that BFX does not have. **/
enum abstract BxUnits(String) to String {
	/** BX Commando Droid, takes the Shadow Droid's row **/
	var cis_inf_bx_commando;

	/** BX Captain, takes the MagnaGuard's row **/
	var cis_inf_bx_captain;
}

/** The colors that BFX CIS Plus can paint the droids in: a file with only pictures for each (`bfx_cis_plus/assets/<paint>/textures/`). **/
enum abstract DroidPaint(String) to String {
	/** white **/
	var Snow = "snow";

	/** olive camouflage **/
	var Jungle = "jungle";

	/** charcoal **/
	var Volcanic = "volcanic";

	/** red, with BFX's own Battle Droid of that map **/
	var Geonosis = "geonosis";
}

/** How a mod finds out that BFX CIS Plus is there, and uses its droids. The mod sets a global when a match starts, but only once its
	file is on the disk, so a mission that asks `installed` never reads a file that is not there:

	```haxe
	BfxArmies.droids({bxCommando: true});   // the BX Commando if BFX CIS Plus is installed, the Shadow Droid if not
	```
**/
class CisPlus {
	/** The global that the script of BFX CIS Plus sets. **/
	public static inline final MARKER = "BFX_CIS_PLUS";

	/** BFX CIS Plus's own side file, with the BX droids. **/
	public static inline final FILE = "bfx_cis_plus_bx.lvl";

	static var told = false;

	/** Is BFX CIS Plus installed, and its file where it should be? The file is what is asked, not the global its script sets: a mission's
		code can run before that script, and in another Lua state than it. (The global is for mods that run in matches.) **/
	public static function installed():Bool {
		if ((untyped __lua__("(rawget(_G, 'BF2HX_DESCRIBING') ~= nil)") : Bool)) return false; // the build asks what is in an addon, no more
		final there = (untyped __lua__("(rawget(_G, 'BFX_CIS_PLUS') ~= nil)") : Bool) || Game.ScriptCB_IsFileExist(FILE) != 0;
		if (!told) {
			told = true;
			Log.print("CisPlus: BFX CIS Plus is " + (there ? "installed, its droids are used where a map asks for them" : "not installed, the old droids stay"));
		}
		return there;
	}

	public static inline function commando():UnitClass return UnitClass.named(BxUnits.cis_inf_bx_commando);

	public static inline function captain():UnitClass return UnitClass.named(BxUnits.cis_inf_bx_captain);

	/** The BX droids are made from BFX's rifleman, a sniper and the MagnaGuard: read this after `BfxSides.cis.load` with those. **/
	public static function read():Void
		Game.ReadDataFile(FILE);

	/** Paints the droids, if BFX CIS Plus has the file (1.3.0 and later): read this last, after `cis.lvl` and BFX's own skins. **/
	public static function paint(paint:DroidPaint):Void {
		final file = "bfx_cis_plus_" + paint + ".lvl";
		if (Game.ScriptCB_IsFileExist(file) != 0) Game.ReadDataFile(file);
	}
}
