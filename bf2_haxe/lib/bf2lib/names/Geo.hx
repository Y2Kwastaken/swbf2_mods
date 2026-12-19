package bf2lib.names;

import bf2lib.Types;

// Written by bf2_tools/gen_names.py
/** Units in SIDE\geo.lvl **/
enum abstract Geo(String) to String {
	/** Acklay **/
	var geo_inf_acklay;
	/** Gizor Delso **/
	var geo_inf_agro_geonosian;

	@:to inline function toUnitClass():UnitClass return UnitClass.named(this);

	@:to inline function toProperty():PropertyValue return this;
}
