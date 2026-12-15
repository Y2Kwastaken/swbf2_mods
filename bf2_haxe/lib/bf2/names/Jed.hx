package bf2.names;

import bf2.Types;

// Written by tools/gen_names.py
/** Classes in SIDE\jed.lvl **/
enum abstract Jed(String) to String {
	var jed_knight_01;
	var jed_knight_02;
	var jed_knight_03;
	var jed_knight_04;
	var jed_master_01;
	var jed_master_02;
	var jed_master_03;
	var jed_runner;
	var jed_sith_01;

	@:to inline function toUnitClass():UnitClass return UnitClass.named(this);
}
