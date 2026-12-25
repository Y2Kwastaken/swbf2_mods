import bf2lib.Mission;
import bf2lib.ModInfo;
import bf2lib.Types;
import bfxlib.BfxAddon;
import bfxlib.BfxArmies;

/** Death Watch against the Republic, on the maps from its story. **/
class DeathWatch {
	static function main() {
		final addon = new BfxAddon("DWM", {
			title: "Death Watch",
			version: ModInfo.version(),
			// the maps; the rest is built from assets
			copyFrom: [
				"../mods/MandalorePiazza",
				"../mods/Galidraan-Snowcapped-Forest/GAD/data/_LVL_PC",
				"../mods/NalHuttaSlums/HUT/data/_LVL_PC",
				"../mods/rends_coruscantstreets2/CO2/data/_LVL_PC",
				"../mods/DeathWatchBunker/DWB/data/_LVL_PC",
			],
		});
		// Death Watch has the place of the CIS in everything the game does for a team. An addon's text only counts on its own maps
		addon.text("common.sides.cis.name", "Death Watch");
		DeathWatchArmy.names(addon);
		addon.bake(Piazza.map.file, "assets/plaza/plaza.json"); // textures, light and new things for the Piazza
		// Galidraan has this post under the snow, 80 meters from where it is captured and where its soldiers appear
		addon.moveObject(OtherMaps.galidraan.file, "cp1", -212.4, -3.6, 134.6);
		addon.bake(OtherMaps.coruscant.file, "assets/streets/streets.json"); // light from the signs, and walls that are not black
		addon.bake(OtherMaps.galidraan.file, "assets/galidraan/galidraan.json"); // Hoth's light and snow
		addon.bake(OtherMaps.nalHutta.file, "assets/nal_hutta/nal_hutta.json"); // more light

		add(addon, "MNP", "Mandalore: Piazza", "Death Watch has taken the capital, and Pre Vizsla wants all of Mandalore. The Republic is here to stop him.",
			new DeathWatchMission(Piazza.map, BfxArmies.legion212ObiWan(), DeathWatchArmy.deathWatch()));
		// the game's own maps, which are in the list already: one more era there
		extend(addon, "mus1", new DeathWatchMission(StockMaps.mustafar, BfxArmies.legion212ObiWan(), DeathWatchArmy.deathWatch()));
		extend(addon, "tat3", new DeathWatchMission(StockMaps.jabbasPalace, BfxArmies.legion212Windu(), DeathWatchArmy.deathWatch()).locals(StockMaps.jabbasGuards()));
		extend(addon, "cor1", new DeathWatchMission(StockMaps.jediTemple, DeathWatchArmy.deathWatch(), BfxArmies.legion501()));

		add(addon, "DWC", "Carlac", "Death Watch hides in the snow of Carlac, and the Galactic Marines have found the camp.",
			new DeathWatchMission(Carlac.map, BfxArmies.marinesMundi(), DeathWatchArmy.deathWatch(), [Carlac.FROM]));
		add(addon, "DWG", "Galidraan: Snowcapped Forest", "Death Watch once sent the Jedi to Galidraan to wipe out its Mandalorian rivals. Now the Jedi are back, and they know who lied.",
			new DeathWatchMission(OtherMaps.galidraan, BfxArmies.marinesKoon(), DeathWatchArmy.deathWatch()));
		add(addon, "DWH", "Nal Hutta: Slums", "Death Watch has come to put the Hutts in their place. The Republic wants to get to them first.",
			new DeathWatchMission(OtherMaps.nalHutta, BfxArmies.legion327(), DeathWatchArmy.deathWatch()));
		add(addon, "DWS", "Coruscant: Streets", "Death Watch strikes in the lower levels of Coruscant, and the shock troopers have to win the streets back.",
			new DeathWatchMission(OtherMaps.coruscant, BfxArmies.shockTroopers(), DeathWatchArmy.deathWatch()));
		add(addon, "DWE", "Endor: Death Watch Bunker", "Death Watch has dug in under the forests of Endor. The clones hold a clearing outside, and have to fight their way down.",
			new DeathWatchMission(Bunker.map, BfxArmies.legion41(), DeathWatchArmy.deathWatch()));
	}

	static final ERA = Era.named("m");

	/** A map of our own in the list. **/
	static function add(addon:BfxAddon, id:String, name:String, about:String, mission:Mission):Void
		addon.addMap(id, name, about).color({red: 90, green: 150, blue: 255}).eraName(ERA, "Death Watch", DeathWatchArmy.ICON).mission(ERA, Conquest, mission);

	/** Our era on a map that is in the list already. **/
	static function extend(addon:BfxAddon, id:String, mission:Mission):Void
		addon.extendMap(id).eraName(ERA, "Death Watch", DeathWatchArmy.ICON).mission(ERA, Conquest, mission);
}
