package bf2.names;

import bf2.Types;

// Written by tools/gen_names.py
/** Classes in SIDE\rep.lvl **/
enum abstract Rep(String) to String {
	var kam_fly_ride_gunship;
	var rep_bldg_forwardcenter;
	var rep_fly_anakinstarfighter_sc;
	var rep_fly_arc170fighter_dome;
	var rep_fly_arc170fighter_sc;
	var rep_fly_assault_dome;
	var rep_fly_cat_dome;
	var rep_fly_gunship;
	var rep_fly_gunship_dome;
	var rep_fly_gunship_sc;
	var rep_fly_jedifighter_dome;
	var rep_fly_jedifighter_sc;
	var rep_fly_ride_gunship;
	var rep_fly_vwing;
	var rep_hero_aalya;
	var rep_hero_anakin;
	var rep_hero_cloakedanakin;
	var rep_hero_kiyadimundi;
	var rep_hero_macewindu;
	var rep_hero_macewindu_obi;
	var rep_hero_obiwan;
	var rep_hero_yoda;
	var rep_hover_barcspeeder;
	var rep_hover_fightertank;
	var rep_inf_ep2_engineer;
	var rep_inf_ep2_jettrooper;
	var rep_inf_ep2_jettrooper_rifleman;
	var rep_inf_ep2_jettrooper_sniper;
	var rep_inf_ep2_jettrooper_training;
	var rep_inf_ep2_marine;
	var rep_inf_ep2_officer;
	var rep_inf_ep2_officer_training;
	var rep_inf_ep2_pilot;
	var rep_inf_ep2_rifleman;
	var rep_inf_ep2_rocketeer;
	var rep_inf_ep2_rocketeer_chaingun;
	var rep_inf_ep2_sniper;
	var rep_inf_ep3_engineer;
	var rep_inf_ep3_jettrooper;
	var rep_inf_ep3_marine;
	var rep_inf_ep3_officer;
	var rep_inf_ep3_pilot;
	var rep_inf_ep3_rifleman;
	var rep_inf_ep3_rocketeer;
	var rep_inf_ep3_sniper;
	var rep_inf_ep3_sniper_felucia;
	var rep_veh_remote_terminal;
	var rep_walk_atte;
	var rep_walk_oneman_atst;
	var uta1_prop_gunship;
	var uta_fly_ride_gunship;
	var uta_fly_ride_gunshipmyg;

	@:to inline function toUnitClass():UnitClass return UnitClass.named(this);
}
