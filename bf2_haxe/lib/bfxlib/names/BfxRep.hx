package bfxlib.names;

import bf2lib.Types;

// Written by bf2_tools/gen_names.py
/** Units in SIDE\BFX\rep.lvl **/
enum abstract BfxRep(String) to String {
	/** V-19 Starfighter **/
	var rep_fly_anakinstarfighter_sc;
	/** ARC-170 Starfighter **/
	var rep_fly_arc170fighter_sc;
	/** LA-AT Gunship **/
	var rep_fly_gunship_sc;
	/** V-Wing **/
	var rep_fly_vwing;
	/** Aayla Secura **/
	var rep_hero_aalya;
	/** Anakin Skywalker **/
	var rep_hero_anakin;
	/** Cin Drallig **/
	var rep_hero_drallig;
	/** Ki-Adi-Mundi **/
	var rep_hero_kiyadimundi;
	/** Luminara Unduli **/
	var rep_hero_luminara;
	/** Mace Windu **/
	var rep_hero_macewindu;
	/** Obi-Wan **/
	var rep_hero_obiwan;
	/** Plo Koon **/
	var rep_hero_plokoon;
	/** Qui-Gon Jinn **/
	var rep_hero_quigon;
	/** Shaak Ti **/
	var rep_hero_shaakti;
	/** Yoda **/
	var rep_hero_yoda;
	/** BARC Speeder **/
	var rep_hover_barcspeeder;
	/** IFT-X **/
	var rep_hover_fightertank;
	/** ARC Captain **/
	var rep_inf_arc_commander;
	/** ARC Heavy Gunner **/
	var rep_inf_arc_officer;
	/** ARC Heavy Trooper **/
	var rep_inf_arc_rocketeer;
	/** Clone Assassin **/
	var rep_inf_assassin;
	/** BARC Trooper **/
	var rep_inf_barc;
	/** Republic Commando **/
	var rep_inf_commando;
	/** Covert Ops Trooper **/
	var rep_inf_covert_ops;
	/** Clone Commander **/
	var rep_inf_ep2_commander;
	/** Clone Engineer **/
	var rep_inf_ep2_engineer;
	/** Jet Trooper **/
	var rep_inf_ep2_jettrooper;
	/** Clone Assault Trooper **/
	var rep_inf_ep2_officer;
	/** ARC Trooper **/
	var rep_inf_ep2_recon;
	/** Clone Trooper **/
	var rep_inf_ep2_rifleman;
	/** Clone Heavy Trooper **/
	var rep_inf_ep2_rocketeer;
	/** Clone Sharpshooter **/
	var rep_inf_ep2_sniper;
	/** Clone Commander **/
	var rep_inf_ep3_commander;
	/** Clone Engineer **/
	var rep_inf_ep3_engineer;
	/** Jet Trooper **/
	var rep_inf_ep3_jettrooper;
	/** Clone Marine **/
	var rep_inf_ep3_marine;
	/** Clone Assault Trooper **/
	var rep_inf_ep3_officer;
	/** Clone Pilot **/
	var rep_inf_ep3_pilot;
	/** Shadow Trooper **/
	var rep_inf_ep3_recon;
	/** Clone Trooper **/
	var rep_inf_ep3_rifleman;
	/** Clone Heavy Trooper **/
	var rep_inf_ep3_rocketeer;
	/** Clone Sharpshooter **/
	var rep_inf_ep3_sniper;
	/** AT-TE **/
	var rep_walk_atte;
	/** AT-RT **/
	var rep_walk_atxt;
	/** AT-RT **/
	var rep_walk_oneman_atst;

	@:to inline function toUnitClass():UnitClass return UnitClass.named(this);

	@:to inline function toProperty():PropertyValue return this;
}
