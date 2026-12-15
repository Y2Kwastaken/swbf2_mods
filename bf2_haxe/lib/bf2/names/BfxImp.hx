package bf2.names;

import bf2.Types;

// Written by tools/gen_names.py
/** Classes in SIDE\BFX\imp.lvl **/
enum abstract BfxImp(String) to String {
	var imp_fly_tiebomber_sc;
	var imp_fly_tiefighter_sc;
	var imp_fly_tieinterceptor;
	var imp_fly_trooptrans;
	var imp_hero_bobafett;
	var imp_hero_bossk;
	var imp_hero_darthvader;
	var imp_hero_emperor;
	var imp_hero_ig88;
	var imp_hero_jerec;
	var imp_hero_marek;
	var imp_hover_fightertank;
	var imp_hover_speederbike;
	var imp_inf_commander;
	var imp_inf_commander_alt;
	var imp_inf_commando;
	var imp_inf_dark_trooper;
	var imp_inf_engineer;
	var imp_inf_engineer_alt;
	var imp_inf_marine;
	var imp_inf_officer;
	var imp_inf_pilot;
	var imp_inf_recon;
	var imp_inf_recon_alt;
	var imp_inf_rifleman;
	var imp_inf_rifleman_alt;
	var imp_inf_rocketeer;
	var imp_inf_royalguard;
	var imp_inf_sniper;
	var imp_walk_atat;
	var imp_walk_atst;
	var imp_walk_atst_jungle;
	var imp_walk_atst_snow;

	@:to inline function toUnitClass():UnitClass return UnitClass.named(this);
}
