package bf2.names;

import bf2.Types;

// Written by tools/gen_names.py
/** Classes in SIDE\BFX\501.lvl **/
enum abstract Bfx501(String) to String {
	var rep_inf_501_commander;
	var rep_inf_501_engineer;
	var rep_inf_501_jettrooper;
	var rep_inf_501_officer;
	var rep_inf_501_rifleman;
	var rep_inf_501_rocketeer;
	var rep_inf_501_sniper;

	@:to inline function toUnitClass():UnitClass return UnitClass.named(this);
}
