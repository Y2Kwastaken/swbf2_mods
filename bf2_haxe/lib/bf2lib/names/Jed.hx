package bf2lib.names;

import bf2lib.Types;

// Written by bf2_tools/gen_names.py
/** Units in SIDE\jed.lvl **/
enum abstract Jed(String) to String {
	/** Jedi Padawan **/
	var jed_knight_01;
	/** Jedi Knight **/
	var jed_knight_02;
	/** Jedi Protector **/
	var jed_knight_03;
	/** Jedi Knight **/
	var jed_knight_04;
	/** Jedi Master **/
	var jed_master_01;
	/** Jedi Master **/
	var jed_master_02;
	/** Jedi Master **/
	var jed_master_03;
	var jed_runner;
	/** Sith Lord **/
	var jed_sith_01;

	@:to inline function toUnitClass():UnitClass return UnitClass.named(this);

	@:to inline function toProperty():PropertyValue return this;
}
