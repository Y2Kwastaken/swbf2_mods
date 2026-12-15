package bf2.names;

import bf2.Types;

// Written by tools/gen_names.py
/** Classes in SIDE\BFX\327.lvl **/
enum abstract Bfx327(String) to String {
	var rep_inf_327_commander;
	var rep_inf_327_engineer;
	var rep_inf_327_jettrooper;
	var rep_inf_327_officer;
	var rep_inf_327_rifleman;
	var rep_inf_327_rocketeer;
	var rep_inf_327_sniper;

	@:to inline function toUnitClass():UnitClass return UnitClass.named(this);
}
