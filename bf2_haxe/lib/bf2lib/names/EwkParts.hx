package bf2lib.names;

import bf2lib.Types;

// Written by bf2_tools/gen_names.py
/** Not units themselves, only for `load`: SIDE\ewk.lvl **/
enum abstract EwkParts(String) to String {
	/** a pack with ewk_inf_repair, ewk_inf_scout, ewk_inf_trooper **/
	var ewk_inf_basic;
}
