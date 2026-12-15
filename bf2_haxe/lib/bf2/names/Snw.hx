package bf2.names;

import bf2.Types;

// Written by tools/gen_names.py
/** Classes in SIDE\snw.lvl **/
enum abstract Snw(String) to String {
	var snw_inf_wampa;

	@:to inline function toUnitClass():UnitClass return UnitClass.named(this);
}
