package bfxlib;

import bf2lib.Army;
import bf2lib.Types;
import bfxlib.names.*;

/** The four classes that change with a clone regiment. **/
private typedef Line = {
	var soldier:UnitClass;
	var assault:UnitClass;
	var engineer:UnitClass;
	var officer:UnitClass;
}

private typedef Clones = {
	var line:Line;
	var load:() -> Void;
	var sniper:UnitClass;
	var ?special:UnitClass;
	var spy:BfxRep;
	var elite:UnitClass;
	var commander:UnitClass;
	var hero:UnitClass;
}

typedef DroidOptions = {
	/** Count Dooku if left out. **/
	var ?hero:BfxCis;

	/** Droideka if left out. **/
	var ?special:BfxCis;

	var ?sniper:BfxCis;
	var ?spy:BfxCis;

	/** MagnaGuard if left out. **/
	var ?elite:BfxCis;

	/** More rows after the commander (1 to 2 bots each), for a tenth class on the spawn screen. **/
	var ?more:Array<BfxCis>;

	/** BFX's skin for Kashyyyk: red shoulders for the Battle, Assault and Assassin Droid. **/
	var ?jungle:Bool;

	/** The colors of BFX CIS Plus, for all battle droids. Where it is not installed the droids look as BFX has them (with `jungle` too,
		if that is given). **/
	var ?paint:CisPlus.DroidPaint;

	/** The BX Commando Droid in the place of the Shadow Droid, if BFX CIS Plus is installed (`bfxlib.CisPlus`). Where it is not, the
		Shadow Droid stays. Leave `spy` out. **/
	var ?bxCommando:Bool;

	/** The BX Captain in the place of the MagnaGuard, if BFX CIS Plus is installed. Leave `elite` out. **/
	var ?bxCaptain:Bool;
}

typedef RebelOptions = {
	/** Luke Skywalker if left out. **/
	var ?hero:BfxAll;

	var ?spy:BfxAll;
	var ?elite:BfxAll;
	var ?commander:BfxAll;

	/** Soldiers and snipers in fleet uniform. **/
	var ?fleet:Bool;
}

typedef EmpireOptions = {
	/** Darth Vader if left out. **/
	var ?hero:BfxImp;

	var ?spy:BfxImp;
	var ?commander:BfxImp;
	var ?soldier:BfxImp;
	var ?engineer:BfxImp;

	/** Storm commandos in jungle colors. **/
	var ?jungle:Bool;
}

/** Ready armies, each copied from one of BFX 2.2's own missions. Some clone regiments are
	units of their own, others are repaints of the Episode III clones. **/
class BfxArmies {
	/** 501st Legion with Cin Drallig **/
	public static function legion501():Army return clones({
		line: episode3,
		load: () -> {
			loadEpisode3([rep_inf_ep3_sniper, rep_inf_assassin, rep_inf_ep3_commander, rep_hero_drallig]);
			BfxSides.clones501.load([], [
				rep_inf_501_rifleman, rep_inf_501_rocketeer, rep_inf_501_engineer, rep_inf_501_sniper,
				rep_inf_501_officer, rep_inf_501_jettrooper, rep_inf_501_commander,
			]);
		},
		sniper: BfxRep.rep_inf_ep3_sniper,
		spy: rep_inf_assassin,
		elite: BfxRep.rep_inf_commando,
		commander: BfxRep.rep_inf_ep3_commander,
		hero: BfxRep.rep_hero_drallig,
	});

	/** Shock troopers with Anakin **/
	public static function shockTroopers():Army return clones({
		line: episode3,
		load: () -> {
			loadEpisode3([rep_inf_ep3_sniper, rep_inf_ep3_recon, rep_inf_ep3_commander, rep_hero_anakin]);
			BfxSides.shk.load([rep_inf_commando_alt], [
				rep_inf_shk_rifleman, rep_inf_shk_rocketeer, rep_inf_shk_engineer, rep_inf_shk_sniper,
				rep_inf_shk_officer, rep_inf_shk_jettrooper, rep_inf_shk_commander,
			]);
		},
		sniper: BfxRep.rep_inf_ep3_sniper,
		spy: rep_inf_ep3_recon,
		elite: BfxShk.rep_inf_commando_alt,
		commander: BfxRep.rep_inf_ep3_commander,
		hero: BfxRep.rep_hero_anakin,
	});

	/** 41st Elite Corps with Luminara Unduli **/
	public static function legion41():Army return clones({
		line: elite41st,
		load: () -> {
			loadEpisode3([rep_inf_ep2_sniper, rep_inf_barc, rep_inf_ep2_commander, rep_hero_luminara]);
			load41st();
			BfxSides.shk.load([rep_inf_commando_alt]);
		},
		sniper: BfxJungle.rep_inf_41e_sniper,
		spy: rep_inf_barc,
		elite: BfxShk.rep_inf_commando_alt,
		commander: BfxJungle.rep_inf_41e_commander,
		hero: BfxRep.rep_hero_luminara,
	});

	/** 41st Elite Corps with Yoda **/
	public static function legion41Yoda():Army return clones({
		line: elite41st,
		load: () -> {
			loadEpisode3([rep_inf_ep2_sniper, rep_inf_barc, rep_inf_ep2_commander, rep_hero_yoda]);
			load41st();
		},
		sniper: BfxJungle.rep_inf_41e_sniper,
		spy: rep_inf_barc,
		elite: BfxRep.rep_inf_commando,
		commander: BfxJungle.rep_inf_41e_commander,
		hero: BfxRep.rep_hero_yoda,
	});

	/** 212th with Episode II Anakin **/
	public static function legion212Anakin():Army return clones({
		line: episode3,
		load: () -> {
			loadEpisode3([rep_inf_ep2_sniper, rep_inf_covert_ops, rep_inf_ep2_commander, rep_hero_anakin]);
			load212th([rep_hero_ep2_anakin]);
			BfxSides.shk.load([rep_inf_commando_alt]);
		},
		sniper: Bfx212.rep_inf_212_sniper,
		spy: rep_inf_covert_ops,
		elite: BfxShk.rep_inf_commando_alt,
		commander: Bfx212.rep_inf_212_commander,
		hero: Bfx212.rep_hero_ep2_anakin,
	});

	/** 212th with Mace Windu **/
	public static function legion212Windu():Army return clones({
		line: episode3,
		load: () -> {
			loadEpisode3([rep_inf_ep2_sniper, rep_inf_ep3_recon, rep_inf_ep2_commander, rep_hero_macewindu]);
			load212th([]);
			BfxSides.shk.load([rep_inf_commando_alt]);
		},
		sniper: Bfx212.rep_inf_212_sniper,
		spy: rep_inf_ep3_recon,
		elite: BfxShk.rep_inf_commando_alt,
		commander: Bfx212.rep_inf_212_commander,
		hero: BfxRep.rep_hero_macewindu,
	});

	/** 212th with Obi-Wan **/
	public static function legion212ObiWan():Army return clones({
		line: episode3,
		load: () -> {
			loadEpisode3([rep_inf_ep2_sniper, rep_inf_ep3_recon, rep_inf_ep2_commander, rep_hero_obiwan]);
			load212th([]);
		},
		sniper: Bfx212.rep_inf_212_sniper,
		spy: rep_inf_ep3_recon,
		elite: BfxRep.rep_inf_commando,
		commander: Bfx212.rep_inf_212_commander,
		hero: BfxRep.rep_hero_obiwan,
	});

	/** 327th Star Corps with Aayla Secura **/
	public static function legion327():Army return clones({
		line: {
			soldier: Bfx327.rep_inf_327_rifleman,
			assault: Bfx327.rep_inf_327_rocketeer,
			engineer: BfxRep.rep_inf_ep3_engineer,
			officer: Bfx327.rep_inf_327_officer,
		},
		load: () -> {
			loadEpisode3([rep_inf_ep3_sniper, rep_inf_barc, rep_inf_ep3_commander, rep_hero_aalya]);
			BfxSides.clones327.load([rep_inf_327_rifleman, rep_inf_327_rocketeer, rep_inf_327_sniper, rep_inf_327_officer],
				[rep_inf_327_engineer, rep_inf_327_jettrooper, rep_inf_327_commander]);
			BfxSides.jungle.load([], [rep_inf_41e_barc]);
		},
		sniper: Bfx327.rep_inf_327_sniper,
		spy: rep_inf_barc,
		elite: BfxRep.rep_inf_commando,
		commander: BfxRep.rep_inf_ep3_commander,
		hero: BfxRep.rep_hero_aalya,
	});

	/** Galactic Marines with Ki-Adi-Mundi **/
	public static function marinesMundi():Army return clones({
		line: marines,
		load: () -> {
			loadEpisode3([rep_inf_ep3_sniper, rep_inf_barc, rep_inf_ep2_commander, rep_hero_kiyadimundi]);
			loadMarines();
		},
		sniper: BfxRep.rep_inf_ep3_sniper,
		spy: rep_inf_barc,
		elite: BfxRep.rep_inf_commando,
		commander: BfxSnow.rep_inf_mar_commander,
		hero: BfxRep.rep_hero_kiyadimundi,
	});

	/** Galactic Marines with Plo Koon **/
	public static function marinesKoon():Army return clones({
		line: marines,
		load: () -> {
			loadEpisode3([rep_inf_ep3_sniper, rep_inf_assassin, rep_inf_ep2_commander, rep_hero_plokoon]);
			loadMarines();
		},
		sniper: BfxRep.rep_inf_ep3_sniper,
		spy: rep_inf_assassin,
		elite: BfxRep.rep_inf_commando,
		commander: BfxSnow.rep_inf_mar_commander,
		hero: BfxRep.rep_hero_plokoon,
	});

	/** Episode II clones with Shaak Ti **/
	public static function episode2():Army return clones({
		line: {
			soldier: BfxRep.rep_inf_ep2_rifleman,
			assault: BfxRep.rep_inf_ep2_rocketeer,
			engineer: BfxRep.rep_inf_ep2_engineer,
			officer: BfxRep.rep_inf_ep2_officer,
		},
		load: () -> BfxSides.rep.load([
			rep_inf_ep2_rifleman, rep_inf_ep2_rocketeer, rep_inf_ep2_engineer, rep_inf_ep2_sniper, rep_inf_ep2_officer,
			rep_inf_ep2_jettrooper, rep_inf_ep2_recon, rep_inf_commando, rep_inf_ep2_commander, rep_hero_shaakti,
		]),
		sniper: BfxRep.rep_inf_ep2_sniper,
		special: BfxRep.rep_inf_ep2_jettrooper,
		spy: rep_inf_ep2_recon,
		elite: BfxRep.rep_inf_commando,
		commander: BfxRep.rep_inf_ep2_commander,
		hero: BfxRep.rep_hero_shaakti,
	});

	/** CIS droids: `BfxArmies.droids()` or `BfxArmies.droids({hero: cis_hero_grievous})`. **/
	public static function droids(?options:DroidOptions):Army {
		final o = options ?? {};
		final hero = o.hero ?? cis_hero_countdooku;
		final special = o.special ?? cis_inf_droideka;
		final sniper = o.sniper ?? cis_inf_sniper;
		final spy:BfxCis = o.spy ?? cis_inf_recon;
		final elite:BfxCis = o.elite ?? cis_inf_magnaguard;
		final more:Array<BfxCis> = o.more ?? [];
		// BFX CIS Plus's droids are only there when it is: asked here, in the match, and not on the disk
		final plus = CisPlus.installed();
		final commando = plus && o.bxCommando == true;
		final captain = plus && o.bxCaptain == true;
		final bx = commando || captain;
		if ((o.bxCommando == true && o.spy != null) || (o.bxCaptain == true && o.elite != null))
			throw "droids: give bxCommando or spy, bxCaptain or elite, not both";
		return {
			faction: CIS,
			load: () -> {
				// (the MagnaGuard has to be read for the BX droids: their guns are its guns)
				final units:Array<BfxCis> = [
					cis_inf_rifleman, cis_inf_rocketeer, cis_inf_engineer, cis_inf_officer, cis_inf_commander,
					sniper, special, hero,
				];
				if (!commando) units.push(spy);
				if (!captain) units.push(elite);
				if (bx && !units.contains(cis_inf_magnaguard)) units.push(cis_inf_magnaguard);
				BfxSides.cis.load(units.concat(more));
				if (bx) CisPlus.read();
				if (o.jungle) BfxSides.jungle.load([], [cis_inf_kas_rifleman, cis_inf_kas_rocketeer, cis_inf_kas_sniper]);
				if (o.paint == Geonosis) BfxSides.desert.load([], [cis_inf_geo_rifleman, cis_inf_geo_rocketeer, cis_inf_geo_sniper]);
				if (o.paint != null) CisPlus.paint(o.paint);
			},
			soldier: BfxCis.cis_inf_rifleman,
			assault: BfxCis.cis_inf_rocketeer,
			engineer: BfxCis.cis_inf_engineer,
			sniper: sniper,
			officer: BfxCis.cis_inf_officer,
			special: special,
			extra: elites(commando ? CisPlus.commando() : spy, captain ? CisPlus.captain() : elite, BfxCis.cis_inf_commander)
				.concat([for (m in more) Army.slot(m, 1, 2)]),
			hero: hero,
		};
	}

	public static function rebels(?options:RebelOptions):Army {
		final o = options ?? {};
		final hero = o.hero ?? all_hero_luke_jedi;
		final spy = o.spy ?? all_inf_recon;
		final elite = o.elite ?? all_inf_commando;
		final commander = o.commander ?? all_inf_commander;
		final fleet = o.fleet ?? false;
		return {
			faction: Alliance,
			load: () -> {
				BfxSides.all.load([
					all_inf_rifleman, all_inf_rocketeer, all_inf_engineer, all_inf_sniper, all_inf_officer, all_inf_mercenary,
					spy, elite, commander, hero,
				]);
				if (fleet) BfxSides.fleet.load([all_inf_rifleman_fleet, all_inf_sniper_fleet]);
			},
			soldier: fleet ? BfxFleet.all_inf_rifleman_fleet : BfxAll.all_inf_rifleman,
			assault: BfxAll.all_inf_rocketeer,
			engineer: BfxAll.all_inf_engineer,
			sniper: fleet ? BfxFleet.all_inf_sniper_fleet : BfxAll.all_inf_sniper,
			officer: BfxAll.all_inf_officer,
			special: BfxAll.all_inf_mercenary,
			extra: elites(spy, elite, commander),
			hero: hero,
		};
	}

	public static function empire(?options:EmpireOptions):Army {
		final o = options ?? {};
		final hero = o.hero ?? imp_hero_darthvader;
		final spy = o.spy ?? imp_inf_recon;
		final commander = o.commander ?? imp_inf_commander;
		final soldier = o.soldier ?? imp_inf_rifleman;
		final engineer = o.engineer ?? imp_inf_engineer;
		return {
			faction: Empire,
			load: () -> {
				BfxSides.imp.load([
					imp_inf_rocketeer, imp_inf_sniper, imp_inf_officer, imp_inf_dark_trooper, imp_inf_commando,
					soldier, engineer, spy, commander, hero,
				]);
				if (o.jungle) BfxSides.jungle.load([imp_inf_commando_jungle]);
			},
			soldier: soldier,
			assault: BfxImp.imp_inf_rocketeer,
			engineer: engineer,
			sniper: BfxImp.imp_inf_sniper,
			officer: BfxImp.imp_inf_officer,
			special: BfxImp.imp_inf_dark_trooper,
			extra: elites(spy, o.jungle ? BfxJungle.imp_inf_commando_jungle : BfxImp.imp_inf_commando, commander),
			hero: hero,
		};
	}

	/** Hoth **/
	public static function rebelsSnow():Army return {
		faction: Alliance,
		load: () -> {
			BfxSides.all.load([
				all_inf_rifleman, all_inf_rocketeer, all_inf_engineer, all_inf_sniper, all_inf_officer, all_inf_mercenary,
				all_inf_recon, all_inf_wookiee, all_inf_commander_alt, all_hero_luke_pilot,
			]);
			BfxSides.snow.load([all_inf_rifleman_snow, all_inf_rocketeer_snow, all_inf_sniper_snow, all_inf_officer_snow],
				[all_inf_recon_snow, all_inf_mercenary_snow, all_inf_wookiee_snow]);
		},
		soldier: BfxSnow.all_inf_rifleman_snow,
		assault: BfxSnow.all_inf_rocketeer_snow,
		engineer: BfxAll.all_inf_engineer,
		sniper: BfxSnow.all_inf_sniper_snow,
		officer: BfxSnow.all_inf_officer_snow,
		special: BfxAll.all_inf_mercenary,
		extra: elites(BfxAll.all_inf_recon, BfxAll.all_inf_wookiee, BfxAll.all_inf_commander_alt),
		hero: BfxAll.all_hero_luke_pilot,
	};

	/** Hoth **/
	public static function empireSnow():Army return {
		faction: Empire,
		load: () -> {
			BfxSides.imp.load([
				imp_inf_dark_trooper, imp_inf_rifleman, imp_inf_rocketeer, imp_inf_sniper, imp_inf_pilot, imp_inf_officer, imp_inf_recon,
				imp_inf_commando, imp_inf_commander_alt, imp_hero_darthvader,
			]);
			// (after the units above, which these are made from: so never the other way around)
			BfxSides.snow.load([
				imp_inf_rifleman_snow, imp_inf_rocketeer_snow, imp_inf_sniper_snow, imp_inf_engineer_snow, imp_inf_officer_snow,
				imp_inf_recon_snow, imp_inf_commando_snow,
			]);
		},
		soldier: BfxSnow.imp_inf_rifleman_snow,
		assault: BfxSnow.imp_inf_rocketeer_snow,
		engineer: BfxSnow.imp_inf_engineer_snow,
		sniper: BfxSnow.imp_inf_sniper_snow,
		officer: BfxSnow.imp_inf_officer_snow,
		special: BfxImp.imp_inf_dark_trooper,
		extra: elites(BfxSnow.imp_inf_recon_snow, BfxSnow.imp_inf_commando_snow, BfxImp.imp_inf_commander_alt),
		hero: BfxImp.imp_hero_darthvader,
	};

	/** The three classes BFX adds to every army, with BFX's numbers. **/
	public static function elites(spy:UnitClass, elite:UnitClass, commander:UnitClass):Array<Slot>
		return [Army.slot(spy, 1, 2), Army.slot(elite, 1, 2), Army.slot(commander, 0, 1)];

	static final episode3:Line = {
		soldier: BfxRep.rep_inf_ep3_rifleman,
		assault: BfxRep.rep_inf_ep3_rocketeer,
		engineer: BfxRep.rep_inf_ep3_engineer,
		officer: BfxRep.rep_inf_ep3_officer,
	};

	static final elite41st:Line = {
		soldier: BfxJungle.rep_inf_41e_rifleman,
		assault: BfxJungle.rep_inf_41e_rocketeer,
		engineer: BfxJungle.rep_inf_41e_engineer,
		officer: BfxJungle.rep_inf_41e_officer,
	};

	static final marines:Line = {
		soldier: BfxSnow.rep_inf_mar_rifleman,
		assault: BfxSnow.rep_inf_mar_rocketeer,
		engineer: BfxSnow.rep_inf_mar_engineer,
		officer: BfxSnow.rep_inf_mar_officer,
	};

	static function loadEpisode3(more:Array<BfxRep>) {
		final base:Array<BfxRep> = [
			rep_inf_ep3_rifleman, rep_inf_ep3_rocketeer, rep_inf_ep3_engineer, rep_inf_ep3_officer, rep_inf_ep3_jettrooper,
			rep_inf_commando,
		];
		BfxSides.rep.load(base.concat(more));
	}

	static function load41st()
		BfxSides.jungle.load([
			rep_inf_41e_rifleman, rep_inf_41e_rocketeer, rep_inf_41e_engineer, rep_inf_41e_sniper, rep_inf_41e_officer,
			rep_inf_41e_commander,
		], [rep_inf_41e_jettrooper, rep_inf_41e_barc]);

	static function load212th(more:Array<Bfx212>) {
		final base:Array<Bfx212> = [rep_inf_212_sniper, rep_inf_212_commander];
		BfxSides.clones212.load(base.concat(more), [
			rep_inf_212_rifleman, rep_inf_212_rocketeer, rep_inf_212_engineer, rep_inf_212_officer, rep_inf_212_jettrooper,
		]);
	}

	static function loadMarines()
		BfxSides.snow.load([rep_inf_mar_rifleman, rep_inf_mar_rocketeer, rep_inf_mar_engineer, rep_inf_mar_officer, rep_inf_mar_commander],
			[rep_inf_mar_sniper, rep_inf_mar_jettrooper]);

	static function clones(c:Clones):Army return {
		faction: Republic,
		load: c.load,
		soldier: c.line.soldier,
		assault: c.line.assault,
		engineer: c.line.engineer,
		officer: c.line.officer,
		sniper: c.sniper,
		special: c.special ?? (BfxRep.rep_inf_ep3_jettrooper : UnitClass),
		extra: elites(c.spy, c.elite, c.commander),
		hero: c.hero,
	};
}
