package bf2lib.names;

import bf2lib.Types;

// Written by bf2_tools/gen_names.py
/** Units in SIDE\gar.lvl **/
enum abstract Gar(String) to String {
	/** Queen of Naboo **/
	var gar_inf_naboo_queen;
	/** Naboo Guard **/
	var gar_inf_soldier;
	/** Temple Soldier **/
	var gar_inf_temple_soldier;
	/** Temple Vanguard **/
	var gar_inf_temple_vanguard;
	var gar_inf_vanguard;

	@:to inline function toUnitClass():UnitClass return UnitClass.named(this);

	@:to inline function toProperty():PropertyValue return this;
}
