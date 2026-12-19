package bfxlib.names;

import bf2lib.Types;

// Written by bf2_tools/gen_names.py
/** Units in SIDE\BFX\imp.lvl **/
enum abstract BfxImp(String) to String {
	/** TIE Bomber **/
	var imp_fly_tiebomber_sc;
	/** TIE Fighter **/
	var imp_fly_tiefighter_sc;
	/** TIE Interceptor **/
	var imp_fly_tieinterceptor;
	/** TIE Defender **/
	var imp_fly_trooptrans;
	/** Boba Fett **/
	var imp_hero_bobafett;
	/** Bossk **/
	var imp_hero_bossk;
	/** Darth Vader **/
	var imp_hero_darthvader;
	/** The Emperor **/
	var imp_hero_emperor;
	/** IG-88 **/
	var imp_hero_ig88;
	/** Jerec **/
	var imp_hero_jerec;
	/** Starkiller **/
	var imp_hero_marek;
	/** IFT-T **/
	var imp_hover_fightertank;
	/** Speeder Bike **/
	var imp_hover_speederbike;
	/** Imperial Commander **/
	var imp_inf_commander;
	/** Imperial Commander **/
	var imp_inf_commander_alt;
	/** Storm Commando **/
	var imp_inf_commando;
	/** Dark Trooper **/
	var imp_inf_dark_trooper;
	/** Imperial Engineer **/
	var imp_inf_engineer;
	/** Imperial Gunner **/
	var imp_inf_engineer_alt;
	/** Imperial Marine **/
	var imp_inf_marine;
	/** Imperial Officer **/
	var imp_inf_officer;
	/** Imperial Pilot **/
	var imp_inf_pilot;
	/** Shadow Stormtrooper **/
	var imp_inf_recon;
	/** Novatrooper **/
	var imp_inf_recon_alt;
	/** Stormtrooper **/
	var imp_inf_rifleman;
	/** Stormtrooper **/
	var imp_inf_rifleman_alt;
	/** Shock Trooper **/
	var imp_inf_rocketeer;
	/** Royal Guard **/
	var imp_inf_royalguard;
	/** Scout Trooper **/
	var imp_inf_sniper;
	/** AT-AT **/
	var imp_walk_atat;
	/** AT-ST **/
	var imp_walk_atst;
	/** AT-ST **/
	var imp_walk_atst_jungle;
	/** AT-ST **/
	var imp_walk_atst_snow;

	@:to inline function toUnitClass():UnitClass return UnitClass.named(this);

	@:to inline function toProperty():PropertyValue return this;
}
