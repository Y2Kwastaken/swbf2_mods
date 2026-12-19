package bfxlib.names;

import bf2lib.Types;

// Written by bf2_tools/gen_names.py
/** Units in SIDE\BFX\desert.lvl **/
enum abstract BfxDesert(String) to String {
	var tat3_bldg_jabba;

	@:to inline function toUnitClass():UnitClass return UnitClass.named(this);

	@:to inline function toProperty():PropertyValue return this;
}
