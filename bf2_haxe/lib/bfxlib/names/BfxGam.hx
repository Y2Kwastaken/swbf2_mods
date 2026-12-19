package bfxlib.names;

import bf2lib.Types;

// Written by bf2_tools/gen_names.py
/** Units in SIDE\BFX\gam.lvl **/
enum abstract BfxGam(String) to String {
	/** Gamorrean Guard **/
	var gam_inf_gamorreanguard;
	/** Weequay **/
	var gam_inf_weequay;

	@:to inline function toUnitClass():UnitClass return UnitClass.named(this);

	@:to inline function toProperty():PropertyValue return this;
}
