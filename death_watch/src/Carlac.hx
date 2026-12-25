import bf2lib.AddonFiles;
import bf2lib.ConquestMission;
import bf2lib.Game;
import bfxlib.names.BfxSides;

/** The snow planet of Death Watch's camp: Rhen Var: Citadel, read from Conversion Lite, which has to be installed. (The Harbor is made
	for tanks, and too wide without.) **/
class Carlac {
	public static inline final FROM = "CVL";

	public static final map:ConquestMap = {
		files: new AddonFiles(FROM),
		file: "RNV/RNV.lvl",
		layer: "RNV_conquest",
		pits: [ // the chasm: the map's own death region begins below its floor
			{x: [-326, -239], z: [-209.5, -115], below: -5},
			{x: [-106, -93], z: [-228, -197], below: 4},
		],
		loadingScreen: "Load/RNV.lvl",
		ceiling: 32,
		units: 32,
		reinforcements: 250,
		posts: ["cp1", "cp2", "cp3", "cp4", "cp5", "cp6", "cp7"],
		planet: Mygeeto,
		load: () -> BfxSides.tur.load([tur_bldg_laser]),
		start: () -> Game.AddDeathRegion("DeathRegion"),
		camera: () -> {
			Game.AddCameraShot(0.994005, -0.109073, 0.007486, 0.000821, -203.098, 26.6248, -101.682);
			Game.AddCameraShot(0.104328, -0.022317, -0.972296, -0.207984, -266.398, 24.9532, -251.514);
			Game.AddCameraShot(0.908227, 0.026135, 0.417489, -0.012014, -101.176, 12.7841, -199.054);
		},
	};
}
