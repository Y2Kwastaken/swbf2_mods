import bfxlib.BfxAddon;
import bfxlib.BfxArmies;
import bfxlib.BfxConquest;

class TarisAddon {
	static function main() {
		final addon = new BfxAddon("BHX", {needs: ["BDT"]});

		addon.addMap("HXT", "Taris (Haxe test)", "Taris: Into the Sea, with its mission written in Haxe.")
			.mission(BfxCloneWars, Conquest, new BfxConquest(Taris.map, TarisCloneWars.clones(), TarisCloneWars.droids()))
			.mission(BfxCivilWar, Conquest, new BfxConquest(Taris.map,
				BfxArmies.empire({soldier: imp_inf_rifleman_alt, hero: imp_hero_bossk, jungle: true}),
				BfxArmies.rebels({spy: all_inf_recon_twilek, elite: all_inf_wookiee, hero: all_hero_obiwan})));
	}
}
