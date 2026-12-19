package bfxlib.names;

import bf2lib.Types;

// Written by bf2_tools/gen_names.py
/** Units in SIDE\BFX\all.lvl **/
enum abstract BfxAll(String) to String {
	/** A-Wing **/
	var all_fly_awing;
	/** B-Wing **/
	var all_fly_gunship_sc;
	/** Snowspeeder **/
	var all_fly_snowspeeder;
	/** X-Wing **/
	var all_fly_xwing_sc;
	/** Y-Wing **/
	var all_fly_ywing_sc;
	/** Chewbacca **/
	var all_hero_chewbacca;
	/** Ferus Olin **/
	var all_hero_ferus_olin;
	/** Han Solo **/
	var all_hero_hansolo_tat;
	/** Kyle Katarn **/
	var all_hero_kyle_katarn;
	/** Lando Calrissian **/
	var all_hero_lando;
	/** Princess Leia **/
	var all_hero_leia;
	/** Luke Skywalker **/
	var all_hero_luke_jedi;
	/** Pilot Luke **/
	var all_hero_luke_pilot;
	/** Obi-Wan Kenobi **/
	var all_hero_obiwan;
	/** Alliance AAC-1 **/
	var all_hover_combatspeeder;
	/** Rebel Commander **/
	var all_inf_commander;
	/** Rebel Commander **/
	var all_inf_commander_alt;
	/** SpecForce Commando **/
	var all_inf_commando;
	/** Rebel Pilot **/
	var all_inf_engineer;
	/** SpecForce Marine **/
	var all_inf_marine;
	/** Rebel Mercenary **/
	var all_inf_mercenary;
	/** Rebel Assault Trooper **/
	var all_inf_officer;
	/** Rebel Pilot **/
	var all_inf_pilot;
	/** Bothan Spy **/
	var all_inf_recon;
	/** Twilek Spy **/
	var all_inf_recon_twilek;
	/** Rebel Soldier **/
	var all_inf_rifleman;
	/** Rebel Vanguard **/
	var all_inf_rocketeer;
	/** Rebel Marksman **/
	var all_inf_sniper;
	/** Wookiee Warrior **/
	var all_inf_wookiee;

	@:to inline function toUnitClass():UnitClass return UnitClass.named(this);

	@:to inline function toProperty():PropertyValue return this;
}
