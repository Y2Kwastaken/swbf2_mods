import bf2lib.AddonFiles;
import bf2lib.ConquestMission;
import bf2lib.Game;

/** Taris: Into the Sea, read from the Dark Times II addon. Both eras use it. **/
class Taris {
	static final darkTimes = new AddonFiles("BDT");

	public static final map:ConquestMap = {
		files: darkTimes,
		file: "TIS/TIS.lvl",
		layer: "TIS_conquest",
		loadingScreen: "Load/loadscreen.lvl",
		ceiling: 70,
		posts: ["cp1", "cp2", "cp3", "cp4", "cp5", "cp6"],
		skies: [
			{file: "TIS/TIS_rsky.lvl", layer: "TIS_rainy"},
			{file: "TIS/TIS_esky.lvl", layer: "TIS_sunny"},
			{file: "TIS/TIS_ssky.lvl", layer: "TIS_sunny"},
		],
		planet: Dagobah,
		sounds: [
			{file: "sound/itt.lvl", bank: "ittgcw", stream: "itt1"},
		],
		start: () -> Game.DisableBarriers("doorbarrier"),
		camera: () -> {
			Game.AddCameraShot(-0.154426, 0.009909, -0.985927, -0.063266, 83.9595, 5.12238, -16.0623);
			Game.AddCameraShot(0.24019, 0.030394, -0.962574, 0.121805, 44.1421, 5.12238, 100.515);
			Game.AddCameraShot(0.815213, 0.088207, 0.569083, -0.061575, -9.64634, 5.12238, 151.889);
			Game.AddCameraShot(-0.370867, -0.032819, -0.924493, 0.081811, -19.9087, 3.10979, 162.734);
			Game.AddCameraShot(0.635946, -0.036858, -0.769562, -0.044602, 35.1663, 15.5979, 247.284);
		},
	};
}
