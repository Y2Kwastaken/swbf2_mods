package bfxlib.names;

import bf2lib.Types;

// Written by bf2_tools/gen_names.py
/** Units in SIDE\BFX\cis.lvl **/
enum abstract BfxCis(String) to String {
	/** Droid Starfighter **/
	var cis_fly_droidfighter_sc;
	/** Droid Gunship **/
	var cis_fly_droidgunship;
	/** Droid Starfighter **/
	var cis_fly_dsf;
	/** Belbullab-22 Starfighter **/
	var cis_fly_greviousfighter;
	/** Droid Tri-fighter **/
	var cis_fly_tridroidfighter;
	/** Count Dooku **/
	var cis_hero_countdooku;
	/** Darth Maul **/
	var cis_hero_darthmaul;
	/** Durge **/
	var cis_hero_durge;
	/** General Grievous **/
	var cis_hero_grievous;
	/** Jango Fett **/
	var cis_hero_jangofett;
	/** Asajj Ventress **/
	var cis_hero_ventress;
	/** Zam Wessell **/
	var cis_hero_zam;
	/** AAT **/
	var cis_hover_aat;
	/** STAP **/
	var cis_hover_stap;
	/** Aerial Droid **/
	var cis_inf_airdroid;
	/** Commander Droid **/
	var cis_inf_commander;
	/** Droideka **/
	var cis_inf_droideka;
	/** Engineer Droid **/
	var cis_inf_engineer;
	/** MagnaGuard **/
	var cis_inf_magnaguard;
	/** Droid Marine **/
	var cis_inf_marine;
	/** Trandoshan Mercenary **/
	var cis_inf_mercenary;
	/** Neimoidian Sniper **/
	var cis_inf_nem_sniper;
	/** Super Battle Droid **/
	var cis_inf_officer;
	/** Pilot Droid **/
	var cis_inf_pilot;
	/** Shadow Droid **/
	var cis_inf_recon;
	/** IG Recon Droid **/
	var cis_inf_recon_alt;
	/** Battle Droid **/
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

	@:to inline function toUnitClass():UnitClass return UnitClass.named(this);

	@:to inline function toProperty():PropertyValue return this;
}
