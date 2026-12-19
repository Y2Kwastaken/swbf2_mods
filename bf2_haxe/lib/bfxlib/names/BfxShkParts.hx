package bfxlib.names;

import bf2lib.Types;

// Written by bf2_tools/gen_names.py
/** Not units themselves, only for `load`: SIDE\BFX\shk.lvl **/
enum abstract BfxShkParts(String) to String {
	/** repaint, only textures **/
	var rep_inf_shk_commander;
	/** repaint, only textures **/
	var rep_inf_shk_engineer;
	/** repaint, only textures **/
	var rep_inf_shk_jettrooper;
	/** repaint, only textures **/
	var rep_inf_shk_officer;
	/** repaint, only textures **/
	var rep_inf_shk_rifleman;
	/** repaint, only textures **/
	var rep_inf_shk_rocketeer;
	/** repaint, only textures **/
	var rep_inf_shk_sniper;
}
