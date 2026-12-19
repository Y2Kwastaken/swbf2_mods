package bf2lib.names;

import bf2lib.Types;

// Written by bf2_tools/gen_names.py
/** Units in SIDE\gun.lvl **/
enum abstract Gun(String) to String {
	/** Gungan **/
	var gun_inf_defender;
	/** Gungan **/
	var gun_inf_rider;
	/** Gungan **/
	var gun_inf_soldier;
	/** Kaadu **/
	var gun_walk_kaadu;

	@:to inline function toUnitClass():UnitClass return UnitClass.named(this);

	@:to inline function toProperty():PropertyValue return this;
}
