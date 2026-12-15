package bf2.names;

import bf2.Types;

// Written by tools/gen_names.py
/** Classes in SIDE\BFX\jungle.lvl **/
enum abstract BfxJungle(String) to String {
	var all_inf_officer_jungle;
	var all_inf_rifleman_jungle;
	var all_inf_rocketeer_jungle;
	var all_inf_sniper_jungle;
	var cis_inf_kas_rifleman;
	var cis_inf_kas_rocketeer;
	var cis_inf_kas_sniper;
	var imp_inf_commando_jungle;
	var rep_inf_41e_barc;
	var rep_inf_41e_commander;
	var rep_inf_41e_engineer;
	var rep_inf_41e_jettrooper;
	var rep_inf_41e_officer;
	var rep_inf_41e_rifleman;
	var rep_inf_41e_rocketeer;
	var rep_inf_41e_sniper;

	@:to inline function toUnitClass():UnitClass return UnitClass.named(this);
}
