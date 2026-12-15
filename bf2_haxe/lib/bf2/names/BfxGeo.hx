package bf2.names;

import bf2.Types;

// Written by tools/gen_names.py
/** Classes in SIDE\BFX\geo.lvl **/
enum abstract BfxGeo(String) to String {
	var gen_inf_geonosian;

	@:to inline function toUnitClass():UnitClass return UnitClass.named(this);
}
