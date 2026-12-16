import bf2lib.Army;
import bfxlib.BfxArmies;
import bfxlib.names.*;

/** Armies put together by hand; the Civil War uses ready ones from BfxArmies. **/
class TarisCloneWars {
	/** 41st Elite Corps, with a Neimoidian as sniper. **/
	public static function clones():Army return {
		faction: Republic,
		load: () -> {
			BfxSides.rep.load([
				rep_inf_ep3_rifleman, rep_inf_ep3_rocketeer, rep_inf_ep3_engineer, rep_inf_ep3_officer, rep_inf_ep3_jettrooper,
				rep_inf_commando, rep_inf_ep2_sniper, rep_inf_barc, rep_inf_ep2_commander, rep_hero_luminara,
			]);
			BfxSides.jungle.load([
				rep_inf_41e_rifleman, rep_inf_41e_rocketeer, rep_inf_41e_engineer, rep_inf_41e_sniper, rep_inf_41e_officer,
				rep_inf_41e_commander,
			], [rep_inf_41e_jettrooper, rep_inf_41e_barc]);
			BfxSides.shk.load([rep_inf_commando_alt]);
		},
		soldier: BfxJungle.rep_inf_41e_rifleman,
		assault: BfxJungle.rep_inf_41e_rocketeer,
		engineer: BfxJungle.rep_inf_41e_engineer,
		sniper: BfxCis.cis_inf_nem_sniper,
		officer: BfxJungle.rep_inf_41e_officer,
		special: BfxRep.rep_inf_ep3_jettrooper,
		extra: BfxArmies.elites(BfxRep.rep_inf_barc, BfxShk.rep_inf_commando_alt, BfxJungle.rep_inf_41e_commander),
		hero: BfxRep.rep_hero_luminara,
	};

	/** The CIS, with Zam Wesell. **/
	public static function droids():Army return {
		faction: CIS,
		load: () -> {
			BfxSides.cis.load([
				cis_inf_rifleman, cis_inf_rocketeer, cis_inf_engineer, cis_inf_officer, cis_inf_magnaguard, cis_inf_commander,
				cis_inf_sniper, cis_inf_nem_sniper, cis_inf_airdroid, cis_inf_recon_alt, cis_hero_zam,
			]);
		},
		soldier: BfxCis.cis_inf_rifleman,
		assault: BfxCis.cis_inf_rocketeer,
		engineer: BfxCis.cis_inf_engineer,
		sniper: BfxCis.cis_inf_sniper,
		officer: BfxCis.cis_inf_officer,
		special: BfxCis.cis_inf_airdroid,
		extra: BfxArmies.elites(BfxCis.cis_inf_recon_alt, BfxCis.cis_inf_magnaguard, BfxCis.cis_inf_commander),
		hero: BfxCis.cis_hero_zam,
	};
}
