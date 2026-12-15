package bf2.names;

import bf2.Types;

// Written by tools/gen_names.py
/** Classes in SIDE\BFX\212.lvl **/
enum abstract Bfx212(String) to String {
	var rep_hero_ep2_anakin;
	var rep_hero_ep2_obiwan;
	var rep_inf_212_commander;
	var rep_inf_212_engineer;
	var rep_inf_212_jettrooper;
	var rep_inf_212_officer;
	var rep_inf_212_rifleman;
	var rep_inf_212_rocketeer;
	var rep_inf_212_sniper;

	@:to inline function toUnitClass():UnitClass return UnitClass.named(this);
}
