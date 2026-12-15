package bf2.names;

import bf2.Types;

// Written by tools/gen_names.py
/** Classes in SIDE\BFX\all.lvl **/
enum abstract BfxAll(String) to String {
	var all_fly_awing;
	var all_fly_gunship_sc;
	var all_fly_snowspeeder;
	var all_fly_xwing_sc;
	var all_fly_ywing_sc;
	var all_hero_chewbacca;
	var all_hero_ferus_olin;
	var all_hero_hansolo_tat;
	var all_hero_kyle_katarn;
	var all_hero_lando;
	var all_hero_leia;
	var all_hero_luke_jedi;
	var all_hero_luke_pilot;
	var all_hero_obiwan;
	var all_hover_combatspeeder;
	var all_inf_commander;
	var all_inf_commander_alt;
	var all_inf_commando;
	var all_inf_engineer;
	var all_inf_marine;
	var all_inf_mercenary;
	var all_inf_officer;
	var all_inf_pilot;
	var all_inf_recon;
	var all_inf_recon_twilek;
	var all_inf_rifleman;
	var all_inf_rocketeer;
	var all_inf_sniper;
	var all_inf_wookiee;

	@:to inline function toUnitClass():UnitClass return UnitClass.named(this);
}
