import bf2.Army;
import bf2.Types;
import bf2.names.*;

/** 41st Elite Corps against the CIS. **/
class TarisCloneWars extends Taris {
	function soundBank() return "dag1cw";

	override function droidekas() return 4;

	function loadSides() {
		Sides.bfxRep.load([
			rep_inf_ep3_rifleman, rep_inf_ep3_rocketeer, rep_inf_ep3_engineer, rep_inf_ep3_officer, rep_inf_ep3_jettrooper,
			rep_inf_commando, rep_inf_ep2_sniper, rep_inf_barc, rep_inf_ep2_commander, rep_hero_luminara,
		]);
		Sides.bfxJungle.load([
			rep_inf_41e_rifleman, rep_inf_41e_rocketeer, rep_inf_41e_engineer, rep_inf_41e_sniper, rep_inf_41e_officer,
			rep_inf_41e_jettrooper, rep_inf_41e_commander, rep_inf_41e_barc,
		]);
		Sides.bfxShk.load([rep_inf_commando_alt]);
		Sides.bfxCis.load([
			cis_inf_rifleman, cis_inf_rocketeer, cis_inf_engineer, cis_inf_officer, cis_inf_magnaguard, cis_inf_commander,
			cis_inf_sniper, cis_inf_airdroid, cis_inf_recon_alt, cis_hero_zam,
		]);
	}

	function attackers():ArmyOptions return {
		faction: Republic, team: Taris.ATTACKERS, units: 20, reinforcements: 150,
		soldier: Army.slot(BfxJungle.rep_inf_41e_rifleman, 9, 25),
		assault: Army.slot(BfxJungle.rep_inf_41e_rocketeer, 1, 4),
		engineer: Army.slot(BfxJungle.rep_inf_41e_engineer, 1, 4),
		sniper: Army.slot(BfxJungle.rep_inf_41e_sniper, 1, 4),
		officer: Army.slot(BfxJungle.rep_inf_41e_officer, 1, 4),
		special: Army.slot(BfxRep.rep_inf_ep3_jettrooper, 1, 4),
		extra: [
			Army.slot(BfxRep.rep_inf_barc, 1, 2),
			Army.slot(BfxShk.rep_inf_commando_alt, 1, 2),
			Army.slot(BfxJungle.rep_inf_41e_commander, 0, 1),
		],
		hero: BfxRep.rep_hero_luminara,
	};

	function defenders():ArmyOptions return {
		faction: CIS, team: Taris.DEFENDERS, units: 20, reinforcements: 150,
		soldier: Army.slot(BfxCis.cis_inf_rifleman, 9, 25),
		assault: Army.slot(BfxCis.cis_inf_rocketeer, 1, 4),
		engineer: Army.slot(BfxCis.cis_inf_engineer, 1, 4),
		sniper: Army.slot(BfxCis.cis_inf_sniper, 1, 4),
		officer: Army.slot(BfxCis.cis_inf_officer, 1, 4),
		special: Army.slot(BfxCis.cis_inf_airdroid, 1, 4),
		extra: [
			Army.slot(BfxCis.cis_inf_recon_alt, 1, 2),
			Army.slot(BfxCis.cis_inf_magnaguard, 1, 2),
			Army.slot(BfxCis.cis_inf_commander, 0, 1),
		],
		hero: BfxCis.cis_hero_zam,
	};
}
