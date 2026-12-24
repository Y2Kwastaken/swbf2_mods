import bf2lib.AddonFiles;
import bf2lib.ConquestMission;
import bf2lib.Game;

/** Mandalore: Piazza by TK432, with the values from its own Clone Wars mission. Not its cameras: those were another map's, and
	looked at a wall. **/
class Piazza {
	public static final map:ConquestMap = {
		files: AddonFiles.own,
		file: "MNF/MNF.lvl",
		layer: "MNF_conquest",
		ceiling: 30,
		units: 20,
		reinforcements: 200,
		posts: ["cp1", "cp2", "cp3", "cp4"],
		planet: Yavin,
		camera: () -> {
			Game.AddCameraShot(0.750177, -0.019937, 0.660703, 0.017559, -10.8, 6, -61); // from post 2 over the plaza
			Game.AddCameraShot(0.440035, -0.016812, -0.897169, -0.034276, -162, 5, -98); // from post 1, the other way
		},
	};
}
