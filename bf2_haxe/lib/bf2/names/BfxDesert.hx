package bf2.names;

import bf2.Types;

// Written by tools/gen_names.py
/** Classes in SIDE\BFX\desert.lvl **/
enum abstract BfxDesert(String) to String {
	var all_inf_officer_desert;
	var all_inf_rifleman_desert;
	var all_inf_rocketeer_desert;
	var all_inf_sniper_desert;
	var cis_inf_geo_rifleman;
	var cis_inf_geo_rocketeer;
	var cis_inf_geo_sniper;
	var tat3_bldg_jabba;

	@:to inline function toUnitClass():UnitClass return UnitClass.named(this);
}
