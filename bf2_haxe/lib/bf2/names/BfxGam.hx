package bf2.names;

import bf2.Types;

// Written by tools/gen_names.py
/** Classes in SIDE\BFX\gam.lvl **/
enum abstract BfxGam(String) to String {
	var gam_inf_gamorreanguard;
	var gam_inf_mercenary;
	var gam_inf_weequay;

	@:to inline function toUnitClass():UnitClass return UnitClass.named(this);
}
