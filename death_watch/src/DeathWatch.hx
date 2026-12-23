import bf2lib.Addon;
import bf2lib.ModInfo;
import bf2lib.Types;

/** Death Watch against the Republic, for now on one map. **/
class DeathWatch {
	static function main() {
		final addon = new Addon("DWM", {
			title: "Death Watch",
			version: ModInfo.version(),
			copyFrom: ["../mods/DeathWatch", "../mods/MandalorePiazza/MNF/data/_LVL_PC"],
		});
		// Death Watch has the place of the CIS in everything the game does for a team. An addon's text only counts on its own maps
		addon.text("common.sides.cis.name", "Death Watch");
		DeathWatchArmy.names(addon);

		final era = Era.named("m");
		addon.addMap("MNP", "Mandalore: Piazza", "Death Watch has taken the capital, and Pre Vizsla wants all of Mandalore. The Republic is here to stop him.")
			.color({red: 90, green: 150, blue: 255})
			.eraName(era, "Death Watch", "cis_icon")
			.mission(era, Conquest, new DeathWatchMission(Piazza.map, DeathWatchArmy.republic(), DeathWatchArmy.deathWatch()));
	}
}
