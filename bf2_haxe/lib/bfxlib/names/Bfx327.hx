package bfxlib.names;

import bf2lib.Types;

// Written by bf2_tools/gen_names.py
/** Units in SIDE\BFX\327.lvl **/
enum abstract Bfx327(String) to String {
	/** Clone Assault Trooper **/
	var rep_inf_327_officer;
	/** Clone Trooper **/
	var rep_inf_327_rifleman;
	/** Clone Heavy Trooper **/
	var rep_inf_327_rocketeer;
	/** Clone Sharpshooter **/
	var rep_inf_327_sniper;

	@:to inline function toUnitClass():UnitClass return UnitClass.named(this);

	@:to inline function toProperty():PropertyValue return this;
}
