package bf2lib.names;

import bf2lib.Types;

// Written by bf2_tools/gen_names.py
/** Units in SIDE\gam.lvl **/
enum abstract Gam(String) to String {
	/** Gamorrean Guard **/
	var gam_inf_gamorreanguard;

	@:to inline function toUnitClass():UnitClass return UnitClass.named(this);

	@:to inline function toProperty():PropertyValue return this;
}
