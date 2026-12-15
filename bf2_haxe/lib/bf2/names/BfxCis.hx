package bf2.names;

import bf2.Types;

// Written by tools/gen_names.py
/** Classes in SIDE\BFX\cis.lvl **/
enum abstract BfxCis(String) to String {
	var cis_fly_droidfighter_sc;
	var cis_fly_droidgunship;
	var cis_fly_dsf;
	var cis_fly_greviousfighter;
	var cis_fly_tridroidfighter;
	var cis_hero_countdooku;
	var cis_hero_darthmaul;
	var cis_hero_durge;
	var cis_hero_grievous;
	var cis_hero_jangofett;
	var cis_hero_ventress;
	var cis_hero_zam;
	var cis_hover_aat;
	var cis_hover_stap;
	var cis_inf_airdroid;
	var cis_inf_commander;
	var cis_inf_droideka;
	var cis_inf_engineer;
	var cis_inf_magnaguard;
	var cis_inf_marine;
	var cis_inf_mercenary;
	var cis_inf_nem_sniper;
	var cis_inf_officer;
	var cis_inf_pilot;
	var cis_inf_recon;
	var cis_inf_recon_alt;
	var cis_inf_rifleman;
	var cis_inf_rocketeer;
	var cis_inf_sniper;
	var cis_tread_hailfire;
	var cis_tread_snailtank;
	var cis_walk_spider;

	@:to inline function toUnitClass():UnitClass return UnitClass.named(this);
}
