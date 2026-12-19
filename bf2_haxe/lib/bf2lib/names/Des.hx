package bf2lib.names;

import bf2lib.Types;

// Written by bf2_tools/gen_names.py
/** Units in SIDE\des.lvl **/
enum abstract Des(String) to String {
	/** Jawa **/
	var tat_inf_jawa;
	/** Tusken Hunter **/
	var tat_inf_tuskenhunter;
	/** Tusken Raider **/
	var tat_inf_tuskenraider;

	@:to inline function toUnitClass():UnitClass return UnitClass.named(this);

	@:to inline function toProperty():PropertyValue return this;
}
