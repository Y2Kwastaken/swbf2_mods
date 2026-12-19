import ConversionNames;
import bf2lib.Army;
import bf2lib.ConquestMission;
import bf2lib.LandMission.Locals;
import bf2lib.StockArmies;
import bf2lib.Types;
import bf2lib.names.*;
import bfxlib.BfxAddon.BfxEra;
import bfxlib.BfxArmies;
import bfxlib.BfxConquest;
import bfxlib.MixedAddon;
import bfxlib.names.*;

/** The land maps of the Conversion Pack in Conquest, with the game's own units and with
	Battlefront Extreme's. The pack's other modes, eras, units and vehicles are left out. **/
class ConversionLite {
	static final addon = new MixedAddon("CVL", {
		title: "Conversion Lite",
		version: "0.3.1",
		copyFrom: [
			"../mods/ConversionPack/app/addon/BF1/data/_LVL_PC",
			"../mods/ConversionPack/app/DATA/_LVL_PC",
		],
	});

	/** In the map list, where other addons' maps are orange, Dark Times II's yellow and picked ones red. **/
	static function colorOf(origin:Origin):Color return switch origin {
		case Battlefront1: {red: 120, green: 220, blue: 130}; // green
		case ConversionPack: {red: 110, green: 190, blue: 255}; // light blue
	}

	static function main() {
		Replacements.apply(addon);
		add({
			id: Alderaan, from: ConversionPack, name: "Alderaan", map: ConversionMaps.alderaan,
			about: "A former haven of peace and prosperity, now caught in the middle of the war. The two sides battle for a small but strategic square in the center of town.",
			cloneWars: {rides: [cis_hover_aat, rep_walk_oneman_atst], twoLegs: 1},
			civilWar: {rides: [all_hover_combatspeeder, imp_walk_atst], twoLegs: 1},
			heroes: {republic: rep_hero_aalya, cis: cis_hero_countdooku, alliance: all_hero_leia, empire: imp_hero_darthvader},
			bfxCloneWars: [BfxArmies.legion327(), BfxArmies.droids({hero: cis_hero_ventress})],
			bfxCivilWar: [BfxArmies.rebels({hero: all_hero_leia}), BfxArmies.empire()],
		});
		add({
			id: NabooPlains, from: Battlefront1, name: "Naboo: Plains", map: ConversionMaps.nabooPlains,
			about: "The lush green fields of Naboo. Gungans are common to this area.",
			cloneWars: {rides: [cis_hover_aat, cis_hover_stap, gun_walk_kaadu, rep_hover_barcspeeder, rep_hover_fightertank], twoLegs: 3},
			civilWar: {rides: [all_hover_combatspeeder, gun_walk_kaadu, imp_hover_speederbike, imp_walk_atst], twoLegs: 7},
			heroes: {republic: rep_hero_obiwan, cis: cis_hero_darthmaul, alliance: all_hero_luke_jedi, empire: imp_hero_bobafett},
			bfxCloneWars: [BfxArmies.legion212ObiWan(), BfxArmies.droids({hero: cis_hero_darthmaul})],
			bfxCivilWar: [BfxArmies.rebels(), BfxArmies.empire({hero: imp_hero_bobafett})],
		});
		add({
			id: KashyyykDocks, from: Battlefront1, name: "Kashyyyk: Docks", map: ConversionMaps.kashyyykDocks,
			about: "One of the many harbors on the Wookiees' home planet.",
			cloneWars: {rides: [cis_hover_aat, cis_hover_stap, cis_walk_spider], fourLegs: 2},
			civilWar: {rides: [imp_walk_atst], twoLegs: 3},
			heroes: {republic: rep_hero_yoda, cis: cis_hero_grievous, alliance: all_hero_chewbacca, empire: imp_hero_darthvader},
			bfxCloneWars: [BfxArmies.droids({hero: cis_hero_grievous, jungle: true}), BfxArmies.legion41Yoda()],
			bfxCivilWar: [BfxArmies.rebels({hero: all_hero_chewbacca}), BfxArmies.empire({jungle: true})],
			cloneWarsAttackers: CIS,
			locals: bfx -> [Natives.wookiees(bfx)],
		});
		add({
			id: KashyyykIslands, from: Battlefront1, name: "Kashyyyk: Islands", map: ConversionMaps.kashyyykIslands,
			about: "A small island in the middle of one of Kashyyyk's seas. A Wookiee village has been built all over it.",
			cloneWars: {rides: [
					cis_fly_droidfighter_sc, cis_fly_tridroidfighter, rep_fly_anakinstarfighter_sc, rep_fly_gunship,
				]},
			civilWar: {rides: [all_fly_xwing_sc, all_fly_ywing_sc, imp_fly_tiebomber_sc, imp_fly_tiefighter_sc]},
			heroes: {republic: rep_hero_yoda, cis: cis_hero_grievous, alliance: all_hero_chewbacca, empire: imp_hero_emperor},
			bfxCloneWars: [BfxArmies.legion41(), BfxArmies.droids({hero: cis_hero_grievous, jungle: true})],
			bfxCivilWar: [BfxArmies.rebels({hero: all_hero_chewbacca}), BfxArmies.empire({hero: imp_hero_emperor, jungle: true})],
			locals: bfx -> [Natives.wookiees(bfx)],
		});
		add({
			id: NabooTheed, from: Battlefront1, name: "Naboo: Theed", map: ConversionMaps.nabooTheed,
			about: "The capital has been overrun. Defend it.",
			cloneWars: {rides: [cis_hover_aat, rep_hover_fightertank]},
			civilWar: {rides: [all_hover_combatspeeder, imp_hover_fightertank]},
			heroes: {republic: rep_hero_obiwan, cis: cis_hero_darthmaul, alliance: all_hero_leia, empire: imp_hero_emperor},
			bfxCloneWars: [BfxArmies.legion501(), BfxArmies.droids({hero: cis_hero_darthmaul})],
			bfxCivilWar: [BfxArmies.rebels({hero: all_hero_leia}), BfxArmies.empire({spy: imp_inf_royalguard, hero: imp_hero_emperor})],
		});
		add({
			id: BespinPlatforms, from: Battlefront1, name: "Bespin: Platforms", map: ConversionMaps.bespinPlatforms,
			about: "A gas mining colony above the planet Bespin. Both sides struggle for control of the Extractor.",
			cloneWars: {rides: [
					cis_fly_droidfighter_sc, cis_fly_greviousfighter, cis_fly_tridroidfighter,
					rep_fly_anakinstarfighter_sc, rep_fly_arc170fighter_sc, rep_fly_gunship, rep_fly_vwing,
				]},
			civilWar: {rides: [
					all_fly_awing, all_fly_xwing_sc, all_fly_ywing_sc, imp_fly_tiebomber_sc, imp_fly_tiefighter_sc,
					imp_fly_tieinterceptor,
				]},
			heroes: {republic: rep_hero_anakin, cis: cis_hero_jangofett, alliance: all_hero_hansolo_tat, empire: imp_hero_bobafett},
			bfxCloneWars: [BfxArmies.marinesKoon(), BfxArmies.droids({hero: cis_hero_jangofett})],
			bfxCivilWar: [BfxArmies.rebels({fleet: true, hero: all_hero_hansolo_tat}), BfxArmies.empire({hero: imp_hero_bobafett})],
		});
		add({
			id: BespinCloudCity, from: Battlefront1, name: "Bespin: Cloud City", map: ConversionMaps.bespinCloudCity,
			about: "A beautiful city floating in the clouds of Bespin. War has reached the City Square.",
			heroes: {republic: rep_hero_macewindu, cis: cis_hero_jangofett, alliance: all_hero_luke_jedi, empire: imp_hero_darthvader},
			bfxCloneWars: [BfxArmies.legion212Windu(), BfxArmies.droids({hero: cis_hero_jangofett})],
			bfxCivilWar: [BfxArmies.rebels(), BfxArmies.empire()],
		});
		add({
			id: ConcordDawn, from: ConversionPack, name: "Concord Dawn", map: ConversionMaps.concordDawn,
			about: "The home planet of bounty hunter Jango Fett, now littered with the casualties of an ongoing battle.",
			cloneWars: {
				rides: [
					cis_fly_droidfighter_sc, cis_hover_aat, cis_hover_stap, cis_walk_spider, rep_fly_arc170fighter_sc,
					rep_hover_barcspeeder, rep_hover_fightertank, rep_walk_atte,
				],
				fourLegs: 2,
				sixLegs: 2,
				at: {
					final hover = [for (i in [2, 3, 4, 5]) {spot: 'com_item_vehicle_spawn$i', republic: Ride.rep_hover_barcspeeder, cis: Ride.cis_hover_stap}];
					final tanks = [for (i in [8, 9]) {spot: 'com_item_vehicle_spawn$i', republic: Ride.rep_hover_fightertank, cis: Ride.cis_hover_aat}];
					final fighters = [for (i in [6, 7, 10, 11]) {spot: 'com_item_vehicle_spawn$i', republic: Ride.rep_fly_arc170fighter_sc, cis: Ride.cis_fly_droidfighter_sc}];
					final walkers = [for (i in ["", "1"]) {spot: 'com_item_vehicle_spawn$i', republic: Ride.rep_walk_atte, cis: Ride.cis_walk_spider}];
					hover.concat(tanks).concat(fighters).concat(walkers);
				},
			},
			civilWar: {
				rides: [
					all_fly_snowspeeder, all_fly_xwing_sc, all_hover_combatspeeder, imp_fly_tiefighter_sc,
					imp_hover_fightertank, imp_walk_atat,
				],
				fourLegs: 2,
			},
			heroes: {republic: null, cis: null, alliance: all_hero_hansolo_tat, empire: imp_hero_bobafett},
			bfxCloneWars: [BfxArmies.shockTroopers(), BfxArmies.droids({hero: cis_hero_jangofett})],
			bfxCivilWar: [BfxArmies.rebels({hero: all_hero_hansolo_tat}), BfxArmies.empire({hero: imp_hero_bobafett})],
		});
		add({
			id: EndarSpire, from: ConversionPack, name: "Endar Spire", map: ConversionMaps.endarSpire,
			about: "A boarding party fights it out with the remaining soldiers on board a battleship of the Republic.",
			heroes: {republic: rep_hero_kiyadimundi, cis: cis_hero_darthmaul, alliance: all_hero_leia, empire: imp_hero_darthvader},
			bfxCloneWars: [BfxArmies.marinesMundi(), BfxArmies.droids({hero: cis_hero_ventress})],
			bfxCivilWar: [BfxArmies.rebels({fleet: true, hero: all_hero_leia}), BfxArmies.empire()],
		});
		add({
			id: GeonosisSpire, from: Battlefront1, name: "Geonosis: Spire", map: ConversionMaps.geonosisSpire,
			about: "The dust covered world of the Geonosians. The large Spire in the center of the battlefield is the key to victory.",
			cloneWars: {rides: [cis_fly_droidfighter_sc, cis_tread_hailfire, cis_walk_spider, rep_fly_gunship, rep_walk_atte], fourLegs: 2, sixLegs: 2},
			civilWar: {
				rides: [
					all_fly_xwing_sc, all_hover_combatspeeder, imp_fly_tiefighter_sc, imp_hover_fightertank,
					imp_walk_atst,
				],
				twoLegs: 2,
				at: [
					{spot: "laat1", alliance: Ride.all_fly_xwing_sc},
					{spot: "laat3", alliance: Ride.all_fly_xwing_sc},
					{spot: "atte1", alliance: Ride.all_hover_combatspeeder},
					{spot: "atte2", alliance: Ride.all_hover_combatspeeder},
					{spot: "geofighter", empire: Ride.imp_fly_tiefighter_sc},
					{spot: "geofighter1", empire: Ride.imp_fly_tiefighter_sc},
					{spot: "cp5spider1", empire: Ride.imp_walk_atst},
					{spot: "cp6spider1", empire: Ride.imp_walk_atst},
					{spot: "cp5hailfire1", empire: Ride.imp_hover_fightertank},
					{spot: "cp5hailfire2", empire: Ride.imp_hover_fightertank},
				],
			},
			heroes: {republic: rep_hero_macewindu, cis: cis_hero_countdooku, alliance: null, empire: null},
			bfxCloneWars: [BfxArmies.episode2(), BfxArmies.droids()],
			bfxCivilWar: [BfxArmies.rebels({hero: all_hero_hansolo_tat}), BfxArmies.empire({hero: imp_hero_bossk})],
			locals: bfx -> [Natives.geonosians(bfx)],
		});
		add({
			id: HaruunKal, from: ConversionPack, name: "Haruun Kal", map: ConversionMaps.haruunKal,
			about: "A mountainous world. The wars have reached one of the many dark jungles of the planet.",
			cloneWars: {
				rides: [
					cis_fly_droidfighter_sc, cis_fly_tridroidfighter, cis_hover_aat, cis_hover_stap, cis_walk_spider,
					rep_fly_anakinstarfighter_sc, rep_fly_arc170fighter_sc, rep_fly_gunship, rep_hover_barcspeeder,
					rep_hover_fightertank, rep_walk_oneman_atst,
				],
				twoLegs: 2,
				fourLegs: 2,
			},
			civilWar: {
				rides: [
					all_fly_awing, all_fly_xwing_sc, all_fly_ywing_sc, all_hover_combatspeeder, imp_fly_tiebomber_sc,
					imp_fly_tiefighter_sc, imp_fly_tieinterceptor, imp_hover_fightertank, imp_hover_speederbike,
					imp_walk_atst,
				],
				twoLegs: 2,
			},
			heroes: {republic: rep_hero_macewindu, cis: cis_hero_grievous, alliance: all_hero_luke_jedi, empire: imp_hero_emperor},
			bfxCloneWars: [BfxArmies.legion212Windu(), BfxArmies.droids({hero: cis_hero_grievous, jungle: true})],
			bfxCivilWar: [BfxArmies.rebels(), BfxArmies.empire({hero: imp_hero_bossk, jungle: true})],
		});
		add({
			id: OrdIbanna, from: ConversionPack, name: "Ord Ibanna", map: ConversionMaps.ordIbanna,
			about: "Most famous for Podracing, this blue gas giant is also the scene of wars over precious tibanna gas.",
			cloneWars: {rides: [cis_fly_droidfighter_sc, cis_fly_greviousfighter, rep_fly_arc170fighter_sc, rep_fly_vwing]},
			civilWar: {rides: [
					all_fly_xwing_sc, all_fly_ywing_sc, imp_fly_tiebomber_sc, imp_fly_tiefighter_sc,
					imp_fly_tieinterceptor,
				]},
			heroes: {republic: rep_hero_anakin, cis: cis_hero_grievous, alliance: all_hero_hansolo_tat, empire: imp_hero_bobafett},
			bfxCloneWars: [BfxArmies.marinesKoon(), BfxArmies.droids({hero: cis_hero_zam})],
			bfxCivilWar: [BfxArmies.empire({hero: imp_hero_ig88}), BfxArmies.rebels({fleet: true, hero: all_hero_hansolo_tat})],
			civilWarAttackers: Empire,
		});
		add({
			id: KaminoTipocaCity, from: Battlefront1, name: "Kamino: Tipoca City", map: ConversionMaps.kaminoTipocaCity,
			about: "The oceanic world that created the Clone Army. Its cities are held up by large poles that extend to the ocean floor.",
			heroes: {republic: rep_hero_obiwan, cis: cis_hero_jangofett, alliance: all_hero_hansolo_tat, empire: imp_hero_bobafett},
			bfxCloneWars: [BfxArmies.legion501(), BfxArmies.droids({hero: cis_hero_jangofett})],
			bfxCivilWar: [BfxArmies.rebels({hero: all_hero_hansolo_tat}), BfxArmies.empire({hero: imp_hero_bobafett})],
		});
		add({
			id: Methlyn, from: ConversionPack, name: "Methlyn", map: ConversionMaps.methlyn,
			about: "A once successful ancient city, now in ruins.",
			heroes: {republic: rep_hero_aalya, cis: cis_hero_countdooku, alliance: all_hero_leia, empire: imp_hero_darthvader},
			bfxCloneWars: [BfxArmies.legion327(), BfxArmies.droids()],
			bfxCivilWar: [BfxArmies.rebels({hero: all_hero_kyle_katarn}), BfxArmies.empire()],
		});
		add({
			id: NabooPrototype, from: ConversionPack, name: "Naboo: Prototype", map: ConversionMaps.nabooPrototype,
			about: "The map used to test Battlefront.",
			cloneWars: {
				rides: [
					cis_fly_greviousfighter, cis_hover_aat, cis_hover_stap, cis_tread_hailfire, rep_fly_vwing,
					rep_hover_barcspeeder, rep_hover_fightertank, rep_walk_oneman_atst,
				],
				twoLegs: 2,
			},
			civilWar: {
				rides: [
					all_fly_xwing_sc, all_hover_combatspeeder, imp_fly_tieinterceptor, imp_hover_fightertank,
					imp_hover_speederbike, imp_walk_atst,
				],
				twoLegs: 2,
			},
			heroes: {republic: rep_hero_anakin, cis: cis_hero_darthmaul, alliance: all_hero_hansolo_tat, empire: imp_hero_bobafett},
			bfxCloneWars: [BfxArmies.legion212Anakin(), BfxArmies.droids({hero: cis_hero_darthmaul})],
			bfxCivilWar: [BfxArmies.rebels({hero: all_hero_hansolo_tat}), BfxArmies.empire({hero: imp_hero_bobafett})],
		});
		add({
			id: Rattatak, from: ConversionPack, name: "Rattatak", map: ConversionMaps.rattatak,
			about: "A gladiatorial arena where bounty hunters and criminals do battle for a well-paying audience.",
			heroes: {republic: rep_hero_kiyadimundi, cis: cis_hero_jangofett, alliance: all_hero_luke_jedi, empire: imp_hero_bobafett},
			bfxCloneWars: [BfxArmies.shockTroopers(), BfxArmies.droids({hero: cis_hero_ventress})],
			bfxCivilWar: [BfxArmies.rebels(), BfxArmies.empire({hero: imp_hero_bossk})],
		});
		add({
			id: RaxusPrime, from: ConversionPack, name: "Raxus Prime", map: ConversionMaps.raxusPrime,
			about: "Crashed ships and twisted metal litter this world. Acid rain is quite common.",
			cloneWars: {
				rides: [
					cis_hover_aat, cis_hover_stap, cis_walk_spider, rep_hover_barcspeeder, rep_hover_fightertank,
					rep_walk_oneman_atst,
				],
				twoLegs: 4,
				fourLegs: 4,
			},
			civilWar: {rides: [all_hover_combatspeeder, imp_hover_fightertank, imp_hover_speederbike, imp_walk_atst], twoLegs: 4},
			heroes: {republic: rep_hero_anakin, cis: cis_hero_countdooku, alliance: all_hero_chewbacca, empire: imp_hero_darthvader},
			bfxCloneWars: [BfxArmies.legion212Anakin(), BfxArmies.droids({spy: cis_inf_recon_alt, hero: cis_hero_ventress})],
			bfxCivilWar: [BfxArmies.rebels({hero: all_hero_kyle_katarn}), BfxArmies.empire({spy: imp_inf_recon_alt, hero: imp_hero_marek})],
		});
		add({
			id: RhenVarHarbor, from: Battlefront1, name: "Rhen Var: Harbor", map: ConversionMaps.rhenVarHarbor,
			about: "A small city unearthed from the ice sheets.",
			cloneWars: {rides: [cis_hover_aat, rep_hover_fightertank, rep_walk_atte], sixLegs: 1},
			civilWar: {rides: [all_hover_combatspeeder, imp_hover_fightertank, imp_walk_atat], fourLegs: 1},
			heroes: {republic: rep_hero_kiyadimundi, cis: cis_hero_countdooku, alliance: all_hero_luke_jedi, empire: imp_hero_darthvader},
			bfxCloneWars: [BfxArmies.marinesMundi(), BfxArmies.droids()],
			bfxCivilWar: [BfxArmies.rebelsSnow(), BfxArmies.empireSnow()],
		});
		add({
			id: RhenVarCitadel, from: Battlefront1, name: "Rhen Var: Citadel", map: ConversionMaps.rhenVarCitadel,
			about: "An abandoned Jedi Temple on the ice planet of Rhen Var.",
			heroes: {republic: rep_hero_kiyadimundi, cis: cis_hero_jangofett, alliance: all_hero_hansolo_tat, empire: imp_hero_bobafett},
			bfxCloneWars: [BfxArmies.marinesMundi(), BfxArmies.droids({hero: cis_hero_jangofett})],
			bfxCivilWar: [BfxArmies.rebelsSnow(), BfxArmies.empireSnow()],
		});
		add({
			id: TatooineDuneSea, from: Battlefront1, name: "Tatooine: Dune Sea", map: ConversionMaps.tatooineDuneSea,
			about: "The sandy plains of Tatooine. The Lars homestead is near the fray.",
			cloneWars: {
				rides: [
					cis_fly_droidfighter_sc, cis_hover_aat, cis_hover_stap, rep_fly_anakinstarfighter_sc, rep_fly_vwing,
					rep_hover_barcspeeder, rep_hover_fightertank, rep_walk_oneman_atst,
				],
				twoLegs: 1,
			},
			civilWar: {
				rides: [
					all_fly_xwing_sc, all_hover_combatspeeder, imp_fly_tiefighter_sc, imp_hover_speederbike,
					imp_walk_atst,
				],
				twoLegs: 5,
			},
			heroes: {republic: rep_hero_obiwan, cis: cis_hero_darthmaul, alliance: all_hero_luke_jedi, empire: imp_hero_bobafett},
			bfxCloneWars: [BfxArmies.legion212ObiWan(), BfxArmies.droids({hero: cis_hero_darthmaul})],
			bfxCivilWar: [BfxArmies.rebels({hero: all_hero_hansolo_tat}), BfxArmies.empire({hero: imp_hero_bobafett})],
			locals: _ -> [Natives.tuskens(), Natives.jawas()],
		});
		add({
			id: YavinArena, from: Battlefront1, name: "Yavin 4: Arena", map: ConversionMaps.yavinArena,
			about: "Mystery shrouds this Sith Temple, especially its intended use.",
			cloneWars: {rides: [cis_hover_aat, rep_hover_fightertank]},
			civilWar: {rides: [all_hover_combatspeeder, imp_hover_fightertank]},
			heroes: {republic: rep_hero_yoda, cis: cis_hero_countdooku, alliance: all_hero_luke_jedi, empire: imp_hero_emperor},
			bfxCloneWars: [BfxArmies.legion41Yoda(), BfxArmies.droids({hero: cis_hero_ventress, jungle: true})],
			bfxCivilWar: [BfxArmies.rebels({hero: all_hero_kyle_katarn}), BfxArmies.empire({hero: imp_hero_emperor, jungle: true})],
		});
	}

	/** A map in all its eras. No stock era where the pack had none, which is where a hero is missing. **/
	static function add(e:Entry):Void {
		final inMenu = addon.addMap(e.id, e.name, e.about).color(colorOf(e.from));
		final map = e.map;
		final h = e.heroes;
		if (h.republic != null) {
			final sides = [StockArmies.republic(h.republic), StockArmies.cis(h.cis)];
			if (e.cloneWarsAttackers == CIS) sides.reverse();
			inMenu.mission(CloneWars, Conquest, equip(new ConquestMission(map, sides[0], sides[1]), e, e.cloneWars, false));
		}
		if (h.alliance != null) {
			final sides = [StockArmies.alliance(h.alliance), StockArmies.empire(h.empire)];
			if (e.civilWarAttackers == Empire) sides.reverse();
			inMenu.mission(CivilWar, Conquest, equip(new ConquestMission(map, sides[0], sides[1]), e, e.civilWar, false));
		}
		inMenu.mission(BfxEra.BfxCloneWars, Conquest, equip(new BfxConquest(map, e.bfxCloneWars[0], e.bfxCloneWars[1]), e, e.cloneWars, true));
		inMenu.mission(BfxEra.BfxCivilWar, Conquest, equip(new BfxConquest(map, e.bfxCivilWar[0], e.bfxCivilWar[1]), e, e.civilWar, true));
	}

	static function equip(mission:ConquestMission, e:Entry, garage:Null<Rides.Garage>, bfx:Bool):ConquestMission {
		if (e.locals != null) for (people in e.locals(bfx)) mission.locals(people);
		if (garage != null) Rides.equip(mission, garage, bfx);
		return mission;
	}
}

private enum Origin {
	/** Maps of the first Battlefront (2004). **/
	Battlefront1;

	/** Maps the Conversion Pack's team made or finished. **/
	ConversionPack;
}

private typedef Entry = {
	var id:MapId;
	var from:Origin;
	var name:String;
	var about:String;
	var map:ConquestMap;

	/** What drives and flies here, in the stock era and BFX's alike. **/
	var ?cloneWars:Rides.Garage;

	var ?civilWar:Rides.Garage;

	/** For the stock eras. Null: the pack has no such era here. **/
	var heroes:{republic:Null<Rep>, cis:Null<Cis>, alliance:Null<All>, empire:Null<Imp>};

	/** First the attackers, then the defenders. **/
	var bfxCloneWars:Array<Army>;

	var bfxCivilWar:Array<Army>;

	/** The Republic and the Alliance if left out. **/
	var ?cloneWarsAttackers:Faction;

	var ?civilWarAttackers:Faction;
	var ?locals:(bfx:Bool) -> Array<Locals>;
}
