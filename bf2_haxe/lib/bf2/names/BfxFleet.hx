package bf2.names;

import bf2.Types;

// Written by tools/gen_names.py
/** Classes in SIDE\BFX\fleet.lvl **/
enum abstract BfxFleet(String) to String {
	var all_inf_rifleman_fleet;
	var all_inf_sniper_fleet;

	@:to inline function toUnitClass():UnitClass return UnitClass.named(this);
}
