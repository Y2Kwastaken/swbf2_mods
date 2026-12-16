package bf2lib;

import bf2lib.names.*;

/** The four armies most stock missions use. Only the hero differs per map. **/
class StockArmies {
	public static function republic(hero:Rep):Army return {
		faction: Republic,
		load: () -> Sides.rep.load([
			rep_inf_ep3_rifleman, rep_inf_ep3_rocketeer, rep_inf_ep3_engineer, rep_inf_ep3_sniper, rep_inf_ep3_officer,
			rep_inf_ep3_jettrooper, hero,
		]),
		soldier: Rep.rep_inf_ep3_rifleman,
		assault: Rep.rep_inf_ep3_rocketeer,
		engineer: Rep.rep_inf_ep3_engineer,
		sniper: Rep.rep_inf_ep3_sniper,
		officer: Rep.rep_inf_ep3_officer,
		special: Rep.rep_inf_ep3_jettrooper,
		hero: hero,
	};

	public static function cis(hero:Cis):Army return {
		faction: CIS,
		load: () -> Sides.cis.load([
			cis_inf_rifleman, cis_inf_rocketeer, cis_inf_engineer, cis_inf_sniper, cis_inf_officer, cis_inf_droideka, hero,
		]),
		soldier: Cis.cis_inf_rifleman,
		assault: Cis.cis_inf_rocketeer,
		engineer: Cis.cis_inf_engineer,
		sniper: Cis.cis_inf_sniper,
		officer: Cis.cis_inf_officer,
		special: Cis.cis_inf_droideka,
		hero: hero,
	};

	public static function alliance(hero:All):Army return {
		faction: Alliance,
		load: () -> Sides.all.load([
			all_inf_rifleman, all_inf_rocketeer, all_inf_engineer, all_inf_sniper, all_inf_officer, all_inf_wookiee, hero,
		]),
		soldier: All.all_inf_rifleman,
		assault: All.all_inf_rocketeer,
		engineer: All.all_inf_engineer,
		sniper: All.all_inf_sniper,
		officer: All.all_inf_officer,
		special: All.all_inf_wookiee,
		hero: hero,
	};

	public static function empire(hero:Imp):Army return {
		faction: Empire,
		load: () -> Sides.imp.load([
			imp_inf_rifleman, imp_inf_rocketeer, imp_inf_engineer, imp_inf_sniper, imp_inf_officer, imp_inf_dark_trooper, hero,
		]),
		soldier: Imp.imp_inf_rifleman,
		assault: Imp.imp_inf_rocketeer,
		engineer: Imp.imp_inf_engineer,
		sniper: Imp.imp_inf_sniper,
		officer: Imp.imp_inf_officer,
		special: Imp.imp_inf_dark_trooper,
		hero: hero,
	};
}
