package bf2.names;

import bf2.Types;

// Written by tools/gen_names.py
/** Classes in SIDE\BFX\wok.lvl **/
enum abstract BfxWok(String) to String {
	var wok_inf_basic;

	@:to inline function toUnitClass():UnitClass return UnitClass.named(this);
}
