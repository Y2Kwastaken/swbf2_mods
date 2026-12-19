package bf2lib.names;

import bf2lib.Types;

// Written by bf2_tools/gen_names.py
/** Units in SIDE\rep.lvl **/
enum abstract Rep(String) to String {
	var kam_fly_ride_gunship;
	var rep_bldg_forwardcenter;
	/** Republic Starfighter **/
	var rep_fly_anakinstarfighter_sc;
	/** ARC-170 Starfighter **/
	var rep_fly_arc170fighter_sc;
	/** LA-AT/i Gunship **/
	var rep_fly_gunship;
	/** LA-AT Gunship **/
	var rep_fly_gunship_sc;
	/** Jedi Starfighter **/
	var rep_fly_jedifighter_sc;
	/** LAAT Gunship **/
	var rep_fly_ride_gunship;
	/** V-Wing **/
	var rep_fly_vwing;
	/** Aayla Secura **/
	var rep_hero_aalya;
	/** Anakin Skywalker **/
	var rep_hero_anakin;
	/** Anakin Skywalker **/
	var rep_hero_cloakedanakin;
	/** Ki-Adi-Mundi **/
	var rep_hero_kiyadimundi;
	/** Mace Windu **/
	var rep_hero_macewindu;
	var rep_hero_macewindu_obi;
	/** Obi-Wan **/
	var rep_hero_obiwan;
	/** Yoda **/
	var rep_hero_yoda;
	/** BARC Speeder **/
	var rep_hover_barcspeeder;
	/** IFT-X **/
	var rep_hover_fightertank;
	/** Clone Engineer **/
	var rep_inf_ep2_engineer;
	/** Jet Trooper **/
	var rep_inf_ep2_jettrooper;
	/** Jet Trooper **/
	var rep_inf_ep2_jettrooper_rifleman;
	/** Jet Trooper **/
	var rep_inf_ep2_jettrooper_sniper;
	/** Jet Trooper **/
	var rep_inf_ep2_jettrooper_training;
	/** Clone Marine **/
	var rep_inf_ep2_marine;
	/** Clone Pilot **/
	var rep_inf_ep2_pilot;
	/** Clone Trooper **/
	var rep_inf_ep2_rifleman;
	/** Heavy Trooper **/
	var rep_inf_ep2_rocketeer;
	/** Rail Arc Trooper **/
	var rep_inf_ep2_rocketeer_chaingun;
	/** Clone Sharpshooter **/
	var rep_inf_ep2_sniper;
	/** Clone Engineer **/
	var rep_inf_ep3_engineer;
	/** Jet Trooper **/
	var rep_inf_ep3_jettrooper;
	/** Clone Marine **/
	var rep_inf_ep3_marine;
	/** Clone Commander **/
	var rep_inf_ep3_officer;
	/** Clone Pilot **/
	var rep_inf_ep3_pilot;
	/** Clone Trooper **/
	var rep_inf_ep3_rifleman;
	/** Heavy Trooper **/
	var rep_inf_ep3_rocketeer;
	/** Clone Sharpshooter **/
	var rep_inf_ep3_sniper;
	/** Clone Sharpshooter **/
	var rep_inf_ep3_sniper_felucia;
	var rep_veh_remote_terminal;
	/** AT-TE **/
	var rep_walk_atte;
	/** AT-RT **/
	var rep_walk_oneman_atst;
	/** LAAT Gunship **/
	var uta_fly_ride_gunship;
	/** LAAT Gunship **/
	var uta_fly_ride_gunshipmyg;

	@:to inline function toUnitClass():UnitClass return UnitClass.named(this);

	@:to inline function toProperty():PropertyValue return this;
}
