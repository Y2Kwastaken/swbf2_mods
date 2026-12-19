package bf2lib.names;

import bf2lib.Types;

// Written by bf2_tools/gen_names.py
/** Units in SIDE\all.lvl **/
enum abstract All(String) to String {
	/** Astromech droid **/
	var all_droid_r2d2;
	/** A-Wing **/
	var all_fly_awing;
	/** Alliance Assault Craft **/
	var all_fly_gunship_sc;
	/** Snowspeeder **/
	var all_fly_snowspeeder;
	/** X-Wing **/
	var all_fly_xwing_sc;
	/** Y-Wing **/
	var all_fly_ywing_sc;
	/** Chewbacca **/
	var all_hero_chewbacca;
	/** Han Solo **/
	var all_hero_hansolo_storm;
	/** Han Solo **/
	var all_hero_hansolo_tat;
	/** Princess Leia **/
	var all_hero_leia;
	/** Luke Skywalker **/
	var all_hero_luke_jedi;
	/** Pilot Luke **/
	var all_hero_luke_pilot;
	/** Luke Skywalker **/
	var all_hero_luke_storm;
	/** Alliance Commander AAC-2 **/
	var all_hover_bos_combatspeeder;
	/** Alliance AAC-1 **/
	var all_hover_combatspeeder;
	/** Rebel Smuggler **/
	var all_inf_engineer;
	/** Rebel Smuggler **/
	var all_inf_engineer_fleet;
	/** Rebel Smuggler **/
	var all_inf_engineer_jungle;
	/** Rebel Smuggler **/
	var all_inf_engineer_snow;
	/** Rebel Marine **/
	var all_inf_marine;
	/** Bothan Spy **/
	var all_inf_officer;
	/** Bothan Spy **/
	var all_inf_officer_jungle;
	/** Bothan Spy **/
	var all_inf_officer_snow;
	/** Rebel Pilot **/
	var all_inf_pilot;
	/** Rebel Soldier **/
	var all_inf_rifleman;
	/** Rebel Soldier **/
	var all_inf_rifleman_desert;
	/** Rebel Soldier **/
	var all_inf_rifleman_fleet;
	/** Rebel Soldier **/
	var all_inf_rifleman_jungle;
	/** Rebel Soldier **/
	var all_inf_rifleman_snow;
	/** Rebel Soldier **/
	var all_inf_rifleman_urban;
	/** Rebel Vanguard **/
	var all_inf_rocketeer;
	/** Rebel Vanguard **/
	var all_inf_rocketeer_fleet;
	/** Rebel Vanguard **/
	var all_inf_rocketeer_jungle;
	/** Rebel Vanguard **/
	var all_inf_rocketeer_snow;
	/** Rebel Marksman **/
	var all_inf_sniper;
	/** Rebel Marksman **/
	var all_inf_sniper_fleet;
	/** Rebel Marksman **/
	var all_inf_sniper_jungle;
	/** Rebel Marksman **/
	var all_inf_sniper_snow;
	/** Wookiee Warrior **/
	var all_inf_wookiee;
	/** Wookiee Warrior **/
	var all_inf_wookiee_snow;
	var all_veh_remote_terminal;
	/** Tauntaun **/
	var all_walk_tauntaun;

	@:to inline function toUnitClass():UnitClass return UnitClass.named(this);

	@:to inline function toProperty():PropertyValue return this;
}
