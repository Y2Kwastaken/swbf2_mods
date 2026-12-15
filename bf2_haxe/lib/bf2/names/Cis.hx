package bf2.names;

import bf2.Types;

// Written by tools/gen_names.py
/** Classes in SIDE\cis.lvl **/
enum abstract Cis(String) to String {
	var cis_fly_droidfighter_dome;
	var cis_fly_droidfighter_sc;
	var cis_fly_droidgunship;
	var cis_fly_fedlander_dome;
	var cis_fly_greviousfighter;
	var cis_fly_gunship_dome;
	var cis_fly_maf;
	var cis_fly_tridroidfighter;
	var cis_hero_countdooku;
	var cis_hero_darthmaul;
	var cis_hero_grievous;
	var cis_hero_jangofett;
	var cis_hover_aat;
	var cis_hover_stap;
	var cis_inf_droideka;
	var cis_inf_engineer;
	var cis_inf_marine;
	var cis_inf_officer;
	var cis_inf_officer_hunt;
	var cis_inf_pilot;
	var cis_inf_rifleman;
	var cis_inf_rocketeer;
	var cis_inf_sniper;
	var cis_tread_hailfire;
	var cis_tread_snailtank;
	var cis_walk_spider;
	var cis_walk_spiderkas;

	@:to inline function toUnitClass():UnitClass return UnitClass.named(this);
}
