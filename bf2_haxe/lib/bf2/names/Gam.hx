package bf2.names;

import bf2.Types;

// Written by tools/gen_names.py
/** Classes in SIDE\gam.lvl **/
enum abstract Gam(String) to String {
	var gam_inf_gamorreanguard;

	@:to inline function toUnitClass():UnitClass return UnitClass.named(this);
}
