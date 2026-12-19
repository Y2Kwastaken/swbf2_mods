package bf2lib.names;

import bf2lib.Types;

// Written by bf2_tools/gen_names.py
/** Units in SIDE\imp.lvl **/
enum abstract Imp(String) to String {
	/** Probe Droid **/
	var imp_droid_probe;
	/** Landing Craft **/
	var imp_fly_ai_trooptrans;
	/** TIE Bomber **/
	var imp_fly_tiebomber_sc;
	/** TIE Fighter **/
	var imp_fly_tiefighter_sc;
	/** TIE Interceptor **/
	var imp_fly_tieinterceptor;
	/** Landing Craft **/
	var imp_fly_trooptrans;
	/** Boba Fett **/
	var imp_hero_bobafett;
	/** Darth Vader **/
	var imp_hero_darthvader;
	/** The Emperor **/
	var imp_hero_emperor;
	/** IFT-T **/
	var imp_hover_fightertank;
	/** Speeder Bike **/
	var imp_hover_speederbike;
	/** Dark Trooper **/
	var imp_inf_dark_trooper;
	/** Dark Trooper **/
	var imp_inf_dark_trooper_hunt;
	/** Imperial Engineer **/
	var imp_inf_engineer;
	/** Imperial Engineer **/
	var imp_inf_engineer_snow;
	/** Imperial Marine **/
	var imp_inf_marine;
	/** Imperial Officer **/
	var imp_inf_officer;
	var imp_inf_officer_gray;
	/** Imperial Officer **/
	var imp_inf_officer_hunt;
	/** Imperial Officer **/
	var imp_inf_officer_snow;
	/** Imperial Pilot **/
	var imp_inf_pilot;
	/** Stormtrooper **/
	var imp_inf_rifleman;
	/** Stormtrooper **/
	var imp_inf_rifleman_desert;
	/** Snowtrooper **/
	var imp_inf_rifleman_snow;
	/** Shock Trooper **/
	var imp_inf_rocketeer;
	/** Shock Trooper **/
	var imp_inf_rocketeer_snow;
	/** Scout Trooper **/
	var imp_inf_sniper;
	/** Scout Trooper **/
	var imp_inf_sniper_snow;
	/** Remote Turret Terminal **/
	var imp_veh_remote_terminal;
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
