package bf2.names;

import bf2.Types;

// Written by tools/gen_names.py
/** Classes in SIDE\BFX\shk.lvl **/
enum abstract BfxShk(String) to String {
	var rep_inf_commando_alt;
	var rep_inf_shk_commander;
	var rep_inf_shk_engineer;
	var rep_inf_shk_jettrooper;
	var rep_inf_shk_officer;
	var rep_inf_shk_rifleman;
	var rep_inf_shk_rocketeer;
	var rep_inf_shk_sniper;

	@:to inline function toUnitClass():UnitClass return UnitClass.named(this);
}
