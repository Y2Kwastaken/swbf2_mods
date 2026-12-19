package bfxlib.names;

import bf2lib.Types;

// Written by bf2_tools/gen_names.py
/** Units in SIDE\BFX\jungle.lvl **/
enum abstract BfxJungle(String) to String {
	/** Storm Commando **/
	var imp_inf_commando_jungle;
	/** Clone Commander **/
	var rep_inf_41e_commander;
	/** Clone Engineer **/
	var rep_inf_41e_engineer;
	/** Clone Assault Trooper **/
	var rep_inf_41e_officer;
	/** Clone Trooper **/
	var rep_inf_41e_rifleman;
	/** Clone Heavy Trooper **/
	var rep_inf_41e_rocketeer;
	/** Clone Sharpshooter **/
	var rep_inf_41e_sniper;

	@:to inline function toUnitClass():UnitClass return UnitClass.named(this);

	@:to inline function toProperty():PropertyValue return this;
}
