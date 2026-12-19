package bfxlib.names;

import bf2lib.Types;

// Written by bf2_tools/gen_names.py
/** Units in SIDE\BFX\snow.lvl **/
enum abstract BfxSnow(String) to String {
	/** Rebel Assault Trooper **/
	var all_inf_officer_snow;
	/** Rebel Soldier **/
	var all_inf_rifleman_snow;
	/** Rebel Vanguard **/
	var all_inf_rocketeer_snow;
	/** Rebel Marksman **/
	var all_inf_sniper_snow;
	/** Storm Commando **/
	var imp_inf_commando_snow;
	/** Imperial Engineer **/
	var imp_inf_engineer_snow;
	/** Imperial Officer **/
	var imp_inf_officer_snow;
	/** Recon Trooper **/
	var imp_inf_recon_snow;
	/** Snowtrooper **/
	var imp_inf_rifleman_snow;
	/** Shock Trooper **/
	var imp_inf_rocketeer_snow;
	/** Scout Trooper **/
	var imp_inf_sniper_snow;
	/** Clone Commander **/
	var rep_inf_mar_commander;
	/** Clone Engineer **/
	var rep_inf_mar_engineer;
	/** Clone Assault Trooper **/
	var rep_inf_mar_officer;
	/** Galactic Marine **/
	var rep_inf_mar_rifleman;
	/** Clone Heavy Trooper **/
	var rep_inf_mar_rocketeer;

	@:to inline function toUnitClass():UnitClass return UnitClass.named(this);

	@:to inline function toProperty():PropertyValue return this;
}
