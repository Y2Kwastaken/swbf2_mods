package bf2.names;

import bf2.Types;

// Written by tools/gen_names.py
/** Classes in SIDE\des.lvl **/
enum abstract Des(String) to String {
	var tat_inf_jawa;
	var tat_inf_tuskenhunter;
	var tat_inf_tuskenraider;

	@:to inline function toUnitClass():UnitClass return UnitClass.named(this);
}
