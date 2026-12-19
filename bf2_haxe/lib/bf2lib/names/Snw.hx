package bf2lib.names;

import bf2lib.Types;

// Written by bf2_tools/gen_names.py
/** Units in SIDE\snw.lvl **/
enum abstract Snw(String) to String {
	/** Wampa **/
	var snw_inf_wampa;

	@:to inline function toUnitClass():UnitClass return UnitClass.named(this);

	@:to inline function toProperty():PropertyValue return this;
}
