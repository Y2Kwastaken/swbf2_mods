package bf2.names;

import bf2.Types;

// Written by tools/gen_names.py
/** Classes in SIDE\all.lvl **/
enum abstract All(String) to String {
	var all_bldg_defensegridturret;
	var all_droid_r2d2;
	var all_fly_awing;
	var all_fly_gunship_sc;
	var all_fly_moncalamari_dome;
	var all_fly_snowspeeder;
	var all_fly_xwing_sc;
	var all_fly_ywing_sc;
	var all_hero_chewbacca;
	var all_hero_hansolo_storm;
	var all_hero_hansolo_tat;
	var all_hero_leia;
	var all_hero_luke_jedi;
	var all_hero_luke_pilot;
	var all_hero_luke_storm;
	var all_hover_bos_combatspeeder;
	var all_hover_combatspeeder;
	var all_inf_engineer;
	var all_inf_engineer_fleet;
	var all_inf_engineer_jungle;
	var all_inf_engineer_snow;
	var all_inf_marine;
	var all_inf_officer;
	var all_inf_officer_jungle;
	var all_inf_officer_snow;
	var all_inf_pilot;
	var all_inf_rifleman;
	var all_inf_rifleman_desert;
	var all_inf_rifleman_fleet;
	var all_inf_rifleman_jungle;
	var all_inf_rifleman_snow;
	var all_inf_rifleman_urban;
	var all_inf_rocketeer;
	var all_inf_rocketeer_fleet;
	var all_inf_rocketeer_jungle;
	var all_inf_rocketeer_snow;
	var all_inf_sniper;
	var all_inf_sniper_fleet;
	var all_inf_sniper_jungle;
	var all_inf_sniper_snow;
	var all_inf_wookiee;
	var all_inf_wookiee_snow;
	var all_veh_remote_terminal;
	var all_walk_tauntaun;

	@:to inline function toUnitClass():UnitClass return UnitClass.named(this);
}
