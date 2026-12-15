package bf2.names;

import bf2.Types;

// Written by tools/gen_names.py
/** Classes in SIDE\gun.lvl **/
enum abstract Gun(String) to String {
	var gun_inf_defender;
	var gun_inf_rider;
	var gun_inf_soldier;
	var gun_walk_kaadu;

	@:to inline function toUnitClass():UnitClass return UnitClass.named(this);
}
