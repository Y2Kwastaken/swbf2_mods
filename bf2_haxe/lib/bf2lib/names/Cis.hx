package bf2lib.names;

import bf2lib.Types;

// Written by bf2_tools/gen_names.py
/** Units in SIDE\cis.lvl **/
enum abstract Cis(String) to String {
	/** Droid Starfighter **/
	var cis_fly_droidfighter_sc;
	/** Droid Gunship **/
	var cis_fly_droidgunship;
	/** CIS Strike Bomber **/
	var cis_fly_greviousfighter;
	/** MAF **/
	var cis_fly_maf;
	/** Droid Tri-fighter **/
	var cis_fly_tridroidfighter;
	/** Count Dooku **/
	var cis_hero_countdooku;
	/** Darth Maul **/
	var cis_hero_darthmaul;
	/** General Grievous **/
	var cis_hero_grievous;
	/** Jango Fett **/
	var cis_hero_jangofett;
	/** AAT **/
	var cis_hover_aat;
	/** STAP **/
	var cis_hover_stap;
	/** Droideka **/
	var cis_inf_droideka;
	/** Engineer Droid **/
	var cis_inf_engineer;
	/** Droid Marine **/
	var cis_inf_marine;
	/** MagnaGuard **/
	var cis_inf_officer;
	/** MagnaGuard **/
	var cis_inf_officer_hunt;
	/** Pilot Droid **/
	var cis_inf_pilot;
	/** Super Battle Droid **/
	var cis_inf_rifleman;
	/** Assault Droid **/
	var cis_inf_rocketeer;
	/** Assassin Droid **/
	var cis_inf_sniper;
	/** Hailfire Tank **/
	var cis_tread_hailfire;
	/** Armored Tank Droid **/
	var cis_tread_snailtank;
	/** Spider Walker **/
	var cis_walk_spider;
	var cis_walk_spiderkas;

	@:to inline function toUnitClass():UnitClass return UnitClass.named(this);

	@:to inline function toProperty():PropertyValue return this;
}
