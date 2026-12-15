package bf2.names;

import bf2.Types;

// Written by tools/gen_names.py
/** Classes in SIDE\BFX\snow.lvl **/
enum abstract BfxSnow(String) to String {
	var all_inf_mercenary_snow;
	var all_inf_officer_snow;
	var all_inf_recon_snow;
	var all_inf_rifleman_snow;
	var all_inf_rocketeer_snow;
	var all_inf_sniper_snow;
	var all_inf_wookiee_snow;
	var imp_inf_commando_snow;
	var imp_inf_engineer_snow;
	var imp_inf_officer_snow;
	var imp_inf_recon_snow;
	var imp_inf_rifleman_snow;
	var imp_inf_rocketeer_snow;
	var imp_inf_sniper_snow;
	var rep_inf_mar_commander;
	var rep_inf_mar_engineer;
	var rep_inf_mar_jettrooper;
	var rep_inf_mar_officer;
	var rep_inf_mar_rifleman;
	var rep_inf_mar_rocketeer;
	var rep_inf_mar_sniper;

	@:to inline function toUnitClass():UnitClass return UnitClass.named(this);
}
