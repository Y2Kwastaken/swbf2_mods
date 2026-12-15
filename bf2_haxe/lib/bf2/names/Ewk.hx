package bf2.names;

import bf2.Types;

// Written by tools/gen_names.py
/** Classes in SIDE\ewk.lvl **/
enum abstract Ewk(String) to String {
	var ewk_inf_basic;

	@:to inline function toUnitClass():UnitClass return UnitClass.named(this);
}
