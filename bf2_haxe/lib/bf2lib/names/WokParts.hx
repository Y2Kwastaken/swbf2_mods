package bf2lib.names;

import bf2lib.Types;

// Written by bf2_tools/gen_names.py
/** Not units themselves, only for `load`: SIDE\wok.lvl **/
enum abstract WokParts(String) to String {
	/** a pack with wok_inf_mechanic, wok_inf_rocketeer, wok_inf_warrior **/
	var wok_inf_basic;
}
