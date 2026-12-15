import bf2.Army;
import bf2.Types;
import bf2.names.*;

/** Empire against the Rebels. **/
class TarisCivilWar extends Taris {
	function soundBank() return "dag1gcw";

	function loadSides() {
		Sides.bfxImp.load([
			imp_inf_rocketeer, imp_inf_sniper, imp_inf_officer, imp_inf_dark_trooper, imp_inf_commando,
			imp_inf_rifleman_alt, imp_inf_engineer, imp_inf_recon, imp_inf_commander, imp_hero_bossk,
		]);
		Sides.bfxJungle.load([imp_inf_commando_jungle]);
		Sides.bfxAll.load([
			all_inf_rifleman, all_inf_rocketeer, all_inf_engineer, all_inf_sniper, all_inf_officer, all_inf_mercenary,
			all_inf_recon_twilek, all_inf_wookiee, all_inf_commander, all_hero_obiwan,
		]);
	}

	function attackers():ArmyOptions return {
		faction: Empire, team: Taris.ATTACKERS, units: 20, reinforcements: 150,
		soldier: Army.slot(BfxImp.imp_inf_rifleman_alt, 9, 25),
		assault: Army.slot(BfxImp.imp_inf_rocketeer, 1, 4),
		engineer: Army.slot(BfxImp.imp_inf_engineer, 1, 4),
		sniper: Army.slot(BfxImp.imp_inf_sniper, 1, 4),
		officer: Army.slot(BfxImp.imp_inf_officer, 1, 4),
		special: Army.slot(BfxImp.imp_inf_dark_trooper, 1, 4),
		extra: [
			Army.slot(BfxImp.imp_inf_recon, 1, 2),
			Army.slot(BfxJungle.imp_inf_commando_jungle, 1, 2),
			Army.slot(BfxImp.imp_inf_commander, 0, 1),
		],
		hero: BfxImp.imp_hero_bossk,
	};

	function defenders():ArmyOptions return {
		faction: Alliance, team: Taris.DEFENDERS, units: 20, reinforcements: 150,
		soldier: Army.slot(BfxAll.all_inf_rifleman, 9, 25),
		assault: Army.slot(BfxAll.all_inf_rocketeer, 1, 4),
		engineer: Army.slot(BfxAll.all_inf_engineer, 1, 4),
		sniper: Army.slot(BfxAll.all_inf_sniper, 1, 4),
		officer: Army.slot(BfxAll.all_inf_officer, 1, 4),
		special: Army.slot(BfxAll.all_inf_mercenary, 1, 4),
		extra: [
			Army.slot(BfxAll.all_inf_recon_twilek, 1, 2),
			Army.slot(BfxAll.all_inf_wookiee, 1, 2),
			Army.slot(BfxAll.all_inf_commander, 0, 1),
		],
		hero: BfxAll.all_hero_obiwan,
	};
}
