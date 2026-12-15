package bf2.names;

import bf2.Types;

// Written by tools/gen_names.py
/** Classes in SIDE\BFX\rep.lvl **/
enum abstract BfxRep(String) to String {
	var rep_fly_anakinstarfighter_sc;
	var rep_fly_arc170fighter_sc;
	var rep_fly_gunship_sc;
	var rep_fly_vwing;
	var rep_hero_aalya;
	var rep_hero_anakin;
	var rep_hero_drallig;
	var rep_hero_kiyadimundi;
	var rep_hero_luminara;
	var rep_hero_macewindu;
	var rep_hero_obiwan;
	var rep_hero_plokoon;
	var rep_hero_quigon;
	var rep_hero_shaakti;
	var rep_hero_yoda;
	var rep_hover_barcspeeder;
	var rep_hover_fightertank;
	var rep_inf_arc_commander;
	var rep_inf_arc_officer;
	var rep_inf_arc_rocketeer;
	var rep_inf_assassin;
	var rep_inf_barc;
	var rep_inf_commando;
	var rep_inf_covert_ops;
	var rep_inf_ep2_commander;
	var rep_inf_ep2_engineer;
	var rep_inf_ep2_jettrooper;
	var rep_inf_ep2_officer;
	var rep_inf_ep2_recon;
	var rep_inf_ep2_rifleman;
	var rep_inf_ep2_rocketeer;
	var rep_inf_ep2_sniper;
	var rep_inf_ep3_commander;
	var rep_inf_ep3_engineer;
	var rep_inf_ep3_jettrooper;
	var rep_inf_ep3_marine;
	var rep_inf_ep3_officer;
	var rep_inf_ep3_pilot;
	var rep_inf_ep3_recon;
	var rep_inf_ep3_rifleman;
	var rep_inf_ep3_rocketeer;
	var rep_inf_ep3_sniper;
	var rep_walk_atte;
	var rep_walk_atxt;
	var rep_walk_oneman_atst;

	@:to inline function toUnitClass():UnitClass return UnitClass.named(this);
}
