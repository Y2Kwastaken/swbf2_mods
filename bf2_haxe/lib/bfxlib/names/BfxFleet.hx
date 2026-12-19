package bfxlib.names;

import bf2lib.Types;

// Written by bf2_tools/gen_names.py
/** Units in SIDE\BFX\fleet.lvl **/
enum abstract BfxFleet(String) to String {
	/** Rebel Soldier **/
	var all_inf_rifleman_fleet;
	/** Rebel Marksman **/
	var all_inf_sniper_fleet;

	@:to inline function toUnitClass():UnitClass return UnitClass.named(this);

	@:to inline function toProperty():PropertyValue return this;
}
