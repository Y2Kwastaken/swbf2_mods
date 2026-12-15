package bf2.names;

import bf2.Types;

// Written by tools/gen_names.py
/** Classes in SIDE\imp.lvl **/
enum abstract Imp(String) to String {
	var imp_droid_probe;
	var imp_fly_ai_trooptrans;
	var imp_fly_destroyer_dome;
	var imp_fly_tiebomber_sc;
	var imp_fly_tiefighter_sc;
	var imp_fly_tieinterceptor;
	var imp_fly_trooptrans;
	var imp_hero_bobafett;
	var imp_hero_darthvader;
	var imp_hero_emperor;
	var imp_hover_fightertank;
	var imp_hover_speederbike;
	var imp_inf_dark_trooper;
	var imp_inf_dark_trooper_hunt;
	var imp_inf_engineer;
	var imp_inf_engineer_snow;
	var imp_inf_marine;
	var imp_inf_officer;
	var imp_inf_officer_gray;
	var imp_inf_officer_hunt;
	var imp_inf_officer_snow;
	var imp_inf_pilot;
	var imp_inf_pilot_atst;
	var imp_inf_rifleman;
	var imp_inf_rifleman_desert;
	var imp_inf_rifleman_snow;
	var imp_inf_rocketeer;
	var imp_inf_rocketeer_snow;
	var imp_inf_sniper;
	var imp_inf_sniper_snow;
	var imp_veh_remote_terminal;
	var imp_walk_atat;
	var imp_walk_atst;
	var imp_walk_atst_jungle;
	var imp_walk_atst_snow;

	@:to inline function toUnitClass():UnitClass return UnitClass.named(this);
}
