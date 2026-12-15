package bf2.names;

import bf2.Types;

// Written by tools/gen_names.py
/** Classes in SIDE\gar.lvl **/
enum abstract Gar(String) to String {
	var gar_inf_naboo_queen;
	var gar_inf_soldier;
	var gar_inf_temple_soldier;
	var gar_inf_temple_vanguard;
	var gar_inf_vanguard;

	@:to inline function toUnitClass():UnitClass return UnitClass.named(this);
}
