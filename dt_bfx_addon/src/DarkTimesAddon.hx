import bf2lib.ModInfo;
import bf2lib.Types.Color;
import DarkTimesNames;
import bfxlib.BfxAddon;
import bfxlib.BfxArmies;
import bfxlib.BfxConquest;
import bfxlib.names.*;

/** The addon's maps: on each, first the attackers and then the defenders. **/
class DarkTimesAddon {
	static function main() {
		final addon = new BfxAddon(AddonId.BfxForDarkTimes, {
			title: "BFX for Dark Times",
			version: ModInfo.version(),
			needs: [AddonId.DarkTimes],
		});

		addon.extendMap(MapId.Sullust).mission(BfxCloneWars, Conquest,
			new BfxConquest(Maps.sullust, BfxArmies.shockTroopers(),
				BfxArmies.droids({
					bxCommando: true,
					sniper: cis_inf_nem_sniper,
					hero: cis_hero_darthmaul,
					jungle: true,
					paint: Volcanic
				}))).mission(BfxCivilWar, Conquest,
			new BfxConquest(Maps.sullust, BfxArmies.empire({spy: imp_inf_royalguard, hero: imp_hero_emperor}), BfxArmies.rebels({hero: all_hero_ferus_olin})));

		addon.extendMap(MapId.Taris)
			.mission(BfxCloneWars, Conquest,
				new BfxConquest(Maps.taris, BfxArmies.legion41(), BfxArmies.droids({special: cis_inf_airdroid, spy: cis_inf_recon_alt, hero: cis_hero_zam})))
			.mission(BfxCivilWar, Conquest,
				new BfxConquest(Maps.taris, BfxArmies.empire({soldier: imp_inf_rifleman_alt, hero: imp_hero_bossk, jungle: true}),
					BfxArmies.rebels({spy: all_inf_recon_twilek, elite: all_inf_wookiee, hero: all_hero_obiwan})));

		addon.extendMap(MapId.Korriban).mission(BfxCloneWars, Conquest,
			new BfxConquest(Maps.korriban, BfxArmies.legion501(),
				BfxArmies.droids({
					jungle: true
				}))).mission(BfxCivilWar, Conquest,
			new BfxConquest(Maps.korriban, BfxArmies.empire({soldier: imp_inf_rifleman_alt, commander: imp_inf_commander_alt}), BfxArmies.rebels()));

		addon.extendMap(MapId.Kashyyyk).mission(BfxCloneWars, Conquest,
			new BfxConquest(Maps.kashyyyk, BfxArmies.legion41Yoda(),
				BfxArmies.droids({
					special: cis_inf_airdroid,
					hero: cis_hero_grievous,
					jungle: true,
					paint: Jungle
				}))).mission(BfxCivilWar, Conquest,
			new BfxConquest(Maps.kashyyyk, BfxArmies.empire({soldier: imp_inf_rifleman_alt, hero: imp_hero_bossk, jungle: true}),
				BfxArmies.rebels({spy: all_inf_recon_twilek, hero: all_hero_chewbacca})));

		addon.extendMap(MapId.RaxusPrime).mission(BfxCloneWars, Conquest,
			new BfxConquest(Maps.raxusPrime, BfxArmies.legion212Anakin(),
				BfxArmies.droids({
					spy: cis_inf_recon_alt,
					hero: cis_hero_darthmaul
				}))).mission(BfxCivilWar, Conquest,
			new BfxConquest(Maps.raxusPrime, BfxArmies.empire({spy: imp_inf_recon_alt, hero: imp_hero_ig88}), BfxArmies.rebels({hero: all_hero_kyle_katarn})));

		addon.extendMap(MapId.Imdaar)
			.mission(BfxCloneWars, Conquest,
				new BfxConquest(Maps.imdaar, BfxArmies.legion327(), BfxArmies.droids({special: cis_inf_airdroid, hero: cis_hero_ventress})))
			.mission(BfxCivilWar, Conquest,
				new BfxConquest(Maps.imdaar, BfxArmies.empire({commander: imp_inf_commander_alt, hero: imp_hero_marek}), BfxArmies.rebels({
					fleet: true,
					elite: all_inf_wookiee,
					commander: all_inf_commander_alt,
					hero: all_hero_leia
				})));

		addon.extendMap(MapId.Fest)
			.mission(BfxCloneWars, Conquest,
				new BfxConquest(Maps.fest, BfxArmies.marinesMundi(), BfxArmies.droids({jungle: true, paint: Snow})).vehicles(() -> {
					BfxSides.rep.load([rep_hover_fightertank]);
					BfxSides.cis.load([cis_tread_snailtank]);
				},
					5, 1)
					.vehicleAt(FestSpot.BothTeams, Republic, BfxRep.rep_hover_fightertank)
					.vehicleAt(FestSpot.BothTeams, CIS, BfxCis.cis_tread_snailtank)
					.vehicleAt(FestSpot.Attackers1, Republic, BfxRep.rep_hover_fightertank)
					.vehicleAt(FestSpot.Attackers2, Republic, BfxRep.rep_hover_fightertank)
					.vehicleAt(FestSpot.Defenders, CIS, BfxCis.cis_tread_snailtank))
			.mission(BfxCivilWar, Conquest,
				new BfxConquest(Maps.fest, BfxArmies.empireSnow(),
					BfxArmies.rebelsSnow()).vehicles(() -> Maps.darkTimes.readUnits(VehicleFile.Fest, [Vehicle.AtPt, Vehicle.T1bTank]), 5, 1));

		addon.extendMap(MapId.NarShaddaa).mission(BfxCloneWars, Conquest,
			new BfxConquest(Maps.narShaddaa, BfxArmies.legion212Windu(),
				BfxArmies.droids({
					bxCommando: true, bxCaptain: true,
					hero: cis_hero_darthmaul
				}))).mission(BfxCivilWar, Conquest,
			new BfxConquest(Maps.narShaddaa, BfxArmies.empire({soldier: imp_inf_rifleman_alt, hero: imp_hero_bobafett}),
				BfxArmies.rebels({spy: all_inf_recon_twilek, elite: all_inf_wookiee, hero: all_hero_hansolo_tat})));

		addon.extendMap(MapId.Tibrin).mission(BfxCloneWars, Conquest,
			new BfxConquest(Maps.tibrin, BfxArmies.legion212ObiWan(),
				BfxArmies.droids({
					special: cis_inf_airdroid,
					hero: cis_hero_grievous,
					jungle: true,
					paint: Jungle
				}))).mission(BfxCivilWar, Conquest,
			new BfxConquest(Maps.tibrin, BfxArmies.empire({commander: imp_inf_commander_alt, jungle: true}),
				BfxArmies.rebels({elite: all_inf_wookiee, hero: all_hero_hansolo_tat})));

		addon.extendMap(MapId.Balmorra).mission(BfxCloneWars, Conquest,
			new BfxConquest(Maps.balmorra, BfxArmies.marinesKoon(),
				BfxArmies.droids({
					bxCaptain: true,
					special: cis_inf_airdroid,
					hero: cis_hero_darthmaul,
					jungle: true
				}))).mission(BfxCivilWar, Conquest,
			new BfxConquest(Maps.balmorra, BfxArmies.empire({engineer: imp_inf_engineer_alt, spy: imp_inf_recon_alt}),
				BfxArmies.rebels({fleet: true, spy: all_inf_recon_twilek, hero: all_hero_leia})).vehicles(() -> {
					Maps.darkTimes.readUnits(VehicleFile.TieHauler, [Vehicle.TieHauler]);
					Maps.darkTimes.readUnits(VehicleFile.AtSt, [Vehicle.AtSt]);
				}, 2));

		addon.extendMap(MapId.Dantooine)
			.mission(BfxCloneWars, Conquest, new BfxConquest(Maps.dantooine, BfxArmies.episode2(), BfxArmies.droids()))
			.mission(BfxCivilWar, Conquest, new BfxConquest(Maps.dantooine, BfxArmies.empire({
				soldier: imp_inf_rifleman_alt,
				commander: imp_inf_commander_alt
			}), BfxArmies.rebels()));

		addon.extendMap(MapId.MonCalamari).mission(BfxCloneWars, Conquest,
			new BfxConquest(Maps.monCalamari, BfxArmies.marinesKoon(),
				BfxArmies.droids({
					bxCommando: true,
					special: cis_inf_airdroid,
					hero: cis_hero_darthmaul,
					jungle: true,
					paint: Snow
				}))).mission(BfxCivilWar, Conquest, new BfxConquest(Maps.monCalamari, BfxArmies.empireSnow(), BfxArmies.rebelsSnow()));

		addon.extendMap(MapId.Corellia).mission(BfxCloneWars, Conquest,
			new BfxConquest(Maps.corellia, BfxArmies.legion501(),
				BfxArmies.droids({
					bxCommando: true,
					jungle: true
				}))).mission(BfxCivilWar, Conquest,
			new BfxConquest(Maps.corellia, BfxArmies.empire({spy: imp_inf_royalguard, hero: imp_hero_emperor}), BfxArmies.rebels({hero: all_hero_ferus_olin})));
	}
}
