package bf2.names;

import bf2.Types;

// Written by tools/gen_names.py
/** Classes in SIDE\geo.lvl **/
enum abstract Geo(String) to String {
	var gen_inf_geonosian;
	var geo_inf_acklay;
	var geo_inf_agro_geonosian;

	@:to inline function toUnitClass():UnitClass return UnitClass.named(this);
}
