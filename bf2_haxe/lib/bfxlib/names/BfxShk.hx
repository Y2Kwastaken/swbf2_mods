package bfxlib.names;

import bf2lib.Types;

// Written by bf2_tools/gen_names.py
/** Units in SIDE\BFX\shk.lvl **/
enum abstract BfxShk(String) to String {
	/** Republic Commando **/
	var rep_inf_commando_alt;

	@:to inline function toUnitClass():UnitClass return UnitClass.named(this);

	@:to inline function toProperty():PropertyValue return this;
}
